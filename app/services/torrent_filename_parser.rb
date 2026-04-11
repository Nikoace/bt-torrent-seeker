class TorrentFilenameParser
  SUB_GROUP_RE = /\A[\[【]([^\]】]+)[\]】]/
  EPISODE_DASH_RE = /\s-\s(\d{1,3})(?:\.\d)?(?=[\s\[\(]|\z)/
  EPISODE_BRACKET_RE = /[\[\(Ee](\d{1,3})[\]\)\s\.]/
  RESOLUTION_RE = /\b(4[Kk]|2160p|1080[pP]|720[pP]|480[pP]|3840x2160|1920x1080|1280x720)\b/
  LANGUAGE_PATTERNS = [
    [/简繁|CHS[+&]CHT|GB[+&]BIG5|双语/i, "简繁双语"],
    [/简体|简中|\bCHS\b|\bGB\b/,          "简体中文"],
    [/繁体|繁中|\bCHT\b|\bBIG5\b/,        "繁体中文"],
    [/英语|英文|\bENG\b/i,                "英语"],
    [/\bRAW\b|生肉/,                      "无字幕"],
  ].freeze

  def self.parse(filename)
    name = filename.to_s.sub(/\.[a-zA-Z0-9]{2,4}\z/, "")
    new(name).parse
  end

  def initialize(name)
    @name = name
  end

  def parse
    {
      sub_group:  extract_sub_group,
      episode:    extract_episode,
      resolution: extract_resolution,
      language:   extract_language
    }
  end

  private

  def extract_sub_group
    @name.match(SUB_GROUP_RE)&.captures&.first
  end

  def extract_episode
    m = @name.match(EPISODE_DASH_RE)
    return m[1].to_i if m

    m = @name.match(EPISODE_BRACKET_RE)
    return m[1].to_i if m

    nil
  end

  def extract_resolution
    m = @name.match(RESOLUTION_RE)
    return nil unless m

    case m[1].downcase
    when "4k", "2160p", "3840x2160"  then "4K"
    when "1080p", "1920x1080"        then "1080p"
    when "720p",  "1280x720"         then "720p"
    when "480p"                      then "480p"
    else m[1]
    end
  end

  def extract_language
    LANGUAGE_PATTERNS.each do |pattern, label|
      return label if @name.match?(pattern)
    end
    nil
  end
end
