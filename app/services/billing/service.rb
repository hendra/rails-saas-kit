module Billing
  class Service
    def initialize(organization, adapter: nil)
      @organization = organization
      @adapter = adapter || self.class.adapter
    end

    def self.adapter
      name = Rails.configuration.x.billing_adapter.to_s
      case name
      when "stripe" then StripeAdapter.new
      else FakeAdapter.new
      end
    end

    def checkout!(plan_key:, actor:, success_url:, cancel_url:)
      plan = PlanCatalog.fetch(plan_key)
      result = @adapter.checkout!(organization: @organization, plan_key: plan.key, success_url: success_url, cancel_url: cancel_url)
      apply_result!(plan_key: plan.key, status: result.status || "active", actor: actor,
                    provider_customer_id: result.provider_customer_id, provider_subscription_id: result.provider_subscription_id)
      result
    end

    def change_plan!(plan_key:, actor:)
      plan = PlanCatalog.fetch(plan_key)
      result = @adapter.change_plan!(organization: @organization, plan_key: plan.key)
      apply_result!(plan_key: plan.key, status: result.status || "active", actor: actor)
      result
    end

    def cancel!(actor:)
      result = @adapter.cancel!(organization: @organization)
      sub = @organization.subscription || @organization.build_subscription(plan_key: @organization.plan_key, provider: @adapter.name)
      sub.update!(status: "canceled", canceled_at: Time.current)
      @organization.update!(subscription_status: "canceled")
      AuditEvent.record!(action: "billing.canceled", organization: @organization, actor: actor, resource: @organization)
      result
    end

    def portal!(return_url:)
      @adapter.portal!(organization: @organization, return_url: return_url)
    end

    def apply_result!(plan_key:, status:, actor: nil, provider_customer_id: nil, provider_subscription_id: nil)
      plan = PlanCatalog.fetch(plan_key)
      sub = @organization.subscription || @organization.build_subscription(provider: @adapter.name)
      sub.plan_key = plan.key
      sub.status = status
      sub.provider = @adapter.name
      sub.provider_customer_id = provider_customer_id if provider_customer_id.present?
      sub.provider_subscription_id = provider_subscription_id if provider_subscription_id.present?
      sub.canceled_at = nil if status == "active"
      sub.current_period_ends_at = 1.month.from_now if status.in?(%w[active trialing])
      sub.save!

      @organization.update!(
        plan_key: plan.key,
        subscription_status: status,
        billing_customer_id: sub.provider_customer_id,
        billing_subscription_id: sub.provider_subscription_id,
        seat_limit: plan.seat_limit,
        project_limit: plan.project_limit,
        storage_limit_bytes: plan.storage_limit_bytes,
        api_request_limit: plan.api_request_limit,
        current_period_ends_at: sub.current_period_ends_at
      )

      AuditEvent.record!(action: "billing.plan_changed", organization: @organization, actor: actor, resource: @organization, metadata: { plan_key: plan.key, status: status })
    end
  end
end
