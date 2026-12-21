module Api
  module V1
    class BaseController < ActionController::API
      include Pundit::Authorization

      before_action :authenticate_api_key!
      before_action :set_current_attributes
      before_action :enforce_rate_limit!
      before_action :enforce_api_request_quota!

      rescue_from Pundit::NotAuthorizedError do
        render json: { error: "forbidden" }, status: :forbidden
      end

      rescue_from ActiveRecord::RecordNotFound do
        render json: { error: "not_found" }, status: :not_found
      end

      private

      attr_reader :current_api_key

      def authenticate_api_key!
        token = request.headers["Authorization"].to_s[/\ABearer (.+)\z/, 1]
        @current_api_key = ApiKey.authenticate(token)
        unless @current_api_key&.active?
          render json: { error: "unauthorized" }, status: :unauthorized and return
        end
        @current_api_key.touch_usage!
        Current.user = @current_api_key.created_by
        Current.organization = @current_api_key.organization
        Current.membership = @current_api_key.created_by.membership_for(@current_api_key.organization)
        unless Current.membership&.active?
          render json: { error: "unauthorized" }, status: :unauthorized and return
        end
        if Current.organization&.suspended?
          render json: { error: "organization_suspended" }, status: :forbidden and return
        end
      end

      def set_current_attributes
        Current.request_id = request.request_id
        Current.ip_address = request.remote_ip
      end

      def pundit_user
        UserContext.new(Current.user, Current.organization, Current.membership)
      end

      def current_organization
        Current.organization
      end

      def enforce_rate_limit!
        # Baseline in-process limit keyed by org + API credential + endpoint.
        # Distributed/global enforcement requires a shared cache store (e.g. Redis); default is process-local.
        credential = current_api_key&.id || "anon"
        endpoint = "#{request.request_method}:#{controller_path}##{action_name}"
        key = "api_rate:org:#{current_organization&.id}:cred:#{credential}:#{endpoint}"
        count = Rails.cache.increment(key, 1, expires_in: 1.minute)
        limit = 300
        return unless count && count > limit

        response.set_header("Retry-After", "60")
        render json: { error: "rate_limited" }, status: :too_many_requests
      end

      def enforce_api_request_quota!
        return unless current_organization

        period = Time.current.utc.strftime("%Y%m")
        limited = false
        UsageRecord.transaction do
          record = UsageRecord.lock.find_or_create_by!(organization_id: current_organization.id, metric: "api_requests", period_key: period)
          if record.quantity >= current_organization.api_request_limit.to_i
            limited = true
          else
            record.update!(quantity: record.quantity + 1)
          end
        end
        return unless limited

        response.set_header("Retry-After", "3600")
        render json: { error: "api_request_limit_reached" }, status: :too_many_requests
      rescue ActiveRecord::RecordNotUnique
        retry
      end

      def require_scope!(scope)
        return if current_api_key.allows?(scope)
        render json: { error: "insufficient_scope" }, status: :forbidden
      end

      def page_param
        value = params.fetch(:page, 1).to_i
        value < 1 ? 1 : value
      end

      def per_page_param(default: 25, max: 100)
        value = params.fetch(:per_page, default).to_i
        value = default if value < 1
        [ value, max ].min
      end

      def paginate(scope)
        total = scope.count
        per_page = per_page_param
        page = page_param
        records = scope.offset((page - 1) * per_page).limit(per_page)
        [ records, { page: page, per_page: per_page, total: total, total_pages: (total.to_f / per_page).ceil } ]
      end

      def render_error(code, status:, details: nil)
        body = { error: code }
        body[:details] = details if details
        render json: body, status: status
      end
    end
  end
end
