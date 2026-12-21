class ApplicationController < ActionController::Base
  include Pundit::Authorization
  include TenantContext

  allow_browser versions: :modern
  stale_when_importmap_changes

  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :set_current_attributes
  before_action :authenticate_user!, unless: :devise_controller?
  before_action :require_organization!, unless: :skip_organization_requirement?

  after_action :verify_authorized, unless: :skip_pundit_verification?
  after_action :verify_policy_scoped, if: :policy_scoped_action?

  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found

  private

  def set_current_attributes
    Current.user = current_user
    Current.request_id = request.request_id
    Current.ip_address = request.remote_ip
    set_current_organization! if current_user
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: %i[first_name last_name])
    devise_parameter_sanitizer.permit(:account_update, keys: %i[first_name last_name])
  end

  def skip_organization_requirement?
    devise_controller? || controller_path.start_with?("admin/") || controller_name == "onboarding" || controller_name == "organizations" && %w[index new create switch suspended].include?(action_name)
  end

  def skip_pundit_verification?
    devise_controller? || controller_path.start_with?("rails/") || controller_path.start_with?("active_storage/")
  end

  def policy_scoped_action?
    false
  end

  def user_not_authorized
    respond_to do |format|
      format.html { redirect_back fallback_location: root_path, alert: "You are not authorized to perform this action." }
      format.turbo_stream { redirect_back fallback_location: root_path, alert: "You are not authorized to perform this action." }
      format.json { render json: { error: "forbidden" }, status: :forbidden }
    end
  end

  def record_not_found
    respond_to do |format|
      format.html { render file: Rails.root.join("public/404.html"), status: :not_found, layout: false }
      format.json { render json: { error: "not_found" }, status: :not_found }
    end
  end

  def pundit_user
    UserContext.new(Current.user, Current.organization, Current.membership)
  end
end
