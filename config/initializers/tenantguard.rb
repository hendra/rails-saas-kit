# frozen_string_literal: true

if defined?(TenantGuard)
  TenantGuard.configure do |config|
    config.tenant_model = "Organization"
    config.tenant_column = :organization_id
    config.protected_models = %w[
      Project
      Task
      Membership
      Invitation
      Notification
      ApiKey
      Subscription
      BillingEvent
      UsageRecord
      IdempotencyKey
      WebhookEndpoint
      WebhookDelivery
    ]
    # AuditEvent is a hybrid/global audit record: tenant-scoped events carry organization_id,
    # but global user/system actions (e.g. MFA/account actions without org context) may be null.
    # It is still scoped in queries/views where an org context exists.
    config.global_models = %w[User AuditEvent]
    config.runtime_mode = :disabled
    config.fail_on = "high"
    config.excluded_paths = [ "vendor/", "spec/", "db/migrate/", "node_modules/" ]
  end
end
