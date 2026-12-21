class Membership < ApplicationRecord
  ROLES = %w[owner admin member viewer].freeze
  STATUSES = %w[active invited suspended left].freeze

  belongs_to :user
  belongs_to :organization

  validates :role, inclusion: { in: ROLES }
  validates :status, inclusion: { in: STATUSES }
  validates :user_id, uniqueness: { scope: :organization_id }

  scope :active, -> { where(status: "active") }
  scope :owners, -> { where(role: "owner") }

  before_destroy :prevent_last_owner_destroy
  before_update :prevent_last_owner_demotion, if: -> { will_save_change_to_role? || will_save_change_to_status? }

  def owner? = role == "owner"
  def admin? = role == "admin"
  def member? = role == "member"
  def viewer? = role == "viewer"
  def active? = status == "active"

  def can_manage_members?
    owner? || admin?
  end

  def can_manage_billing?
    owner?
  end

  def can_write?
    owner? || admin? || member?
  end

  private

  def prevent_last_owner_destroy
    return unless owner? && active?
    if organization.owner_memberships.where.not(id: id).none?
      errors.add(:base, "Organization must have at least one owner")
      throw :abort
    end
  end

  def prevent_last_owner_demotion
    return unless role_was == "owner" && status_was == "active"
    return if owner? && active?
    if organization.owner_memberships.where.not(id: id).none?
      errors.add(:base, "Organization must have at least one owner")
      throw :abort
    end
  end
end
