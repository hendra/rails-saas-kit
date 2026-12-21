class BillingEvent < ApplicationRecord
  belongs_to :organization, optional: true

  validates :provider, :provider_event_id, :event_type, presence: true
  validates :provider_event_id, uniqueness: { scope: :provider }
end
