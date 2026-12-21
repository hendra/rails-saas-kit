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
      AuditEvent
      Notification
      ApiKey
      Subscription
      BillingEvent
      UsageRecord
      IdempotencyKey
      WebhookEndpoint
      WebhookDelivery
    ]
    config.global_models = %w[User]
    config.runtime_mode = :disabled
    config.fail_on = "high"
    config.excluded_paths = [ "vendor/", "spec/", "db/migrate/", "node_modules/" ]
  end
end
