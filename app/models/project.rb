class Project < ApplicationRecord
  include TenantOwned

  belongs_to :created_by, class_name: "User"
  has_many :tasks, dependent: :destroy
  has_many_attached :files

  validates :name, presence: true, length: { maximum: 200 }, uniqueness: { scope: :organization_id }
  validates :status, inclusion: { in: %w[active archived] }
  validate :acceptable_files

  scope :active, -> { where(status: "active") }
  scope :search, ->(q) {
    next all if q.blank?
    where("name ILIKE :q OR description ILIKE :q", q: "%#{sanitize_sql_like(q.to_s.strip)}%")
  }

  private

  def acceptable_files
    return unless files.attached?

    allowed = %w[image/png image/jpeg image/gif application/pdf text/plain text/csv]
    files.each do |file|
      errors.add(:files, "#{file.filename} is too large (max 10MB)") if file.byte_size > 10.megabytes
      errors.add(:files, "#{file.filename} has unsupported type") unless allowed.include?(file.content_type)
    end
  end
end
