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

    if organization.nil? || organization.suspended?
      fallback = current_user.memberships.active.includes(:organization)
                             .joins(:organization)
                             .where.not(organizations: { status: "suspended" })
                             .order("memberships.created_at ASC")
                             .first
      if fallback
        membership = fallback
        organization = fallback.organization
        session[:current_organization_id] = organization.id
      elsif organization.nil?
        membership = current_user.memberships.active.includes(:organization).order(:created_at).first
        organization = membership&.organization
        session[:current_organization_id] = organization&.id
      end
    end

    Current.organization = organization
    Current.membership = membership

    if organization&.suspended? && !controller_path.start_with?("admin/")
      suspended_path = suspended_organization_path(organization)
      unless request.path == suspended_path
        redirect_to suspended_path, alert: "This organization is suspended." and return
      end
    end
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
