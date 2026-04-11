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
    # @sub_groups: { simplified_key => display_name } for deduplication
    @sub_groups  = @results.filter_map { |r| r[:meta][:sub_group] }
                           .each_with_object({}) { |sg, h| h[t2s(sg)] ||= sg }
                           .sort_by { |k, _| k }.to_h
    @resolutions = @results.filter_map { |r| r[:meta][:resolution] }.uniq
                           .sort_by { |r| %w[4K 1080p 720p 480p].index(r) || 99 }
    @languages   = @results.filter_map { |r| r[:meta][:language] }.uniq
    @sources     = @results.map { |r| r[:result].source_site }.uniq.sort
  end

  def from_bangumi
    bangumi_id = params[:bangumi_id].to_i
    anime = Anime.find_by(bangumi_id: bangumi_id)

    unless anime
      data = BangumiClient.new.fetch_subject(bangumi_id)
      if data
        today = Date.today
        data[:season_year]    ||= today.year
        data[:season_quarter] ||= (today.month / 3.0).ceil.to_i
        anime = Anime.create!(data)
      else
        redirect_to root_path, alert: t("controllers.animes.fetch_failed")
        return
      end
    end

    redirect_to anime_path(anime)
  end
end
