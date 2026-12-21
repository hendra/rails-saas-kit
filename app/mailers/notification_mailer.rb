# frozen_string_literal: true

class NotificationMailer < ApplicationMailer
  def notification_email(notification)
    @notification = notification
    @user = notification.user
    @organization = notification.organization

    mail(
      to: @user.email,
      subject: "[#{@organization&.name || "RailsSaaSKit"}] #{@notification.title}"
    )
  end
end
