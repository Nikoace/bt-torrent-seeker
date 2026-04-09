require "test_helper"

class Sources::BaseTest < ActiveSupport::TestCase
  test "TorrentResult is immutable data object" do
    result = Sources::TorrentResult.new(
      title: "Test", magnet_uri: "magnet:?test",
      size_bytes: 1024, seeders: 5, leechers: 1,
      published_at: Time.now, source_site: "dmhy",
      source_url: "https://dmhy.org/1"
    )
    assert_equal "Test", result.title
    assert_equal "dmhy", result.source_site
  end

  test "Registry.register and all returns adapter instances" do
    Sources::Registry.reset!
    fake_adapter_class = Class.new(Sources::Base)
    Sources::Registry.register(fake_adapter_class)
    assert_equal 1, Sources::Registry.all.length
    assert_instance_of fake_adapter_class, Sources::Registry.all.first
  ensure
    Sources::Registry.reset!
  end

  test "Base#search raises NotImplementedError" do
    adapter = Sources::Base.new
    assert_raises(NotImplementedError) { adapter.search("test") }
  end

  test "Base#fetch_latest raises NotImplementedError" do
    adapter = Sources::Base.new
    assert_raises(NotImplementedError) { adapter.fetch_latest("test", since: Time.now) }
  end

  test "Registry.register ignores duplicate adapter classes" do
    Sources::Registry.reset!
    fake = Class.new(Sources::Base)
    Sources::Registry.register(fake)
    Sources::Registry.register(fake)
    assert_equal 1, Sources::Registry.all.length
  ensure
    Sources::Registry.reset!
  end

  test "parse_size converts GiB string to bytes" do
    adapter = Sources::Base.new
    assert_in_delta 1.2 * 1024**3, adapter.send(:parse_size, "1.2 GiB"), 1
  end

  test "parse_size returns nil for unknown unit" do
    adapter = Sources::Base.new
    assert_nil adapter.send(:parse_size, "700 BYTES")
  end

  test "parse_size returns nil for blank input" do
    adapter = Sources::Base.new
    assert_nil adapter.send(:parse_size, nil)
    assert_nil adapter.send(:parse_size, "")
  end
end
