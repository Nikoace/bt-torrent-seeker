class BangumiSyncJob < ApplicationJob
  queue_as :default

  def perform
    groups = bangumi_client.fetch_calendar

    year = Date.today.year
    quarter = (Date.today.month / 3.0).ceil

    groups.each do |group|
      group[:items].each do |item|
        Anime.find_or_initialize_by(bangumi_id: item[:bangumi_id]).tap do |anime|
          anime.assign_attributes(
            title:          item[:title],
            title_cn:       item[:title_cn],
            cover_url:      item[:cover_url],
            episode_count:  item[:episode_count],
            air_date:       item[:air_date],
            air_weekday:    item[:air_weekday],
            summary:        item[:summary],
            rating:         item[:rating],
            season_year:    year,
            season_quarter: quarter
          )
          anime.save!
        end
      end
    end

    Rails.logger.info "BangumiSyncJob: synced #{Anime.count} animes"
  end

  private

  def bangumi_client
    BangumiClient.new
  end
end
