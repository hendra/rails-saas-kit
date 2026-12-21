module TenantContext
  extend ActiveSupport::Concern

  included do
    helper_method :current_organization, :current_membership
  end

  private

  def current_organization
    Current.organization
  end

  def current_membership
    Current.membership
  end

  def require_organization!
    set_current_organization!
    return if Current.organization

    if current_user && current_user.memberships.active.none?
      redirect_to new_organization_path, alert: "Create your first organization to continue." and return
    end

    redirect_to organizations_path, alert: "Select an organization to continue."
  end

  def set_current_organization!
    return unless current_user
    org_id = session[:current_organization_id]
    membership = nil
    organization = nil

    if org_id.present?
      membership = current_user.memberships.active.includes(:organization).find_by(organization_id: org_id)
      organization = membership&.organization
    end

    if organization.nil?
      membership = current_user.memberships.active.includes(:organization).order(:created_at).first
      organization = membership&.organization
      session[:current_organization_id] = organization&.id
    end

    if organization&.suspended? && !controller_path.start_with?("admin/")
      # Allow viewing suspension notice but block normal tenant actions.
      Current.organization = organization
      Current.membership = membership
      redirect_to suspended_organization_path unless request.path == suspended_organization_path
      return
    end

    Current.organization = organization
    Current.membership = membership
  end

  def switch_organization!(organization)
    membership = current_user.memberships.active.find_by(organization: organization)
    raise Pundit::NotAuthorizedError unless membership
    session[:current_organization_id] = organization.id
    Current.organization = organization
    Current.membership = membership
  end

  def scoped(relation)
    raise "Tenant context missing" unless Current.organization
    relation.where(organization_id: Current.organization.id)
  end
end
