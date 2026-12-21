module Admin
  class DashboardController < BaseController
    def show
      authorize [ :admin, :dashboard ], :show?
      @organizations_count = Organization.count
      @users_count = User.count
      @subscriptions_count = Subscription.where(status: %w[active trialing]).count
      @recent_audit_events = AuditEvent.order(occurred_at: :desc).limit(20)
    end
  end
end
