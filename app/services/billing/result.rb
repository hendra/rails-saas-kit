module Billing
  Result = Struct.new(:plan_key, :status, :redirect_url, :provider_subscription_id, :provider_customer_id, keyword_init: true)
end
