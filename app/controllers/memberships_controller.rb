class MembershipsController < ApplicationController
  def index
    authorize Membership
    @organization = current_organization
    @memberships = policy_scope(Membership).includes(:user).order(created_at: :asc)
  end

  def update
    @membership = policy_scope(Membership).find(params[:id])
    authorize @membership
    role = params.require(:membership)[:role].to_s
    unless Membership::ROLES.include?(role)
      redirect_to organization_memberships_path(current_organization), alert: "Invalid role." and return
    end
    if role == "owner" && !Current.membership&.owner?
      redirect_to organization_memberships_path(current_organization), alert: "Only owners can assign the owner role." and return
    end
    @membership.update!(role: role)
    AuditEvent.record!(action: "membership.role_changed", resource: @membership, metadata: { user_id: @membership.user_id, role: role })
    Notifications::Emitter.emit!(
      organization: current_organization,
      recipients: [ @membership.user ],
      kind: "membership.role_changed",
      title: "Your role was changed to #{role}",
      body: "Your role in #{current_organization.name} is now #{role}.",
      actor: current_user,
      resource: @membership,
      metadata: { role: role }
    )
    redirect_to organization_memberships_path(current_organization), notice: "Member updated."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to organization_memberships_path(current_organization), alert: e.record.errors.full_messages.to_sentence
  end

  def destroy
    @membership = policy_scope(Membership).find(params[:id])
    authorize @membership
    removed_user = @membership.user
    @membership.destroy!
    AuditEvent.record!(action: "membership.removed", resource: @membership, metadata: { user_id: @membership.user_id })
    Notifications::Emitter.emit!(
      organization: current_organization,
      recipients: [ removed_user ],
      kind: "membership.removed",
      title: "You were removed from #{current_organization.name}",
      body: "Your membership in #{current_organization.name} was removed.",
      actor: current_user,
      resource: nil,
      metadata: { user_id: removed_user&.id }
    )
    redirect_to organization_memberships_path(current_organization), notice: "Member removed."
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotDestroyed => e
    msg = e.respond_to?(:record) ? e.record.errors.full_messages.to_sentence : "Could not remove member."
    redirect_to organization_memberships_path(current_organization), alert: msg
  end
end
