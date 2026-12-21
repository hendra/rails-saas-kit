class MembershipPolicy < ApplicationPolicy
  def index? = active_member?

  def update?
    return false unless active_member? && same_org?
    return false if record.user_id == ctx.user.id
    return true if ctx.owner?
    ctx.admin? && !record.owner?
  end

  def destroy?
    return false unless active_member? && same_org?
    return false if record.user_id == ctx.user.id
    return true if ctx.owner?
    ctx.admin? && !record.owner?
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless ctx.organization && ctx.active_member?
      scope.where(organization_id: ctx.organization.id)
    end
  end
end
