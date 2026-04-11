require "test_helper"

class BangumiSyncJobTest < ActiveJob::TestCase
  def job_with_calendar(fake_data)
    Class.new(BangumiSyncJob) do
      define_method(:bangumi_client) do
        client = Object.new
        client.define_singleton_method(:fetch_calendar) { fake_data }
        client
      end
    end
  end

  test "creates anime from bangumi calendar data" do
    fake_data = [ {
      weekday: { id: 1, cn: "星期一" },
      items: [ {
        bangumi_id: 99999,
        title: "Test Anime",
        title_cn: "测试番剧",
        cover_url: "https://example.com/cover.jpg",
        episode_count: 12,
        air_date: "2026-04-01",
        air_weekday: 1,
        summary: "Test summary",
        rating: 8.5
      } ]
    } ]

    assert_difference "Anime.count", 1 do
      job_with_calendar(fake_data).perform_now
    end

    anime = Anime.find_by(bangumi_id: 99999)
    assert_equal "Test Anime", anime.title
    assert_equal "测试番剧", anime.title_cn
  end

  test "updates existing anime without creating duplicate" do
    Anime.create!(bangumi_id: 99998, title: "Old Title",
                  season_year: 2026, season_quarter: 2)

    fake_data = [ {
      weekday: { id: 1, cn: "星期一" },
      items: [ {
        bangumi_id: 99998,
        title: "New Title",
        title_cn: "新标题",
        cover_url: nil, episode_count: 12,
        air_date: "2026-04-01", air_weekday: 1,
        summary: "", rating: nil
      } ]
    } ]

    assert_no_difference "Anime.count" do
      job_with_calendar(fake_data).perform_now
    end

    assert_equal "New Title", Anime.find_by(bangumi_id: 99998).title
  end
end
