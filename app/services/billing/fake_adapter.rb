module Billing
  class FakeAdapter
    def name = "fake"

    def checkout!(organization:, plan_key:, success_url:, cancel_url:)
      plan = PlanCatalog.fetch(plan_key)
      Result.new(
        plan_key: plan.key,
        status: "active",
        redirect_url: nil,
        provider_customer_id: organization.billing_customer_id || "fake_cus_#{organization.id}",
        provider_subscription_id: organization.billing_subscription_id || "fake_sub_#{organization.id}"
      )
    end

    def change_plan!(organization:, plan_key:)
      plan = PlanCatalog.fetch(plan_key)
      Result.new(plan_key: plan.key, status: "active")
    end

    def cancel!(organization:)
      Result.new(plan_key: organization.plan_key, status: "canceled")
    end

    def portal!(organization:, return_url:)
      Result.new(plan_key: organization.plan_key, status: organization.subscription_status, redirect_url: nil)
    end

    def verify_webhook!(payload:, signature:, secret:)
      # Fake adapter uses a simple HMAC for local testing.
      expected = OpenSSL::HMAC.hexdigest("SHA256", secret.to_s, payload.to_s)
      raise Billing::Error, "Invalid signature" unless ActiveSupport::SecurityUtils.secure_compare(expected, signature.to_s)
      JSON.parse(payload)
    end
  end
end
