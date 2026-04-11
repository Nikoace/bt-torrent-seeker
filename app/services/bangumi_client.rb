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
    Array(response.body).map { |group| parse_group(group) }
  rescue Faraday::Error => e
    Rails.logger.error "BangumiClient#fetch_calendar failed: #{e.message}"
    []
  end

  # 搜索番剧，返回与 parse_item 相同格式的 hash 数组
  def search_subjects(keyword)
    encoded = CGI.escape(keyword.to_s)
    response = @conn.get("/search/subject/#{encoded}", type: 2, responseGroup: "small")
    Array(response.body["list"]).filter_map { |item| parse_item(item) }
  rescue Faraday::Error => e
    Rails.logger.error "BangumiClient#search_subjects failed: #{e.message}"
    []
  end

  # 获取指定 bangumi_id 的番剧详情，失败时返回 nil
  def fetch_subject(bangumi_id)
    response = @conn.get("/subject/#{bangumi_id.to_i}")
    parse_item(response.body)
  rescue Faraday::Error => e
    Rails.logger.error "BangumiClient#fetch_subject failed: #{e.message}"
    nil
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

    air_date = Date.parse(item["air_date"].to_s) rescue nil
    season_year    = air_date&.year
    season_quarter = air_date ? (air_date.month / 3.0).ceil : nil

    {
      bangumi_id:     item["id"],
      title:          item["name"],
      title_cn:       item["name_cn"].presence || item["name"],
      cover_url:      item.dig("images", "large").presence,
      episode_count:  item["eps"],
      air_date:       item["air_date"],
      air_weekday:    item["air_weekday"],
      summary:        item["summary"],
      rating:         item.dig("rating", "score"),
      season_year:    season_year,
      season_quarter: season_quarter
    }
  end
end
