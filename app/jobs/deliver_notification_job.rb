# frozen_string_literal: true

class DeliverNotificationJob < ApplicationJob
  include TenantContextJob

  queue_as :default
  retry_on StandardError, wait: :polynomially_longer, attempts: 5
  discard_on ActiveJob::DeserializationError

  # Idempotent by notification id: re-delivery is safe (mailer is transactional; in-app record already exists).
  def perform(notification_id:, organization_id:, actor_id: nil)
    with_tenant(organization_id: organization_id, actor_id: actor_id) do |_org, _actor|
      notification = Notification.find_by(id: notification_id, organization_id: organization_id)
      return unless notification

      user = notification.user
      return unless user&.active_for_authentication?
      return if user.deleted_at.present? || user.deactivated_at.present?

      # In-app notification is the source of truth; email is best-effort transactional delivery.
      NotificationMailer.notification_email(notification).deliver_now
    end
  end
end
