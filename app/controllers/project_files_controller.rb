class ProjectFilesController < ApplicationController
  before_action :set_project
  before_action :set_attachment, only: %i[show destroy]

  def show
    authorize @project, :show?
    AuditEvent.record!(action: "project.file_downloaded", resource: @project, metadata: { filename: @attachment.filename.to_s, blob_id: @attachment.blob_id })
    send_data @attachment.download,
      filename: @attachment.filename.to_s,
      type: @attachment.content_type || "application/octet-stream",
      disposition: "attachment"
  end

  def destroy
    authorize @project, :update?
    filename = @attachment.filename.to_s
    @attachment.purge_later
    AuditEvent.record!(action: "project.file_deleted", resource: @project, metadata: { filename: filename })
    redirect_to @project, notice: "File removed."
  end

  private

  def set_project
    @project = policy_scope(Project).find(params[:project_id])
  end

  def set_attachment
    @attachment = @project.files.attachments.find(params[:id])
  end
end
