class ApiKeyPolicy < ApplicationPolicy
  def index? = manage?
  def create? = manage?
  def destroy? = manage? && same_org?

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless ctx.organization && ctx.can_manage?
      scope.where(organization_id: ctx.organization.id)
    end
  end
end
