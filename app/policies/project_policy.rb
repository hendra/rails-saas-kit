class ProjectPolicy < ApplicationPolicy
  def index? = active_member?
  def show? = active_member? && same_org?
  def create? = write?
  def update? = write? && same_org?
  def destroy? = manage? && same_org?

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless ctx.organization && ctx.active_member?
      scope.where(organization_id: ctx.organization.id)
    end
  end
end
