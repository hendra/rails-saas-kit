# frozen_string_literal: true

class WebhookEndpoint < ApplicationRecord
  include TenantOwned

  belongs_to :organization
  has_many :webhook_deliveries, dependent: :destroy

  validates :url, presence: true
  validates :secret_digest, presence: true
  validates :events, presence: true
end
