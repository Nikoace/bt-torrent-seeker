require "test_helper"

class SearchAggregatorTest < ActiveSupport::TestCase
  # Fake adapter classes for testing
  class FakeAdapterA
    RESULT = Sources::TorrentResult.new(
      title: "Test A", magnet_uri: "magnet:?aaa",
      size_bytes: 1024, seeders: 10, leechers: 2,
      published_at: 1.hour.ago, source_site: "dmhy",
      source_url: "https://dmhy.org/1"
    )

    def search(keyword, filters = {})
      [ RESULT ]
    end
  end

  class FakeAdapterB
    RESULT = Sources::TorrentResult.new(
      title: "Test B", magnet_uri: "magnet:?bbb",
      size_bytes: 2048, seeders: 5, leechers: 1,
      published_at: 2.hours.ago, source_site: "nyaa",
      source_url: "https://nyaa.si/2"
    )

    def search(keyword, filters = {})
      [ RESULT ]
    end
  end

  class FailingAdapter
    def search(keyword, filters = {})
      raise Faraday::Error, "connection failed"
    end
  end

  class GoodAdapter
    RESULT = Sources::TorrentResult.new(
      title: "Good", magnet_uri: "magnet:?good",
      size_bytes: 100, seeders: 1, leechers: 0,
      published_at: Time.now, source_site: "nyaa",
      source_url: "https://nyaa.si/1"
    )

    def search(keyword, filters = {})
      [ RESULT ]
    end
  end

  def with_adapters(*adapter_classes)
    original = Sources::Registry.instance_variable_get(:@adapters).dup
    Sources::Registry.instance_variable_set(:@adapters, adapter_classes)
    yield
  ensure
    Sources::Registry.instance_variable_set(:@adapters, original)
  end

  setup do
    with_adapters(FakeAdapterA, FakeAdapterB) do
      @results = SearchAggregator.search("keyword")
    end
  end

  test "returns results from all adapters" do
    assert_equal 2, @results.length
  end

  test "results are sorted by published_at desc" do
    assert @results.first.published_at > @results.last.published_at
  end

  test "returns empty array when no adapters registered" do
    with_adapters do
      result = SearchAggregator.search("keyword")
      assert_equal [], result
    end
  end

  test "skips failed adapter and returns results from others" do
    with_adapters(FailingAdapter, GoodAdapter) do
      results = SearchAggregator.search("keyword")
      assert_equal 1, results.length
      assert_equal "Good", results.first.title
    end
  end
end
