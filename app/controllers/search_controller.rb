class SearchController < ApplicationController
  def index
    @query = params[:q].to_s.strip
    @results = []

    if @query.present?
      filters = {
        sub_group:  params[:sub_group].presence,
        resolution: params[:resolution].presence
      }.compact
      @results = SearchAggregator.search(@query, filters)
    end
  end
end
