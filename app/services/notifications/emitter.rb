# frozen_string_literal: true

module Notifications
  class Emitter
    def self.emit!(organization:, recipients:, kind:, title:, body: nil, actor: nil, resource: nil, metadata: {})
      return [] unless organization

      users = Array(recipients).compact.uniq.select { |u| u.respond_to?(:id) }
      users.map do |user|
        notification = Notification.create!(
          organization: organization,
          user: user,
          kind: kind.to_s,
          title: title.to_s,
          body: body.presence,
          metadata: (metadata || {}).merge(
            "actor_id" => actor&.id,
            "resource_type" => resource&.class&.name,
            "resource_id" => resource&.id
          ).compact
        )
        DeliverNotificationJob.perform_later(
          notification_id: notification.id,
          organization_id: organization.id,
          actor_id: actor&.id
        )
        notification
      end
    end

    def self.org_admins(organization)
      organization.users.joins(:memberships)
        .where(memberships: { organization_id: organization.id, status: "active", role: %w[owner admin] })
        .distinct
    end
  end
end
