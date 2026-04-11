class ApplicationController < ActionController::Base
  class IdentityConverter
    def convert(str)
      str
    end
  end

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  private

  # Convert traditional Chinese to simplified for deduplication purposes.
  # Uses a lazily-initialized OpenCC converter (thread-safe class variable).
  def t2s(str)
    return str if str.blank?

    self.class.opencc_converter.convert(str)
  end
  helper_method :t2s

  def self.opencc_converter
    @opencc_converter ||= begin
      require "ropencc"
      Ropencc.open("t2s.json")
    rescue LoadError => error
      Rails.logger.warn("OpenCC unavailable, using passthrough conversion: #{error.message}")
      IdentityConverter.new
    end
  end
end
