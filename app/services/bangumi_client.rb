class BangumiClient
  BASE_URL = "https://api.bgm.tv"

  def initialize
    @conn = Faraday.new(BASE_URL) do |f|
      f.response :json
      f.options.timeout = 15
      f.options.open_timeout = 5
      f.headers["User-Agent"] = "bt-torrent-seeker/1.0 (https://github.com/local)"
      f.adapter Faraday.default_adapter
    end
  end

  # 返回当季放送表
  # 格式：[{ weekday: { id:, cn: }, items: [{ bangumi_id:, title:, title_cn:,
  #           cover_url:, episode_count:, air_date:, air_weekday:, summary:, rating: }] }]
  def fetch_calendar
    response = @conn.get("/calendar")
    body = response.body.is_a?(String) ? JSON.parse(response.body) : response.body
    Array(body).map { |group| parse_group(group) }
  rescue Faraday::Error => e
    Rails.logger.error "BangumiClient#fetch_calendar failed: #{e.message}"
    []
  end

  private

  def parse_group(group)
    {
      weekday: {
        id: group.dig("weekday", "id"),
        cn: group.dig("weekday", "cn")
      },
      items: Array(group["items"]).filter_map { |item| parse_item(item) }
    }
  end

  def parse_item(item)
    return nil unless item["id"] && item["name"]

    {
      bangumi_id:    item["id"],
      title:         item["name"],
      title_cn:      item["name_cn"].presence || item["name"],
      cover_url:     item.dig("images", "large").presence,
      episode_count: item["eps"],
      air_date:      item["air_date"],
      air_weekday:   item["air_weekday"],
      summary:       item["summary"],
      rating:        item.dig("rating", "score")
    }
  end
end
