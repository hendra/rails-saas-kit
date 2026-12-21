# frozen_string_literal: true

class WebhookDelivery < ApplicationRecord
  include TenantOwned

  belongs_to :organization
  belongs_to :webhook_endpoint

  validates :event_type, presence: true
  validates :status, presence: true
end
