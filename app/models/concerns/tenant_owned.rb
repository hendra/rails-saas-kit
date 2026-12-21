module TenantOwned
  extend ActiveSupport::Concern

  included do
    belongs_to :organization
    validates :organization, presence: true

    scope :for_organization, ->(org) { where(organization_id: org.is_a?(Organization) ? org.id : org) }

    before_validation :assign_current_organization, on: :create

    validate :organization_matches_current, on: :create
  end

  private

  def assign_current_organization
    self.organization ||= Current.organization if respond_to?(:organization=)
  end

  def organization_matches_current
    return unless Current.organization
    return if organization_id == Current.organization.id
    errors.add(:organization, "does not match current tenant context")
  end
end
