module Sources
  # 不可变数据对象，代表一条从 BT 站抓取的种子结果
  TorrentResult = Data.define(
    :title,
    :magnet_uri,
    :size_bytes,   # Integer，单位字节，无法获取时为 nil
    :seeders,      # Integer，无法获取时为 nil
    :leechers,     # Integer，无法获取时为 nil
    :published_at, # Time 对象
    :source_site,  # String，如 "dmhy" / "nyaa"
    :source_url    # String，种子详情页 URL
  )
end
