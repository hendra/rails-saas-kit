class NotificationsController < ApplicationController
  def index
    authorize Notification
    @notifications = policy_scope(Notification).recent.limit(100)
  end

  def mark_read
    @notification = policy_scope(Notification).find(params[:id])
    authorize @notification, :update?
    @notification.mark_read!
    redirect_to notifications_path, notice: "Notification marked as read."
  end

  def mark_all_read
    authorize Notification, :index?
    policy_scope(Notification).unread.update_all(read_at: Time.current)
    redirect_to notifications_path, notice: "All notifications marked as read."
  end
end
