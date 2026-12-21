Rails.configuration.x.billing_adapter = ENV.fetch("BILLING_ADAPTER", "fake")
Rails.configuration.x.billing_webhook_secret = ENV.fetch("BILLING_WEBHOOK_SECRET", "dev_billing_secret")
