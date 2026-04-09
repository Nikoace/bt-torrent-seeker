class SearchAggregator
  def self.search(keyword, filters = {})
    adapters = Sources::Registry.all
    results = []
    mutex = Mutex.new

    threads = adapters.map do |adapter|
      Thread.new do
        adapter_results = adapter.search(keyword, filters)
        mutex.synchronize { results.concat(adapter_results) }
      rescue StandardError => e
        Rails.logger.error "SearchAggregator: adapter #{adapter.class} failed: #{e.message}"
      end
    end

    threads.each(&:join)
    results.sort_by { |r| -r.published_at.to_i }
  end
end
