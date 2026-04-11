class SearchController < ApplicationController
  def index
    @query = params[:q].to_s.strip
    @animes = []

    if @query.present?
      @animes = BangumiClient.new.search_subjects(@query)
    end
  end
end
