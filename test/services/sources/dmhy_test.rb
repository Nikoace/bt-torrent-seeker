require "test_helper"

class Sources::DmhyTest < ActiveSupport::TestCase
  setup do
    rss_xml = file_fixture("dmhy_rss.xml").read

    adapter_class = Class.new(Sources::Dmhy) do
      define_method(:fetch_rss) { |_url| rss_xml }
    end

    @adapter = adapter_class.new
    @results = @adapter.search("葬送的芙莉莲")
  end

  test "returns TorrentResult array" do
    assert_equal 2, @results.length
    assert_instance_of Sources::TorrentResult, @results.first
  end

  test "result has correct magnet_uri" do
    assert @results.first.magnet_uri.start_with?("magnet:")
  end

  test "result has correct source_site" do
    assert_equal "dmhy", @results.first.source_site
  end

  test "result has size_bytes from enclosure length" do
    assert_equal 734003200, @results.first.size_bytes
  end

  test "result has published_at parsed as Time" do
    assert_instance_of Time, @results.first.published_at
    assert @results.first.published_at > Time.parse("2026-04-01")
  end
end
