class AuditEventsController < ApplicationController
  def index
    authorize AuditEvent
    @audit_events = policy_scope(AuditEvent).includes(:actor).recent.limit(200)
  end
end
