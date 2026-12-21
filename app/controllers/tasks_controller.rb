class TasksController < ApplicationController
  before_action :set_project
  before_action :set_task, only: %i[show edit update destroy]

  def index
    authorize Task
    @tasks = policy_scope(Task).where(project: @project).search(params[:q]).order(created_at: :desc)
  end

  def show
    authorize @task
  end

  def new
    @task = @project.tasks.new(organization: current_organization)
    authorize @task
  end

  def create
    @task = @project.tasks.new(task_params)
    @task.organization = current_organization
    authorize @task

    if @task.save
      AuditEvent.record!(action: "task.created", resource: @task, metadata: { title: @task.title, project_id: @project.id })
      redirect_to [ @project, @task ], notice: "Task created."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    authorize @task
  end

  def update
    authorize @task
    if @task.update(task_params)
      AuditEvent.record!(action: "task.updated", resource: @task, metadata: { title: @task.title, project_id: @project.id })
      redirect_to [ @project, @task ], notice: "Task updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    authorize @task
    @task.destroy!
    AuditEvent.record!(action: "task.deleted", resource: @task, metadata: { title: @task.title, project_id: @project.id })
    redirect_to project_path(@project), notice: "Task deleted."
  end

  private

  def set_project
    @project = policy_scope(Project).find(params[:project_id])
  end

  def set_task
    @task = policy_scope(Task).where(project: @project).find(params[:id])
  end

  def task_params
    params.require(:task).permit(:title, :description, :status, :due_on, :assignee_id)
  end
end
