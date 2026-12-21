class InvitationsController < ApplicationController
  before_action :set_organization_context

  def index
    authorize Invitation
    @invitations = policy_scope(Invitation).order(created_at: :desc)
    @invitation = @organization.invitations.new
  end

  def create
    @invitation = @organization.invitations.new
    @invitation.invited_by = current_user
    @invitation.email = invitation_params[:email].to_s.strip.downcase
    @invitation.role = safe_invitation_role
    authorize @invitation

    raw = SecureRandom.urlsafe_base64(32)
    @invitation.token_digest = Invitation.digest(raw)
    @invitation.expires_at = 7.days.from_now

    saved = false
    Organization.transaction do
      @organization.lock!
      if @organization.at_seat_limit?
        @invitation.errors.add(:base, "Seat limit reached for current plan")
        raise ActiveRecord::Rollback
      end
      saved = @invitation.save
      raise ActiveRecord::Rollback unless saved
    end

    if saved
      AuditEvent.record!(action: "invitation.created", resource: @invitation, metadata: { email: @invitation.email, role: @invitation.role })
      InvitationMailer.with(invitation: @invitation, raw_token: raw).invite.deliver_later
      redirect_to organization_invitations_path(@organization), notice: "Invitation sent."
    else
      @invitations = policy_scope(Invitation).order(created_at: :desc)
      render :index, status: :unprocessable_content
    end
  end

  def destroy
    @invitation = policy_scope(Invitation).find(params[:id])
    authorize @invitation
    @invitation.revoke!
    AuditEvent.record!(action: "invitation.revoked", resource: @invitation, metadata: { email: @invitation.email })
    redirect_to organization_invitations_path(@organization), notice: "Invitation revoked."
  end

  private

  def set_organization_context
    @organization = current_organization
    raise Pundit::NotAuthorizedError unless @organization
  end

  def invitation_params
    params.require(:invitation).permit(:email)
  end

  def safe_invitation_role
    role = params.dig(:invitation, :role).to_s
    %w[admin member viewer].include?(role) ? role : "member"
  end
end
