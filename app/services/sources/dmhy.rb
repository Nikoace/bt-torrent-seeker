module Sources
  class Dmhy < Base
    SEARCH_URL = "https://share.dmhy.org/topics/rss/rss.xml"

    def search(keyword, filters = {})
      xml = fetch_rss("#{SEARCH_URL}?keyword=#{URI.encode_www_form_component(keyword)}&sort_id=2")
      parse_rss(xml)
    rescue Faraday::Error => e
      Rails.logger.error "Dmhy#search failed: #{e.message}"
      []
    end

    def fetch_latest(keyword, since:)
      search(keyword).select { |r| r.published_at > since }
    end

    private

    def fetch_rss(url)
      conn = Faraday.new { |f| f.options.timeout = 10; f.options.open_timeout = 5 }
      conn.get(url).body
    end

    def parse_rss(xml)
      doc = Nokogiri::XML(xml)
      doc.css("item").filter_map do |item|
        enclosure = item.at_css("enclosure")
        next unless enclosure && enclosure["url"]&.start_with?("magnet:")

        TorrentResult.new(
          title:        item.at_css("title")&.text.to_s.strip,
          magnet_uri:   enclosure["url"],
          size_bytes:   enclosure["length"]&.to_i,
          seeders:      nil,
          leechers:     nil,
          published_at: parse_time(item.at_css("pubDate")&.text),
          source_site:  "dmhy",
          source_url:   item.at_css("link")&.text.to_s.strip
        )
      end
    end
  end
end
