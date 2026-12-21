class Subscription < ApplicationRecord
  belongs_to :organization

  STATUSES = %w[inactive trialing active past_due canceled ended].freeze

  validates :plan_key, inclusion: { in: PlanCatalog::DEFAULTS.keys }
  validates :status, inclusion: { in: STATUSES }
  validates :provider, presence: true

  def active_or_trialing?
    %w[active trialing].include?(status)
  end

  def cancel!
    update!(status: "canceled", canceled_at: Time.current)
  end
end
