require "test_helper"

class TorrentFilenameParserTest < ActiveSupport::TestCase
  test "extracts sub_group from brackets at start" do
    result = TorrentFilenameParser.parse("[ANi] 葬送的芙莉莲 - 28 [1080P][Baha][WEB-DL].mp4")
    assert_equal "ANi", result[:sub_group]
  end

  test "extracts episode number from dash pattern" do
    result = TorrentFilenameParser.parse("[ANi] 葬送的芙莉莲 - 28 [1080P].mp4")
    assert_equal 28, result[:episode]
  end

  test "extracts episode number from bracket pattern" do
    result = TorrentFilenameParser.parse("[桜都字幕组][败犬女主太多了！][01][1080p].mkv")
    assert_equal 1, result[:episode]
  end

  test "normalizes resolution to 1080p" do
    result = TorrentFilenameParser.parse("[ANi] Test - 01 [1080P].mp4")
    assert_equal "1080p", result[:resolution]
  end

  test "normalizes resolution to 4K" do
    result = TorrentFilenameParser.parse("[NC-Raws] Test - 01 (3840x2160 HEVC).mkv")
    assert_equal "4K", result[:resolution]
  end

  test "returns nil for missing fields" do
    result = TorrentFilenameParser.parse("random.mkv")
    assert_nil result[:sub_group]
    assert_nil result[:episode]
    assert_nil result[:resolution]
  end

  test "extracts episode when number immediately followed by bracket (no space)" do
    result = TorrentFilenameParser.parse("[SubGroup] Anime Name - 28[1080p].mkv")
    assert_equal 28, result[:episode]
  end

  test "extracts single-digit episode from bracket pattern" do
    result = TorrentFilenameParser.parse("[字幕组][番名][1][1080p].mkv")
    assert_equal 1, result[:episode]
  end

  test "normalizes 1920x1080 resolution to 1080p" do
    result = TorrentFilenameParser.parse("[NC-Raws] Test - 01 (1920x1080 HEVC).mkv")
    assert_equal "1080p", result[:resolution]
  end

  test "normalizes lowercase 4k to 4K" do
    result = TorrentFilenameParser.parse("[SubGroup] Test - 01 [4k].mkv")
    assert_equal "4K", result[:resolution]
  end
end
