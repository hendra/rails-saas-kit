class BillingEvent < ApplicationRecord
  include TenantOwned

  validates :provider, :provider_event_id, :event_type, presence: true
  validates :provider_event_id, uniqueness: { scope: :provider }
end
