class TorrentFilenameParser
  SUB_GROUP_RE = /\A\[([^\]]+)\]/
  EPISODE_DASH_RE = /\s-\s(\d{1,3})(?:\.\d)?\s/
  EPISODE_BRACKET_RE = /[\[\(Ee](\d{2,3})[\]\)\s\.]/
  RESOLUTION_RE = /\b(4K|2160p|1080[pP]|720[pP]|480[pP]|3840x2160|1920x1080|1280x720)\b/

  def self.parse(filename)
    name = File.basename(filename.to_s, ".*")
    new(name).parse
  end

  def initialize(name)
    @name = name
  end

  def parse
    {
      sub_group:  extract_sub_group,
      episode:    extract_episode,
      resolution: extract_resolution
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
    when "2160p", "4k", "3840x2160" then "4K"
    when "1080p"                     then "1080p"
    when "720p"                      then "720p"
    when "480p"                      then "480p"
    else m[1]
    end
  end
end
