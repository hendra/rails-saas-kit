module Admin
  class BasePolicy < ApplicationPolicy
    def index? = ctx.system_admin?
    def show? = ctx.system_admin?
    def create? = ctx.system_admin?
    def update? = ctx.system_admin?
    def destroy? = ctx.system_admin?
  end
end
