class Anime < ApplicationRecord
  has_many :torrents
  has_many :subscriptions

  validates :bangumi_id, presence: true, uniqueness: true
  validates :title, presence: true
  validates :season_year, presence: true
  validates :season_quarter, presence: true, inclusion: { in: 1..4 }

  scope :current_season, -> {
    year = Date.today.year
    quarter = (Date.today.month / 3.0).ceil
    where(season_year: year, season_quarter: quarter)
  }
end
