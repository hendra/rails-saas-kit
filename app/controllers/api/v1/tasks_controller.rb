module Api
  module V1
    class TasksController < BaseController
      before_action :set_project
      before_action :set_task, only: %i[show update destroy]

      def index
        require_scope!("read")
        authorize Task
        tasks = policy_scope(Task).where(project: @project).order(created_at: :desc)
        tasks = tasks.where(status: params[:status]) if params[:status].present?
        records, meta = paginate(tasks)
        render json: { data: records.map { |t| task_json(t) }, meta: meta }
      end

      def show
        require_scope!("read")
        authorize @task
        render json: { data: task_json(@task) }
      end

      def create
        require_scope!("write")
        @task = @project.tasks.new(task_params)
        @task.organization = current_organization
        authorize @task
        if @task.save
          AuditEvent.record!(action: "task.created.api", resource: @task, metadata: { title: @task.title })
          render json: { data: task_json(@task) }, status: :created
        else
          render json: { error: "validation_failed", details: @task.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        require_scope!("write")
        authorize @task
        if @task.update(task_params)
          AuditEvent.record!(action: "task.updated.api", resource: @task, metadata: { title: @task.title })
          render json: { data: task_json(@task) }
        else
          render json: { error: "validation_failed", details: @task.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        require_scope!("write")
        authorize @task
        @task.destroy!
        head :no_content
      end

      private

      def set_project
        @project = policy_scope(Project).find(params[:project_id])
      end

      def set_task
        @task = policy_scope(Task).where(project: @project).find(params[:id])
      end

      def task_params
        params.require(:task).permit(:title, :description, :status, :due_on)
      end

      def task_json(t)
        { id: t.id, project_id: t.project_id, title: t.title, description: t.description, status: t.status, due_on: t.due_on, created_at: t.created_at, updated_at: t.updated_at }
      end
    end
  end
end
