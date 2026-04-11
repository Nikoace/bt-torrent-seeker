class Torrent < ApplicationRecord
  belongs_to :anime, optional: true

  validates :title, presence: true
  validates :magnet_uri, presence: true,
            format: { with: /\Amagnet:\?\S+\z/, message: "must be a magnet link" }

  before_create :parse_filename_metadata

  private

  def parse_filename_metadata
    parsed = TorrentFilenameParser.parse(title)
    self.sub_group      ||= parsed[:sub_group]
    self.episode_number ||= parsed[:episode]
    self.resolution     ||= parsed[:resolution]
  end
end
