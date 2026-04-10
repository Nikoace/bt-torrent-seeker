class AnimesController < ApplicationController
  def index
    @animes_by_weekday = Anime.current_season
                              .order(:air_weekday, :title_cn)
                              .group_by(&:air_weekday)
  end

  def show
    @anime = Anime.find(params[:id])
    @torrents = @anime.torrents.order(published_at: :desc)
    @subscription = Subscription.find_by(anime: @anime)
    @sub_groups = @torrents.pluck(:sub_group).uniq.compact
    @resolutions = @torrents.pluck(:resolution).uniq.compact
  end
end
