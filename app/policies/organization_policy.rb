class OrganizationPolicy < ApplicationPolicy
  def index? = user.present?
  def show? = active_member? && same_org?
  def create? = user.present?
  def update? = manage? && same_org?
  def switch? = user.present? && user.memberships.active.exists?(organization_id: record.id)
  def transfer_ownership? = active_member? && ctx.owner? && same_org?
  def billing? = active_member? && ctx.owner? && same_org?
  def suspend? = ctx.system_admin?

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless ctx.user
      scope.joins(:memberships).where(memberships: { user_id: ctx.user.id, status: "active" }).distinct
    end
  end
end
