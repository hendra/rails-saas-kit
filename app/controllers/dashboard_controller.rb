class DashboardController < ApplicationController
  def show
    authorize :dashboard, :show?
    @projects = policy_scope(Project).order(created_at: :desc).limit(10)
    @tasks = policy_scope(Task).order(created_at: :desc).limit(10)
    @notifications = policy_scope(Notification).unread.recent.limit(10)
    @usage = {
      projects: current_organization.projects.count,
      projects_limit: current_organization.project_limit,
      members: current_organization.seat_count,
      members_limit: current_organization.seat_limit
    }
  end
end
