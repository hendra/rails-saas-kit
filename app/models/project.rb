class Project < ApplicationRecord
  include TenantOwned

  belongs_to :created_by, class_name: "User"
  has_many :tasks, dependent: :destroy
  has_many_attached :files

  validates :name, presence: true, length: { maximum: 200 }, uniqueness: { scope: :organization_id }
  validates :status, inclusion: { in: %w[active archived] }
  validate :acceptable_files
  validate :within_storage_limit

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

  def within_storage_limit
    return unless files.attached?
    org = organization
    return unless org

    other_project_ids = org.projects.where.not(id: id).select(:id)
    other_blob_bytes = ActiveStorage::Blob
      .joins(:attachments)
      .where(active_storage_attachments: { record_type: "Project", name: "files", record_id: other_project_ids })
      .sum(:byte_size)

    current_bytes = files.attachments.sum { |a| a.blob&.byte_size.to_i }
    total = other_blob_bytes + current_bytes
    return if total <= org.storage_limit_bytes.to_i

    errors.add(:files, "would exceed organization storage limit (#{ActiveSupport::NumberHelper.number_to_human_size(org.storage_limit_bytes)})")
  end
end
