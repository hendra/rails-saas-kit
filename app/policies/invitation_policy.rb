class InvitationPolicy < ApplicationPolicy
  def index? = active_member?
  def create? = manage?
  def destroy? = manage? && same_org?

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless ctx.organization && ctx.active_member?
      scope.where(organization_id: ctx.organization.id)
    end
  end
end
