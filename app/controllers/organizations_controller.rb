class OrganizationsController < ApplicationController
  skip_before_action :require_organization!, only: [ :index, :new, :create, :switch, :suspended ]

  def index
    authorize Organization
    @organizations = policy_scope(Organization).order(:name)
  end

  def show
    @organization = current_organization
    authorize @organization
  end

  def new
    @organization = Organization.new
    authorize @organization
  end

  def create
    @organization = Organization.new(organization_params)
    authorize @organization

    saved = false
    ActiveRecord::Base.transaction do
      @organization.save!
      Membership.create!(user: current_user, organization: @organization, role: "owner", status: "active", accepted_at: Time.current)
      PlanCatalog.apply!(@organization, @organization.plan_key)
      @organization.create_subscription!(plan_key: @organization.plan_key, status: "inactive", provider: "fake")
      saved = true
    end

    if saved
      session[:current_organization_id] = @organization.id
      AuditEvent.record!(action: "organization.created", organization: @organization, actor: current_user, resource: @organization, metadata: { name: @organization.name })
      redirect_to dashboard_path, notice: "Organization created."
    else
      render :new, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordInvalid
    render :new, status: :unprocessable_content
  end

  def switch
    @organization = current_user.organizations.joins(:memberships).where(memberships: { user_id: current_user.id, status: "active" }).find(params[:id])
    authorize @organization, :switch?
    switch_organization!(@organization)
    AuditEvent.record!(action: "organization.switched", organization: @organization, actor: current_user, resource: @organization)
    redirect_to dashboard_path, notice: "Switched organization."
  end

  def suspended
    @organization = current_user.organizations.find(params[:id])
    authorize @organization, :show?
    render :suspended
  end

  def transfer_ownership
    @organization = current_organization
    unless @organization && @organization.id.to_s == params[:id].to_s
      raise ActiveRecord::RecordNotFound
    end
    authorize @organization, :transfer_ownership?

    target_membership = @organization.memberships.active.find(params.require(:membership_id))
    actor_membership = @organization.memberships.active.lock.find_by!(user_id: current_user.id, role: "owner")

    if target_membership.id == actor_membership.id
      redirect_to organization_memberships_path(@organization), alert: "You are already the owner." and return
    end

    Membership.transaction do
      @organization.memberships.active.lock.where(id: [ actor_membership.id, target_membership.id ]).order(:id).to_a
      target_membership.update!(role: "owner")
      actor_membership.update!(role: "admin")
      AuditEvent.record!(action: "organization.ownership_transferred", organization: @organization, actor: current_user, resource: @organization,
        metadata: { from_user_id: current_user.id, to_user_id: target_membership.user_id, to_membership_id: target_membership.id })
    end

    Notifications::Emitter.emit!(
      organization: @organization,
      recipients: [ target_membership.user, current_user ].compact.uniq,
      kind: "organization.ownership_transferred",
      title: "Organization ownership transferred",
      body: "Ownership of #{@organization.name} was transferred to #{target_membership.user.email}.",
      actor: current_user,
      resource: @organization,
      metadata: { from_user_id: current_user.id, to_user_id: target_membership.user_id }
    )

    redirect_to organization_memberships_path(@organization), notice: "Ownership transferred."
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound => e
    message = e.is_a?(ActiveRecord::RecordInvalid) ? e.record.errors.full_messages.to_sentence : "Could not transfer ownership."
    redirect_to organization_memberships_path(@organization), alert: message
  end

  private

  def organization_params
    params.require(:organization).permit(:name, :slug)
  end
end
