class UsageRecord < ApplicationRecord
  belongs_to :organization

  validates :metric, :period_key, presence: true
  validates :quantity, numericality: { greater_than_or_equal_to: 0 }

  def self.increment!(organization:, metric:, amount: 1, at: Time.current)
    period = at.utc.strftime("%Y%m")
    record = find_or_create_by!(organization: organization, metric: metric, period_key: period)
    record.with_lock do
      record.update!(quantity: record.quantity + amount)
    end
    record
  end
end
