module Api
  module V1
    class ProjectsController < BaseController
      before_action :set_project, only: %i[show update destroy]

      def index
        require_scope!("read")
        authorize Project
        projects = policy_scope(Project).order(created_at: :desc)
        projects = projects.where(status: params[:status]) if params[:status].present?
        if params[:q].present?
          q = ActiveRecord::Base.sanitize_sql_like(params[:q].to_s.strip)
          projects = projects.where("name ILIKE ?", "%#{q}%")
        end
        records, meta = paginate(projects)
        render json: { data: records.map { |p| project_json(p) }, meta: meta }
      end

      def show
        require_scope!("read")
        authorize @project
        render json: { data: project_json(@project) }
      end

      def create
        require_scope!("write")
        @project = current_organization.projects.new(project_params)
        @project.created_by = Current.user
        authorize @project

        result = with_idempotency("projects#create") do
          created = false
          limit_reached = false
          Organization.transaction do
            current_organization.lock!
            if current_organization.at_project_limit?
              limit_reached = true
              raise ActiveRecord::Rollback
            end
            created = @project.save
            raise ActiveRecord::Rollback unless created
          end
          if limit_reached
            { status: :unprocessable_content, body: { error: "project_limit_reached" } }
          elsif created
            AuditEvent.record!(action: "project.created.api", resource: @project, metadata: { name: @project.name })
            { status: :created, body: { data: project_json(@project) } }
          else
            { status: :unprocessable_content, body: { error: "validation_failed", details: @project.errors.full_messages } }
          end
        end
        render json: result[:body], status: result[:status] unless performed?
      end

      def update
        require_scope!("write")
        authorize @project
        @project.update!(project_params)
        AuditEvent.record!(action: "project.updated.api", resource: @project, metadata: { name: @project.name })
        render json: { data: project_json(@project) }
      rescue ActiveRecord::RecordInvalid => e
        render json: { error: "validation_failed", details: e.record.errors.full_messages }, status: :unprocessable_content
      end

      def destroy
        require_scope!("write")
        authorize @project
        @project.destroy!
        AuditEvent.record!(action: "project.deleted.api", resource: @project, metadata: { name: @project.name })
        head :no_content
      end

      private

      def set_project
        @project = policy_scope(Project).find(params[:id])
      end

      def project_params
        params.require(:project).permit(:name, :description, :status)
      end

      def project_json(p)
        { id: p.id, name: p.name, description: p.description, status: p.status, created_at: p.created_at, updated_at: p.updated_at }
      end

      def with_idempotency(operation)
        key = request.headers["Idempotency-Key"].to_s.presence
        return yield unless key

        digest = Digest::SHA256.hexdigest([ operation, request.method, request.path, request.raw_post ].join(":"))
        existing = IdempotencyKey.find_by(organization: current_organization, key: key)
        if existing
          if existing.request_hash != digest
            return { status: :conflict, body: { error: "idempotency_key_conflict" } }
          end
          return { status: existing.response_status || :ok, body: existing.response_body }
        end

        result = yield
        status_code = Rack::Utils.status_code(result[:status])
        IdempotencyKey.create!(
          organization: current_organization,
          key: key,
          request_path: request.path,
          request_method: request.method,
          request_hash: digest,
          response_status: status_code,
          response_body: result[:body]
        )
        result
      rescue ActiveRecord::RecordNotUnique
        existing = IdempotencyKey.find_by!(organization: current_organization, key: key)
        { status: existing.response_status || :ok, body: existing.response_body }
      end
    end
  end
end
