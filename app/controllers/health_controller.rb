class HealthController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :require_organization!
  skip_after_action :verify_authorized

  def show
    render json: { status: "ok", time: Time.current.iso8601 }
  end

  def ready
    checks = {}
    ok = true
    begin
      ActiveRecord::Base.connection.verify!
      checks[:database] = "ok"
    rescue => e
      checks[:database] = "error"
      ok = false
    end

    begin
      # Solid Queue tables may not exist in some contexts; check lightly
      checks[:migrations] = ActiveRecord::Migration.check_all_pending! ? "pending" : "ok"
    rescue ActiveRecord::PendingMigrationError
      checks[:migrations] = "pending"
      ok = false
    rescue => e
      checks[:migrations] = "unknown"
    end

    status = ok ? :ok : :service_unavailable
    render json: { status: (ok ? "ok" : "degraded"), checks: checks, time: Time.current.iso8601 }, status: status
  end
end
