module Sources
  class Base
    # 搜索关键词，返回 Array<TorrentResult>
    # filters: { sub_group: String, resolution: String }
    def search(keyword, filters = {})
      raise NotImplementedError, "#{self.class}#search not implemented"
    end

    # 获取番剧在 since 时间点之后的新种子，返回 Array<TorrentResult>
    def fetch_latest(keyword, since:)
      raise NotImplementedError, "#{self.class}#fetch_latest not implemented"
    end

    private

    # 解析 RFC 2822 / HTTP 日期字符串为 Time 对象
    def parse_time(str)
      Time.parse(str.to_s)
    rescue ArgumentError
      Time.now
    end

    # 将 "1.2 GiB" / "900 MiB" 等字符串转换为字节数
    def parse_size(size_str)
      return nil if size_str.nil? || size_str.strip.empty?

      value, unit = size_str.strip.split(/\s+/)
      value = value.to_f
      case unit&.upcase
      when "GIB", "GB" then (value * 1024**3).to_i
      when "MIB", "MB" then (value * 1024**2).to_i
      when "KIB", "KB" then (value * 1024).to_i
      else nil
      end
    end
  end
end
