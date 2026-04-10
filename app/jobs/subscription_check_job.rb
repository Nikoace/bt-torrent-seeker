class SubscriptionCheckJob < ApplicationJob
  queue_as :default

  def perform
    Subscription.active.includes(:anime).each do |subscription|
      check_subscription(subscription)
      subscription.update_column(:last_checked_at, Time.current)
    end
  end

  private

  def search(keyword, filters)
    SearchAggregator.search(keyword, filters)
  end

  def check_subscription(subscription)
    since = subscription.last_checked_at || 7.days.ago
    filters = {
      sub_group:  subscription.sub_group.presence,
      resolution: subscription.resolution.presence
    }.compact

    results = search(subscription.keyword, filters)
    new_results = results.select { |r| r.published_at > since }

    new_results.each do |result|
      next if Torrent.exists?(magnet_uri: result.magnet_uri)

      torrent = Torrent.create!(
        anime:        subscription.anime,
        title:        result.title,
        magnet_uri:   result.magnet_uri,
        size_bytes:   result.size_bytes,
        seeders:      result.seeders,
        leechers:     result.leechers,
        published_at: result.published_at,
        source_site:  result.source_site,
        source_url:   result.source_url
      )

      ep = torrent.episode_number
      ep_text = ep ? "第#{ep}集" : "新种子"
      Notification.create!(
        subscription: subscription,
        torrent:      torrent,
        message:      "#{subscription.anime.title_cn} #{ep_text} [#{torrent.sub_group}] [#{torrent.resolution}] 已更新"
      )
    end
  end
end
