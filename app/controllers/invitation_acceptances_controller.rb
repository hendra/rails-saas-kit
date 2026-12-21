class InvitationAcceptancesController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :require_organization!
  skip_after_action :verify_authorized

  before_action :set_invitation

  def show
    session[:pending_invitation_token] = params[:token]
  end

  def create
    unless current_user
      session[:pending_invitation_token] = params[:token]
      redirect_to new_user_session_path, alert: "Sign in or sign up to accept this invitation."
      return
    end

    if @invitation.email.downcase != current_user.email.downcase
      redirect_to authenticated_root_path, alert: "This invitation was sent to a different email address."
      return
    end

    @invitation.accept!(current_user)
    session[:current_organization_id] = @invitation.organization_id
    session.delete(:pending_invitation_token)
    AuditEvent.record!(action: "invitation.accepted", organization: @invitation.organization, actor: current_user, resource: @invitation, metadata: { email: @invitation.email })
    Notifications::Emitter.emit!(
      organization: @invitation.organization,
      recipients: Notifications::Emitter.org_admins(@invitation.organization).where.not(id: current_user.id),
      kind: "invitation.accepted",
      title: "#{current_user.email} accepted an invitation",
      body: "The invitation for #{@invitation.email} was accepted.",
      actor: current_user,
      resource: @invitation,
      metadata: { email: @invitation.email }
    )
    redirect_to dashboard_path, notice: "Invitation accepted."
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    redirect_to authenticated_root_path, alert: "Invitation could not be accepted."
  end

  private

  def set_invitation
    @invitation = Invitation.find_by_token(params[:token])
    unless @invitation&.pending?
      redirect_to root_path, alert: "Invitation is invalid or expired." and return
    end
  end
end
