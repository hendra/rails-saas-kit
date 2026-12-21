class ProjectsController < ApplicationController
  before_action :set_project, only: %i[show edit update destroy]

  def index
    authorize Project
    @projects = policy_scope(Project).search(params[:q]).order(created_at: :desc)
  end

  def show
    authorize @project
    @tasks = policy_scope(Task).where(project_id: @project.id).order(created_at: :desc)
  end

  def new
    @project = current_organization.projects.new
    authorize @project
  end

  def create
    @project = current_organization.projects.new(project_params)
    @project.created_by = current_user
    authorize @project

    created = false
    Organization.transaction do
      current_organization.lock!
      if current_organization.at_project_limit?
        @project.errors.add(:base, "Project limit reached for your current plan")
        raise ActiveRecord::Rollback
      end
      created = @project.save
      raise ActiveRecord::Rollback unless created
    end

    if created
      AuditEvent.record!(action: "project.created", resource: @project, metadata: { name: @project.name })
      redirect_to @project, notice: "Project created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    authorize @project
  end

  def update
    authorize @project
    if @project.update(project_params)
      AuditEvent.record!(action: "project.updated", resource: @project, metadata: { name: @project.name })
      redirect_to @project, notice: "Project updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    authorize @project
    @project.destroy!
    AuditEvent.record!(action: "project.deleted", resource: @project, metadata: { name: @project.name })
    redirect_to projects_path, notice: "Project deleted."
  end

  private

  def set_project
    @project = policy_scope(Project).find(params[:id])
  end

  def project_params
    params.require(:project).permit(:name, :description, :status)
  end

  def enforce_project_quota!
    return unless current_organization.at_project_limit?
    @project.errors.add(:base, "Project limit reached for your current plan")
    raise ActiveRecord::RecordInvalid, @project
  end
end
