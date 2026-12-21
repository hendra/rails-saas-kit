class Task < ApplicationRecord
  include TenantOwned

  belongs_to :project
  belongs_to :assignee, class_name: "User", optional: true

  validates :title, presence: true, length: { maximum: 200 }
  validates :status, inclusion: { in: %w[todo in_progress done] }

  validate :project_belongs_to_same_organization
  validate :assignee_belongs_to_organization

  scope :search, ->(q) {
    next all if q.blank?
    where("title ILIKE :q OR description ILIKE :q", q: "%#{sanitize_sql_like(q.to_s.strip)}%")
  }

  private

  def project_belongs_to_same_organization
    return if project.blank? || organization_id.blank?
    if project.organization_id != organization_id
      errors.add(:project, "must belong to the same organization")
    end
  end

  def assignee_belongs_to_organization
    return if assignee_id.blank? || organization_id.blank?
    unless Membership.active.exists?(organization_id: organization_id, user_id: assignee_id)
      errors.add(:assignee, "must be an active member of the organization")
    end
  end
end
