require "test_helper"

class SubscriptionTest < ActiveSupport::TestCase
  test "requires anime" do
    sub = Subscription.new
    assert_not sub.valid?
    assert_includes sub.errors[:anime], "must exist"
  end

  test "active defaults to true" do
    anime = Anime.create!(
      bangumi_id: 1, title: "Test Anime",
      season_year: 2026, season_quarter: 2
    )
    sub = Subscription.create!(anime: anime, keyword: "Test Anime")
    assert sub.active?
  end
end
