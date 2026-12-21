class NotificationPolicy < ApplicationPolicy
  def index? = active_member?
  def update? = active_member? && record.user_id == user.id && same_org?

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless ctx.organization && ctx.user
      scope.where(organization_id: ctx.organization.id, user_id: ctx.user.id)
    end
  end
end
