module Sources
  class Nyaa < Base
    SEARCH_URL = "https://nyaa.si/"

    def search(keyword, filters = {})
      url = "#{SEARCH_URL}?page=rss&q=#{URI.encode_www_form_component(keyword)}&c=1_0&f=0"
      xml = fetch_rss(url)
      parse_rss(xml)
    rescue Faraday::Error => e
      Rails.logger.error "Nyaa#search failed: #{e.message}"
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
      doc.remove_namespaces!
      doc.css("item").filter_map do |item|
        link = item.at_css("link")&.text.to_s.strip
        next unless link.start_with?("magnet:")

        TorrentResult.new(
          title:        item.at_css("title")&.text.to_s.strip,
          magnet_uri:   link,
          size_bytes:   parse_size(item.at_css("size")&.text),
          seeders:      item.at_css("seeders")&.text&.to_i,
          leechers:     item.at_css("leechers")&.text&.to_i,
          published_at: parse_time(item.at_css("pubDate")&.text),
          source_site:  "nyaa",
          source_url:   item.at_css("guid")&.text.to_s.strip
        )
      end
    end
  end
end
