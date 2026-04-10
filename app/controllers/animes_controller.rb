class AnimesController < ApplicationController
  def index
    @animes_by_weekday = Anime.current_season
                              .order(:air_weekday, :title_cn)
                              .group_by(&:air_weekday)
  end

  def show
    @anime = Anime.find(params[:id])
    @subscription = Subscription.find_by(anime: @anime)
  end

  def torrents
    @anime = Anime.find(params[:id])
    keyword = @anime.title_cn.presence || @anime.title
    raw = SearchAggregator.search(keyword)
    @results = raw.map do |r|
      parsed = TorrentFilenameParser.parse(r.title)
      { result: r, meta: parsed }
    end
    @sub_groups  = @results.filter_map { |r| r[:meta][:sub_group] }.uniq
    @resolutions = @results.filter_map { |r| r[:meta][:resolution] }.uniq
  end
end
