class Subscription < ApplicationRecord
  belongs_to :anime
  has_many :notifications

  validates :anime, presence: true

  scope :active, -> { where(active: true) }
end
