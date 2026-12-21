class MembershipPolicy < ApplicationPolicy
  def index? = active_member?
  def update? = manage? && same_org?
  def destroy? = manage? && same_org?

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless ctx.organization && ctx.active_member?
      scope.where(organization_id: ctx.organization.id)
    end
  end
end
