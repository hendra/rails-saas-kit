class Project < ApplicationRecord
  include TenantOwned

  belongs_to :created_by, class_name: "User"
  has_many :tasks, dependent: :destroy
  has_many_attached :files

  validates :name, presence: true, length: { maximum: 200 }, uniqueness: { scope: :organization_id }
  validates :status, inclusion: { in: %w[active archived] }

  scope :active, -> { where(status: "active") }
  scope :search, ->(q) {
    next all if q.blank?
    where("name ILIKE :q OR description ILIKE :q", q: "%#{sanitize_sql_like(q.to_s.strip)}%")
  }
end
