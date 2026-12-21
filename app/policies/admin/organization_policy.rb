module Admin
  class OrganizationPolicy < BasePolicy
    def suspend? = ctx.system_admin?
    def reactivate? = ctx.system_admin?
  end
end
