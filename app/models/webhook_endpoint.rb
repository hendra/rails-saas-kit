# frozen_string_literal: true

class WebhookEndpoint < ApplicationRecord
  include TenantOwned

  belongs_to :organization
  has_many :webhook_deliveries, dependent: :destroy

  validates :url, presence: true, format: { with: URI::DEFAULT_PARSER.make_regexp(%w[http https]), message: "must be an http(s) URL" }
  validates :secret_digest, presence: true
  validates :events, presence: true
end
