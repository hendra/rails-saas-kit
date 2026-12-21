class Organization < ApplicationRecord
  PLAN_KEYS = %w[free pro business].freeze
  SUBSCRIPTION_STATUSES = %w[inactive trialing active past_due canceled ended].freeze

  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :invitations, dependent: :destroy
  has_many :projects, dependent: :destroy
  has_many :tasks, dependent: :destroy
  has_many :audit_events, dependent: :destroy
  has_many :notifications, dependent: :destroy
  has_many :api_keys, dependent: :destroy
  has_one :subscription, dependent: :destroy
  has_many :billing_events, dependent: :destroy
  has_many :usage_records, dependent: :destroy
  has_many :idempotency_keys, dependent: :destroy
  has_many :webhook_endpoints, dependent: :destroy
  has_many :webhook_deliveries, dependent: :destroy

  validates :name, presence: true, length: { maximum: 120 }
  validates :slug, presence: true, uniqueness: true, format: { with: /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/ }
  validates :plan_key, inclusion: { in: PLAN_KEYS }
  validates :subscription_status, inclusion: { in: SUBSCRIPTION_STATUSES }
  validates :status, inclusion: { in: %w[active suspended] }

  before_validation :normalize_slug

  scope :active, -> { where(status: "active") }

  def active?
    status == "active"
  end

  def suspended?
    status == "suspended"
  end

  def owner_memberships
    memberships.where(role: "owner", status: "active")
  end

  def active_members_count
    memberships.where(status: "active").count
  end

  def pending_invitations_count
    invitations.pending.count
  end

  def seat_count
    active_members_count + pending_invitations_count
  end

  def at_seat_limit?
    seat_count >= seat_limit
  end

  def at_project_limit?
    projects.count >= project_limit
  end

  def storage_used_bytes
    ActiveStorage::Blob
      .joins(:attachments)
      .where(active_storage_attachments: { record_type: "Project", name: "files", record_id: projects.select(:id) })
      .sum(:byte_size)
  end

  def plan
    PlanCatalog.fetch(plan_key)
  end

  def entitlements
    plan.entitlements
  end

  def allows?(feature)
    entitlements.fetch(feature.to_s, false)
  end

  def within_limit?(metric, amount = 1)
    limit = case metric.to_s
    when "members" then seat_limit
    when "projects" then project_limit
    when "storage_bytes" then storage_limit_bytes
    when "api_requests" then api_request_limit
    else
      Float::INFINITY
    end
    amount.to_i <= limit.to_i
  end

  private

  def normalize_slug
    return if slug.present?
    self.slug = name.to_s.parameterize.presence || "org-#{SecureRandom.hex(4)}"
  end
end
