require "test_helper"

class BangumiClientTest < ActiveSupport::TestCase
  setup do
    @json = file_fixture("bangumi_calendar.json").read
    @client = BangumiClient.new
  end

  test "fetch_calendar returns array of weekday groups" do
    stub_request_with(@json) do
      result = @client.fetch_calendar
      assert_instance_of Array, result
      assert_equal 2, result.length
    end
  end

  test "each group has weekday and items" do
    stub_request_with(@json) do
      group = @client.fetch_calendar.first
      assert_equal 1, group[:weekday][:id]
      assert_equal "星期一", group[:weekday][:cn]
      assert_instance_of Array, group[:items]
    end
  end

  test "item has required fields" do
    stub_request_with(@json) do
      item = @client.fetch_calendar.first[:items].first
      assert_equal 425998, item[:bangumi_id]
      assert_equal "葬送のフリーレン", item[:title]
      assert_equal "葬送的芙莉莲", item[:title_cn]
      assert_equal 5, item[:air_weekday]
      assert_equal "https://lain.bgm.tv/pic/cover/l/test.jpg", item[:cover_url]
      assert_equal 9.0, item[:rating]
    end
  end

  test "item with nil rating returns nil" do
    stub_request_with(@json) do
      item = @client.fetch_calendar.last[:items].first
      assert_nil item[:rating]
    end
  end

  test "item with nil cover_url returns nil" do
    stub_request_with(@json) do
      item = @client.fetch_calendar.last[:items].first
      assert_nil item[:cover_url]
    end
  end

  test "returns empty array on network error" do
    stub_error_request do
      result = @client.fetch_calendar
      assert_equal [], result
    end
  end

  private

  def stub_request_with(json, &block)
    conn = Faraday.new do |builder|
      builder.response :json
      builder.adapter :test do |stub|
        stub.get("/calendar") { [ 200, { "Content-Type" => "application/json" }, json ] }
      end
    end
    @client.instance_variable_set(:@conn, conn)
    block.call
  end

  def stub_error_request(&block)
    conn = Faraday.new do |builder|
      builder.response :json
      builder.adapter :test do |stub|
        stub.get("/calendar") { raise Faraday::ConnectionFailed, "connection refused" }
      end
    end
    @client.instance_variable_set(:@conn, conn)
    block.call
  end
end
