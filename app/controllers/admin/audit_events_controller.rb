module Admin
  class AuditEventsController < BaseController
    def index
      authorize [ :admin, :audit_event ], :index?
      @audit_events = AuditEvent.includes(:actor, :organization).order(occurred_at: :desc).limit(200)
    end
  end
end
