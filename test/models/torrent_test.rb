require "test_helper"

class TorrentTest < ActiveSupport::TestCase
  test "requires title and magnet_uri" do
    torrent = Torrent.new
    assert_not torrent.valid?
    assert_includes torrent.errors[:title], "不能为空字符"
    assert_includes torrent.errors[:magnet_uri], "不能为空字符"
  end

  test "magnet_uri must start with magnet:" do
    torrent = Torrent.new(title: "Test", magnet_uri: "http://invalid")
    assert_not torrent.valid?
    assert_includes torrent.errors[:magnet_uri], "must be a magnet link"
  end
end
