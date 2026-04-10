require "test_helper"

class SubscriptionCheckJobTest < ActiveJob::TestCase
  setup do
    @anime = Anime.create!(
      bangumi_id: 77777, title: "Check Test Anime",
      title_cn: "检测测试番", season_year: 2026, season_quarter: 2
    )
    @subscription = Subscription.create!(
      anime: @anime,
      keyword: "检测测试番",
      last_checked_at: 1.hour.ago
    )
  end

  def job_with_results(results)
    Class.new(SubscriptionCheckJob) do
      define_method(:search) { |_kw, _f| results }
    end
  end

  test "creates notification when new torrent found" do
    new_torrent_result = Sources::TorrentResult.new(
      title: "[ANi] 检测测试番 - 01 [1080P].mp4",
      magnet_uri: "magnet:?xt=urn:btih:TESTTESTTEST",
      size_bytes: 700_000_000,
      seeders: 10, leechers: 2,
      published_at: 30.minutes.ago,
      source_site: "dmhy",
      source_url: "https://dmhy.org/test"
    )

    assert_difference "Notification.count", 1 do
      job_with_results([ new_torrent_result ]).perform_now
    end

    notification = Notification.last
    assert_includes notification.message, "检测测试番"
    assert_equal false, notification.read
  end

  test "does not create duplicate notification for same torrent" do
    existing_torrent = Torrent.create!(
      anime: @anime,
      title: "[ANi] 检测测试番 - 01 [1080P].mp4",
      magnet_uri: "magnet:?xt=urn:btih:AAAA",
      published_at: 2.hours.ago,
      source_site: "dmhy"
    )
    Notification.create!(
      subscription: @subscription,
      torrent: existing_torrent,
      message: "test"
    )

    result = Sources::TorrentResult.new(
      title: existing_torrent.title,
      magnet_uri: existing_torrent.magnet_uri,
      size_bytes: nil, seeders: nil, leechers: nil,
      published_at: 2.hours.ago,
      source_site: "dmhy", source_url: "https://dmhy.org/1"
    )

    assert_no_difference "Notification.count" do
      job_with_results([ result ]).perform_now
    end
  end
end
