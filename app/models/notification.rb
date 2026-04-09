class Notification < ApplicationRecord
  belongs_to :subscription
  belongs_to :torrent

  scope :unread, -> { where(read: false) }
end
