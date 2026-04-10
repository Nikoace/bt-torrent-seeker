class NotificationsController < ApplicationController
  def index
    @notifications = Notification.includes(:torrent, subscription: :anime)
                                  .order(created_at: :desc)
                                  .limit(100)
  end

  def mark_read
    Notification.find(params[:id]).update!(read: true)
    render turbo_stream: turbo_stream.replace(
      "notification-badge",
      partial: "layouts/notification_badge"
    )
  end

  def mark_all_read
    Notification.unread.update_all(read: true)
    redirect_to notifications_path
  end
end
