# frozen_string_literal: true

class IdempotencyKey < ApplicationRecord
  include TenantOwned

  belongs_to :organization

  validates :key, presence: true, length: { maximum: 255 }
  validates :request_path, presence: true
  validates :request_method, presence: true
  validates :request_hash, presence: true
  validates :key, uniqueness: { scope: :organization_id }
end
