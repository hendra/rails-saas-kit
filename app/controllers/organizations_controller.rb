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
    @organization = current_user.organizations.find(params[:id])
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

  private

  def organization_params
    params.require(:organization).permit(:name, :slug)
  end
end
