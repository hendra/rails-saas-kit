module Billing
  class StripeAdapter
    def name = "stripe"

    def checkout!(organization:, plan_key:, success_url:, cancel_url:)
      raise Error, "Stripe is not configured" unless configured?
      # Real implementation would create a Stripe Checkout Session.
      # Kept explicit to avoid accidental live calls without configuration.
      raise Error, "Stripe checkout not fully configured for this environment"
    end

    def change_plan!(organization:, plan_key:)
      raise Error, "Stripe is not configured" unless configured?
      raise Error, "Stripe plan change not fully configured for this environment"
    end

    def cancel!(organization:)
      raise Error, "Stripe is not configured" unless configured?
      raise Error, "Stripe cancellation not fully configured for this environment"
    end

    def portal!(organization:, return_url:)
      raise Error, "Stripe is not configured" unless configured?
      raise Error, "Stripe portal not fully configured for this environment"
    end

    def verify_webhook!(payload:, signature:, secret:)
      raise Error, "Stripe webhook secret not configured" if secret.blank?
      Stripe::Webhook.construct_event(payload, signature, secret)
    rescue JSON::ParserError => e
      raise Error, "Invalid payload: #{e.message}"
    rescue Stripe::SignatureVerificationError => e
      raise Error, "Invalid signature: #{e.message}"
    end

    private

    def configured?
      ENV["STRIPE_SECRET_KEY"].present?
    end
  end
end
