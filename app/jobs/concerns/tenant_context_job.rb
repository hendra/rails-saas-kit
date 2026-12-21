# frozen_string_literal: true

module TenantContextJob
  extend ActiveSupport::Concern

  class_methods do
    def with_tenant_context(organization_id:, actor_id: nil)
      { "organization_id" => organization_id, "actor_id" => actor_id }
    end
  end

  private

  def with_tenant(organization_id:, actor_id: nil)
    organization = Organization.find_by(id: organization_id)
    actor = actor_id.present? ? User.find_by(id: actor_id) : nil
    membership = actor && organization ? actor.memberships.active.find_by(organization_id: organization.id) : nil

    Current.set(organization: organization, user: actor, membership: membership) do
      yield organization, actor
    end
  end
end
