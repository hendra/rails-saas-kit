module Webhooks
  class BillingController < ActionController::API
    def receive
      provider = params[:provider].to_s
      payload = request.raw_post
      signature = request.headers["X-Billing-Signature"].to_s

      adapter = Billing::Service.adapter
      unless adapter.name == provider
        render json: { error: "provider_mismatch" }, status: :bad_request and return
      end

      secret = Rails.configuration.x.billing_webhook_secret
      event = adapter.verify_webhook!(payload: payload, signature: signature, secret: secret)

      event_id = event["id"].to_s
      event_type = event["type"].to_s
      org_id = event.dig("data", "organization_id")
      plan_key = event.dig("data", "plan_key")
      status = event.dig("data", "status")

      if event_id.blank? || event_type.blank?
        render json: { error: "invalid_event" }, status: :bad_request and return
      end

      organization = Organization.find_by(id: org_id)
      if organization.nil?
        # Unknown tenant: do not persist a tenant-ambiguous billing event.
        render json: { status: "ignored" }, status: :ok and return
      end

      billing_event = BillingEvent.find_or_initialize_by(provider: provider, provider_event_id: event_id)
      if billing_event.persisted? && billing_event.processed_at.present?
        render json: { status: "duplicate" }, status: :ok and return
      end

      billing_event.organization = organization
      billing_event.event_type = event_type
      billing_event.payload = event["data"].is_a?(Hash) ? event["data"] : {}
      billing_event.save!

      if stale_event?(organization: organization, event: event)
        billing_event.update!(status: "ignored_stale", processed_at: Time.current, organization: organization)
        render json: { status: "ignored_stale" }, status: :ok and return
      end

      case event_type
      when "subscription.active", "subscription.trialing", "subscription.past_due", "subscription.canceled", "subscription.ended"
        mapped_status = event_type.split(".", 2).last
        mapped_plan = plan_key.presence || organization.plan_key
        Billing::Service.new(organization).apply_result!(plan_key: mapped_plan, status: mapped_status, actor: nil)
        billing_event.update!(status: "processed", processed_at: Time.current, organization: organization)
        notify_billing!(organization: organization, event_type: event_type, status: mapped_status)
      when "invoice.paid"
        organization.update!(subscription_status: "active") if organization.subscription_status != "active"
        billing_event.update!(status: "processed", processed_at: Time.current, organization: organization)
        notify_billing!(organization: organization, event_type: event_type, status: "active")
      else
        billing_event.update!(status: "ignored", processed_at: Time.current, organization: organization)
      end

      render json: { status: "ok" }, status: :ok
    rescue Billing::Error => e
      render json: { error: e.message }, status: :bad_request
    rescue ActiveRecord::RecordNotUnique
      render json: { status: "duplicate" }, status: :ok
    end

    private

    def stale_event?(organization:, event:)
      ts = event_timestamp(event)
      return false if ts.nil?

      last_processed = BillingEvent.where(organization: organization, status: "processed")
                                   .where.not(processed_at: nil)
                                   .where.not(provider_event_id: event["id"].to_s)
                                   .maximum(:processed_at)
      return false if last_processed.nil?

      ts < last_processed
    end

    def event_timestamp(event)
      raw = event["occurred_at"] || event["created"] || event.dig("data", "occurred_at")
      return nil if raw.blank?
      case raw
      when Numeric then Time.zone.at(raw)
      else Time.zone.parse(raw.to_s)
      end
    rescue ArgumentError, TypeError
      nil
    end

    def notify_billing!(organization:, event_type:, status:)
      Notifications::Emitter.emit!(
        organization: organization,
        recipients: Notifications::Emitter.org_admins(organization),
        kind: "billing.#{event_type}",
        title: "Billing update: #{status}",
        body: "Billing event #{event_type} was processed for #{organization.name}.",
        actor: nil,
        resource: organization,
        metadata: { event_type: event_type, status: status }
      )
    rescue StandardError => e
      Rails.logger.warn("billing notification failed: #{e.class}: #{e.message}")
    end
  end
end
