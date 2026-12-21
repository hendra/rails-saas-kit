class DashboardPolicy < ApplicationPolicy
  def show?
    active_member?
  end
end
