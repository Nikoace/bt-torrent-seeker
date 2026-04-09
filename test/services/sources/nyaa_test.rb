require "test_helper"

class Sources::NyaaTest < ActiveSupport::TestCase
  setup do
    rss_xml = file_fixture("nyaa_rss.xml").read

    adapter_class = Class.new(Sources::Nyaa) do
      define_method(:fetch_rss) { |_url| rss_xml }
    end

    @adapter = adapter_class.new
    @results = @adapter.search("Frieren")
  end

  test "returns TorrentResult array" do
    assert_equal 1, @results.length
    assert_instance_of Sources::TorrentResult, @results.first
  end

  test "result has magnet from link element" do
    assert @results.first.magnet_uri.start_with?("magnet:")
  end

  test "result has seeders from nyaa namespace" do
    assert_equal 45, @results.first.seeders
  end

  test "result has size_bytes parsed from MiB string" do
    assert_in_delta 700.3 * 1024**2, @results.first.size_bytes, 1024
  end

  test "result has source_url from guid" do
    assert_equal "https://nyaa.si/view/9999", @results.first.source_url
  end
end
