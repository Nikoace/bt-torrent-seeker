# 动画BT下载聚合站 MVP 实现计划

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 构建一个本地运行的动画BT下载聚合站，支持跨站搜索、磁力链接获取、追番订阅和站内通知。

**Architecture:** Rails 8 单体应用，Source Adapter 插件化架构抓取多个BT站RSS，Bangumi.tv API 提供番剧元数据，Solid Queue 处理定时同步与订阅检查，Hotwire 实现无刷新交互。

**Tech Stack:** Ruby on Rails 8, SQLite3, Solid Queue, Hotwire (Turbo + Stimulus), Tailwind CSS, Faraday, Nokogiri

---

## 文件结构总览

```
bt-torrent-seeker/
├── app/
│   ├── controllers/
│   │   ├── animes_controller.rb        # 首页(index) + 番剧详情(show)
│   │   ├── search_controller.rb        # 聚合搜索
│   │   ├── subscriptions_controller.rb # 追番订阅 CRUD
│   │   └── notifications_controller.rb # 站内通知 + 标记已读
│   ├── jobs/
│   │   ├── bangumi_sync_job.rb         # 每日同步 Bangumi 当季新番
│   │   └── subscription_check_job.rb  # 每30分钟检查新集
│   ├── models/
│   │   ├── anime.rb
│   │   ├── torrent.rb                  # before_create 调用 Parser
│   │   ├── subscription.rb
│   │   └── notification.rb
│   ├── services/
│   │   ├── bangumi_client.rb           # Bangumi.tv API v0 客户端
│   │   ├── search_aggregator.rb        # 并行调用所有 adapter
│   │   ├── torrent_filename_parser.rb  # 从文件名提取集数/字幕组/分辨率
│   │   └── sources/
│   │       ├── base.rb                 # 抽象基类 + TorrentResult struct
│   │       ├── registry.rb             # 已注册 adapter 列表
│   │       ├── dmhy.rb                 # 动漫花园 RSS adapter
│   │       └── nyaa.rb                 # nyaa.si RSS adapter
│   ├── javascript/controllers/
│   │   ├── magnet_copy_controller.js   # 批量复制磁力链 + 复选框
│   │   └── torrent_filter_controller.js # 前端过滤字幕组/分辨率
│   └── views/
│       ├── layouts/application.html.erb # 导航栏 + 通知红点
│       ├── animes/
│       │   ├── index.html.erb          # 番剧卡片网格（首页）
│       │   └── show.html.erb           # 番剧详情 + 种子列表
│       ├── search/
│       │   └── index.html.erb          # 搜索页 + Turbo Frame 结果
│       ├── subscriptions/
│       │   └── index.html.erb          # 订阅管理列表
│       └── notifications/
│           └── index.html.erb          # 通知中心
├── config/
│   ├── initializers/sources.rb         # 注册启用的 adapter
│   └── recurring.yml                   # Solid Queue 定时任务配置
├── db/migrate/
│   ├── XXXX_create_animes.rb
│   ├── XXXX_create_torrents.rb
│   ├── XXXX_create_subscriptions.rb
│   └── XXXX_create_notifications.rb
└── test/
    ├── services/
    │   ├── torrent_filename_parser_test.rb
    │   ├── bangumi_client_test.rb
    │   └── search_aggregator_test.rb
    ├── sources/
    │   ├── dmhy_test.rb
    │   └── nyaa_test.rb
    ├── jobs/
    │   ├── bangumi_sync_job_test.rb
    │   └── subscription_check_job_test.rb
    └── models/
        ├── torrent_test.rb
        └── subscription_test.rb
```

---

## Task 1: 项目初始化

**Files:**
- Create: `Gemfile`（修改）
- Create: `config/initializers/sources.rb`
- Create: `config/recurring.yml`

- [ ] **Step 1: 创建 Rails 8 项目**

```bash
cd /home/niko/hobby/bt-torrent-seeker
# 先清空目录内容（如果有）再创建，或在父目录创建后移入
cd /home/niko/hobby
rails new bt-torrent-seeker --database=sqlite3 --css=tailwind
cd bt-torrent-seeker
```

预期输出：大量 `create` 日志，最后显示 `Bundle complete!`

- [ ] **Step 2: 添加所需 gem**

打开 `Gemfile`，在文件末尾添加：

```ruby
gem "faraday"
gem "nokogiri"  # 通常已包含，确认存在即可
```

- [ ] **Step 3: 安装 gem**

```bash
bundle install
```

预期输出：`Bundle complete! XX gems now installed.`

- [ ] **Step 4: 验证 Rails 版本**

```bash
bin/rails --version
```

预期输出：`Rails 8.x.x`

- [ ] **Step 5: 初始化 git 并提交**

```bash
git init
git add .
git commit -m "feat: initialize Rails 8 project with Tailwind and Faraday"
```

---

## Task 2: 数据库 Migration 与 Model

**Files:**
- Create: `db/migrate/XXXX_create_animes.rb`
- Create: `db/migrate/XXXX_create_torrents.rb`
- Create: `db/migrate/XXXX_create_subscriptions.rb`
- Create: `db/migrate/XXXX_create_notifications.rb`
- Create: `app/models/anime.rb`
- Create: `app/models/torrent.rb`
- Create: `app/models/subscription.rb`
- Create: `app/models/notification.rb`
- Test: `test/models/torrent_test.rb`
- Test: `test/models/subscription_test.rb`

- [ ] **Step 1: 生成 migration**

```bash
bin/rails generate migration CreateAnimes \
  bangumi_id:integer:uniq title:string title_cn:string \
  cover_url:string episode_count:integer air_date:date \
  air_weekday:integer summary:text rating:decimal \
  season_year:integer season_quarter:integer

bin/rails generate migration CreateTorrents \
  anime:references title:string magnet_uri:text \
  size_bytes:bigint seeders:integer leechers:integer \
  published_at:datetime source_site:string source_url:string \
  episode_number:integer sub_group:string resolution:string

bin/rails generate migration CreateSubscriptions \
  anime:references keyword:string sub_group:string \
  resolution:string active:boolean last_checked_at:datetime

bin/rails generate migration CreateNotifications \
  subscription:references torrent:references \
  message:string read:boolean
```

- [ ] **Step 2: 为 torrents 中 anime_id 加 optional，为 notifications 加默认值**

打开最新的 `CreateTorrents` migration 文件（在 `db/migrate/` 目录中，文件名含时间戳），找到 `t.references :anime` 这一行，改为：

```ruby
t.references :anime, null: true, foreign_key: true
```

打开最新的 `CreateNotifications` migration 文件，找到 `t.boolean :read` 这一行，改为：

```ruby
t.boolean :read, default: false, null: false
```

打开最新的 `CreateSubscriptions` migration 文件，找到 `t.boolean :active` 这一行，改为：

```ruby
t.boolean :active, default: true, null: false
```

- [ ] **Step 3: 执行 migration**

```bash
bin/rails db:migrate
```

预期输出：四条 `CreateXxx: migrated` 日志

- [ ] **Step 4: 写 Torrent model 测试**

新建 `test/models/torrent_test.rb`：

```ruby
require "test_helper"

class TorrentTest < ActiveSupport::TestCase
  test "requires title and magnet_uri" do
    torrent = Torrent.new
    assert_not torrent.valid?
    assert_includes torrent.errors[:title], "can't be blank"
    assert_includes torrent.errors[:magnet_uri], "can't be blank"
  end

  test "magnet_uri must start with magnet:" do
    torrent = Torrent.new(title: "Test", magnet_uri: "http://invalid")
    assert_not torrent.valid?
    assert_includes torrent.errors[:magnet_uri], "must be a magnet link"
  end
end
```

- [ ] **Step 5: 运行测试，确认失败**

```bash
bin/rails test test/models/torrent_test.rb
```

预期输出：`2 failures` 或 `NameError`（Torrent model 还没有 validation）

- [ ] **Step 6: 写 Torrent model**

将 `app/models/torrent.rb` 改为：

```ruby
class Torrent < ApplicationRecord
  belongs_to :anime, optional: true

  validates :title, presence: true
  validates :magnet_uri, presence: true,
            format: { with: /\Amagnet:/, message: "must be a magnet link" }

  before_create :parse_filename_metadata

  private

  def parse_filename_metadata
    parsed = TorrentFilenameParser.parse(title)
    self.sub_group      ||= parsed[:sub_group]
    self.episode_number ||= parsed[:episode]
    self.resolution     ||= parsed[:resolution]
  end
end
```

- [ ] **Step 7: 写 Subscription model 测试**

新建 `test/models/subscription_test.rb`：

```ruby
require "test_helper"

class SubscriptionTest < ActiveSupport::TestCase
  test "requires anime_id" do
    sub = Subscription.new
    assert_not sub.valid?
    assert_includes sub.errors[:anime], "must exist"
  end

  test "active defaults to true" do
    anime = Anime.create!(
      bangumi_id: 1, title: "Test Anime",
      season_year: 2026, season_quarter: 2
    )
    sub = Subscription.create!(anime: anime, keyword: "Test Anime")
    assert sub.active?
  end
end
```

- [ ] **Step 8: 运行测试，确认失败**

```bash
bin/rails test test/models/subscription_test.rb
```

预期输出：失败（model 尚无 validation）

- [ ] **Step 9: 写其余 model 文件**

`app/models/anime.rb`:
```ruby
class Anime < ApplicationRecord
  has_many :torrents
  has_many :subscriptions

  validates :bangumi_id, presence: true, uniqueness: true
  validates :title, presence: true
  validates :season_year, presence: true
  validates :season_quarter, presence: true, inclusion: { in: 1..4 }

  scope :current_season, -> {
    year = Date.today.year
    quarter = (Date.today.month / 3.0).ceil
    where(season_year: year, season_quarter: quarter)
  }
end
```

`app/models/subscription.rb`:
```ruby
class Subscription < ApplicationRecord
  belongs_to :anime
  has_many :notifications

  validates :anime, presence: true

  scope :active, -> { where(active: true) }
end
```

`app/models/notification.rb`:
```ruby
class Notification < ApplicationRecord
  belongs_to :subscription
  belongs_to :torrent

  scope :unread, -> { where(read: false) }
end
```

- [ ] **Step 10: 运行所有 model 测试**

```bash
bin/rails test test/models/
```

预期输出：`4 runs, 4 assertions, 0 failures, 0 errors`

- [ ] **Step 11: Commit**

```bash
git add db/ app/models/ test/models/
git commit -m "feat: add data models for Anime, Torrent, Subscription, Notification"
```

---

## Task 3: TorrentFilenameParser Service

**Files:**
- Create: `app/services/torrent_filename_parser.rb`
- Test: `test/services/torrent_filename_parser_test.rb`

- [ ] **Step 1: 写测试**

新建 `test/services/torrent_filename_parser_test.rb`：

```ruby
require "test_helper"

class TorrentFilenameParserTest < ActiveSupport::TestCase
  test "extracts sub_group from brackets at start" do
    result = TorrentFilenameParser.parse("[ANi] 葬送的芙莉莲 - 28 [1080P][Baha][WEB-DL].mp4")
    assert_equal "ANi", result[:sub_group]
  end

  test "extracts episode number from dash pattern" do
    result = TorrentFilenameParser.parse("[ANi] 葬送的芙莉莲 - 28 [1080P].mp4")
    assert_equal 28, result[:episode]
  end

  test "extracts episode number from bracket pattern" do
    result = TorrentFilenameParser.parse("[桜都字幕组][败犬女主太多了！][01][1080p].mkv")
    assert_equal 1, result[:episode]
  end

  test "normalizes resolution to 1080p" do
    result = TorrentFilenameParser.parse("[ANi] Test - 01 [1080P].mp4")
    assert_equal "1080p", result[:resolution]
  end

  test "normalizes resolution to 4K" do
    result = TorrentFilenameParser.parse("[NC-Raws] Test - 01 (3840x2160 HEVC).mkv")
    assert_equal "4K", result[:resolution]
  end

  test "returns nil for missing fields" do
    result = TorrentFilenameParser.parse("random.mkv")
    assert_nil result[:sub_group]
    assert_nil result[:episode]
    assert_nil result[:resolution]
  end
end
```

- [ ] **Step 2: 运行测试，确认失败**

```bash
bin/rails test test/services/torrent_filename_parser_test.rb
```

预期输出：`NameError: uninitialized constant TorrentFilenameParser`

- [ ] **Step 3: 实现 Parser**

新建 `app/services/torrent_filename_parser.rb`：

```ruby
class TorrentFilenameParser
  SUB_GROUP_RE = /\A\[([^\]]+)\]/
  EPISODE_DASH_RE = /\s-\s(\d{1,3})(?:\.\d)?\s/
  EPISODE_BRACKET_RE = /[\[\(Ee](\d{2,3})[\]\)\s\.]/
  RESOLUTION_RE = /\b(4K|2160p|1080[pP]|720[pP]|480[pP]|3840x2160|1920x1080|1280x720)\b/

  def self.parse(filename)
    name = File.basename(filename.to_s, ".*")
    new(name).parse
  end

  def initialize(name)
    @name = name
  end

  def parse
    {
      sub_group:  extract_sub_group,
      episode:    extract_episode,
      resolution: extract_resolution
    }
  end

  private

  def extract_sub_group
    @name.match(SUB_GROUP_RE)&.captures&.first
  end

  def extract_episode
    m = @name.match(EPISODE_DASH_RE)
    return m[1].to_i if m

    m = @name.match(EPISODE_BRACKET_RE)
    return m[1].to_i if m

    nil
  end

  def extract_resolution
    m = @name.match(RESOLUTION_RE)
    return nil unless m

    case m[1].downcase
    when "2160p", "4k", "3840x2160" then "4K"
    when "1080p"                     then "1080p"
    when "720p"                      then "720p"
    when "480p"                      then "480p"
    else m[1]
    end
  end
end
```

- [ ] **Step 4: 运行测试，确认通过**

```bash
bin/rails test test/services/torrent_filename_parser_test.rb
```

预期输出：`6 runs, 6 assertions, 0 failures, 0 errors`

- [ ] **Step 5: Commit**

```bash
git add app/services/torrent_filename_parser.rb test/services/torrent_filename_parser_test.rb
git commit -m "feat: add TorrentFilenameParser for episode/sub_group/resolution extraction"
```

---

## Task 4: Source Adapter 基础架构

**Files:**
- Create: `app/services/sources/base.rb`
- Create: `app/services/sources/registry.rb`
- Create: `config/initializers/sources.rb`

- [ ] **Step 1: 创建 TorrentResult 数据类和 Base 抽象类**

新建 `app/services/sources/base.rb`：

```ruby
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

  class Base
    # 搜索关键词，返回 Array<TorrentResult>
    # filters: { sub_group: String, resolution: String }
    def search(keyword, filters = {})
      raise NotImplementedError, "#{self.class}#search not implemented"
    end

    # 获取番剧在 since 时间点之后的新种子，返回 Array<TorrentResult>
    def fetch_latest(keyword, since:)
      raise NotImplementedError, "#{self.class}#fetch_latest not implemented"
    end

    private

    # 将 "1.2 GiB" / "900 MiB" 等字符串转换为字节数
    def parse_size(size_str)
      return nil if size_str.blank?

      value, unit = size_str.strip.split(/\s+/)
      value = value.to_f
      case unit&.upcase
      when "GIB", "GB" then (value * 1024**3).to_i
      when "MIB", "MB" then (value * 1024**2).to_i
      when "KIB", "KB" then (value * 1024).to_i
      else value.to_i
      end
    end
  end
end
```

- [ ] **Step 2: 创建 Registry**

新建 `app/services/sources/registry.rb`：

```ruby
module Sources
  module Registry
    @adapters = []

    def self.register(adapter_class)
      @adapters << adapter_class
    end

    def self.all
      @adapters.map(&:new)
    end

    def self.reset!
      @adapters = []
    end
  end
end
```

- [ ] **Step 3: 创建 initializer（暂时为空，Task 5/6 完成后再填充）**

新建 `config/initializers/sources.rb`：

```ruby
# 在 Task 5 和 Task 6 完成后取消注释：
# require "sources/dmhy"
# require "sources/nyaa"
# Sources::Registry.register(Sources::Dmhy)
# Sources::Registry.register(Sources::Nyaa)
```

- [ ] **Step 4: Commit**

```bash
git add app/services/sources/ config/initializers/sources.rb
git commit -m "feat: add Source Adapter base class, TorrentResult, and Registry"
```

---

## Task 5: Dmhy 与 Nyaa Adapter

**Files:**
- Create: `app/services/sources/dmhy.rb`
- Create: `app/services/sources/nyaa.rb`
- Create: `test/fixtures/files/dmhy_rss.xml`
- Create: `test/fixtures/files/nyaa_rss.xml`
- Test: `test/services/sources/dmhy_test.rb`
- Test: `test/services/sources/nyaa_test.rb`

- [ ] **Step 1: 创建 dmhy RSS fixture**

新建 `test/fixtures/files/dmhy_rss.xml`：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0">
  <channel>
    <title>动漫花园资源网</title>
    <item>
      <title>[ANi] 葬送的芙莉莲 - 28 [1080P][Baha][WEB-DL][AAC AVC][CHT][MP4]</title>
      <link>https://share.dmhy.org/topics/view/123456_test.html</link>
      <pubDate>Wed, 09 Apr 2026 10:00:00 +0800</pubDate>
      <enclosure url="magnet:?xt=urn:btih:AAABBBCCC111&amp;dn=test" length="734003200" type="application/x-bittorrent"/>
    </item>
    <item>
      <title>[ANi] 葬送的芙莉莲 - 27 [1080P][Baha][WEB-DL][AAC AVC][CHT][MP4]</title>
      <link>https://share.dmhy.org/topics/view/123455_test.html</link>
      <pubDate>Wed, 02 Apr 2026 10:00:00 +0800</pubDate>
      <enclosure url="magnet:?xt=urn:btih:AAABBBCCC222&amp;dn=test2" length="720000000" type="application/x-bittorrent"/>
    </item>
  </channel>
</rss>
```

- [ ] **Step 2: 创建 nyaa RSS fixture**

新建 `test/fixtures/files/nyaa_rss.xml`：

```xml
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:nyaa="https://nyaa.si/xmlns/nyaa">
  <channel>
    <title>Nyaa</title>
    <item>
      <title>[Erai-raws] Sousou no Frieren - 28 [1080p][Multiple Subtitle]</title>
      <link>magnet:?xt=urn:btih:DDDEEEFFF333&amp;dn=test3</link>
      <pubDate>Wed, 09 Apr 2026 02:00:00 +0000</pubDate>
      <nyaa:size>700.3 MiB</nyaa:size>
      <nyaa:seeders>45</nyaa:seeders>
      <nyaa:leechers>3</nyaa:leechers>
      <guid>https://nyaa.si/view/9999</guid>
    </item>
  </channel>
</rss>
```

- [ ] **Step 3: 写 Dmhy adapter 测试**

新建 `test/services/sources/dmhy_test.rb`：

```ruby
require "test_helper"

class Sources::DmhyTest < ActiveSupport::TestCase
  setup do
    @adapter = Sources::Dmhy.new
    rss_xml = file_fixture("dmhy_rss.xml").read

    stub = Faraday::Connection.new
    stub.builder.use(Faraday::Adapter::Test) do |stubs|
      stubs.get(/dmhy\.org/) { [200, {}, rss_xml] }
    end

    @adapter.instance_variable_set(:@conn, stub)
  end

  test "search returns TorrentResult array" do
    results = @adapter.search("葬送的芙莉莲")
    assert_equal 2, results.length
    assert_instance_of Sources::TorrentResult, results.first
  end

  test "result has correct magnet_uri" do
    result = @adapter.search("葬送的芙莉莲").first
    assert result.magnet_uri.start_with?("magnet:")
  end

  test "result has correct source_site" do
    result = @adapter.search("葬送的芙莉莲").first
    assert_equal "dmhy", result.source_site
  end

  test "result has size_bytes from enclosure length" do
    result = @adapter.search("葬送的芙莉莲").first
    assert_equal 734003200, result.size_bytes
  end
end
```

- [ ] **Step 4: 运行测试，确认失败**

```bash
bin/rails test test/services/sources/dmhy_test.rb
```

预期输出：`NameError: uninitialized constant Sources::Dmhy`

- [ ] **Step 5: 实现 Dmhy adapter**

新建 `app/services/sources/dmhy.rb`：

```ruby
module Sources
  class Dmhy < Base
    SEARCH_URL = "https://share.dmhy.org/topics/rss/rss.xml"

    def initialize
      @conn = Faraday.new do |f|
        f.options.timeout = 10
        f.adapter Faraday.default_adapter
      end
    end

    def search(keyword, filters = {})
      response = @conn.get(SEARCH_URL, keyword: keyword, sort_id: 2)
      parse_rss(response.body)
    rescue Faraday::Error => e
      Rails.logger.error "Dmhy search failed: #{e.message}"
      []
    end

    def fetch_latest(keyword, since:)
      search(keyword).select { |r| r.published_at > since }
    end

    private

    def parse_rss(xml)
      doc = Nokogiri::XML(xml)
      doc.css("item").map do |item|
        enclosure = item.at_css("enclosure")
        next unless enclosure && enclosure["url"]&.start_with?("magnet:")

        TorrentResult.new(
          title:        item.at_css("title")&.text.to_s.strip,
          magnet_uri:   enclosure["url"],
          size_bytes:   enclosure["length"]&.to_i,
          seeders:      nil,
          leechers:     nil,
          published_at: Time.parse(item.at_css("pubDate")&.text.to_s) rescue Time.now,
          source_site:  "dmhy",
          source_url:   item.at_css("link")&.text.to_s.strip
        )
      end.compact
    end
  end
end
```

- [ ] **Step 6: 运行 Dmhy 测试**

```bash
bin/rails test test/services/sources/dmhy_test.rb
```

预期输出：`4 runs, 4 assertions, 0 failures, 0 errors`

- [ ] **Step 7: 写 Nyaa adapter 测试**

新建 `test/services/sources/nyaa_test.rb`：

```ruby
require "test_helper"

class Sources::NyaaTest < ActiveSupport::TestCase
  setup do
    @adapter = Sources::Nyaa.new
    rss_xml = file_fixture("nyaa_rss.xml").read

    stub = Faraday::Connection.new
    stub.builder.use(Faraday::Adapter::Test) do |stubs|
      stubs.get(/nyaa\.si/) { [200, {}, rss_xml] }
    end

    @adapter.instance_variable_set(:@conn, stub)
  end

  test "search returns TorrentResult array" do
    results = @adapter.search("Frieren")
    assert_equal 1, results.length
  end

  test "result has magnet from link element" do
    result = @adapter.search("Frieren").first
    assert result.magnet_uri.start_with?("magnet:")
  end

  test "result has seeders from nyaa namespace" do
    result = @adapter.search("Frieren").first
    assert_equal 45, result.seeders
  end

  test "result has size_bytes parsed from MiB string" do
    result = @adapter.search("Frieren").first
    assert_in_delta 700.3 * 1024**2, result.size_bytes, 1024
  end
end
```

- [ ] **Step 8: 实现 Nyaa adapter**

新建 `app/services/sources/nyaa.rb`：

```ruby
module Sources
  class Nyaa < Base
    SEARCH_URL = "https://nyaa.si/"

    def initialize
      @conn = Faraday.new do |f|
        f.options.timeout = 10
        f.adapter Faraday.default_adapter
      end
    end

    def search(keyword, filters = {})
      response = @conn.get(SEARCH_URL, page: "rss", q: keyword, c: "1_0", f: "0")
      parse_rss(response.body)
    rescue Faraday::Error => e
      Rails.logger.error "Nyaa search failed: #{e.message}"
      []
    end

    def fetch_latest(keyword, since:)
      search(keyword).select { |r| r.published_at > since }
    end

    private

    def parse_rss(xml)
      doc = Nokogiri::XML(xml)
      doc.remove_namespaces!
      doc.css("item").map do |item|
        link = item.at_css("link")&.text.to_s.strip
        next unless link.start_with?("magnet:")

        TorrentResult.new(
          title:        item.at_css("title")&.text.to_s.strip,
          magnet_uri:   link,
          size_bytes:   parse_size(item.at_css("size")&.text),
          seeders:      item.at_css("seeders")&.text&.to_i,
          leechers:     item.at_css("leechers")&.text&.to_i,
          published_at: Time.parse(item.at_css("pubDate")&.text.to_s) rescue Time.now,
          source_site:  "nyaa",
          source_url:   item.at_css("guid")&.text.to_s.strip
        )
      end.compact
    end
  end
end
```

- [ ] **Step 9: 运行 Nyaa 测试**

```bash
bin/rails test test/services/sources/nyaa_test.rb
```

预期输出：`4 runs, 4 assertions, 0 failures, 0 errors`

- [ ] **Step 10: 激活 initializer**

打开 `config/initializers/sources.rb`，替换为：

```ruby
require "sources/dmhy"
require "sources/nyaa"

Sources::Registry.register(Sources::Dmhy)
Sources::Registry.register(Sources::Nyaa)
```

- [ ] **Step 11: Commit**

```bash
git add app/services/sources/ test/services/sources/ test/fixtures/files/ config/initializers/sources.rb
git commit -m "feat: add Dmhy and Nyaa source adapters with RSS parsing"
```

---

## Task 6: BangumiClient

**Files:**
- Create: `app/services/bangumi_client.rb`
- Create: `test/fixtures/files/bangumi_calendar.json`
- Test: `test/services/bangumi_client_test.rb`

- [ ] **Step 1: 创建 Bangumi API fixture**

新建 `test/fixtures/files/bangumi_calendar.json`（精简版）：

```json
[
  {
    "weekday": {"id": 1, "cn": "星期一"},
    "items": [
      {
        "id": 425998,
        "name": "葬送のフリーレン",
        "name_cn": "葬送的芙莉莲",
        "summary": "勇者一行打倒魔王后...",
        "air_date": "2023-09-29",
        "air_weekday": 5,
        "eps": 28,
        "images": {
          "large": "https://lain.bgm.tv/pic/cover/l/test.jpg"
        },
        "rating": {"score": 9.0}
      }
    ]
  }
]
```

- [ ] **Step 2: 写 BangumiClient 测试**

新建 `test/services/bangumi_client_test.rb`：

```ruby
require "test_helper"

class BangumiClientTest < ActiveSupport::TestCase
  setup do
    @client = BangumiClient.new
    json = file_fixture("bangumi_calendar.json").read

    stub = Faraday::Connection.new("https://api.bgm.tv")
    stub.builder.use(Faraday::Adapter::Test) do |stubs|
      stubs.get("/v0/calendar") { [200, { "Content-Type" => "application/json" }, json] }
    end

    @client.instance_variable_set(:@conn, stub)
  end

  test "fetch_calendar returns array of weekday groups" do
    result = @client.fetch_calendar
    assert_instance_of Array, result
    assert result.length >= 1
  end

  test "each item has required fields" do
    items = @client.fetch_calendar.flat_map { |g| g[:items] }
    item = items.first
    assert item[:bangumi_id]
    assert item[:title]
    assert item[:title_cn]
    assert item[:air_weekday]
  end
end
```

- [ ] **Step 3: 运行测试，确认失败**

```bash
bin/rails test test/services/bangumi_client_test.rb
```

预期输出：`NameError: uninitialized constant BangumiClient`

- [ ] **Step 4: 实现 BangumiClient**

新建 `app/services/bangumi_client.rb`：

```ruby
class BangumiClient
  BASE_URL = "https://api.bgm.tv"

  def initialize
    @conn = Faraday.new(BASE_URL) do |f|
      f.response :json
      f.options.timeout = 15
      f.headers["User-Agent"] = "bt-torrent-seeker/1.0"
      f.adapter Faraday.default_adapter
    end
  end

  # 返回当季放送表，格式：[{ weekday: { id:, cn: }, items: [...] }]
  # 每个 item: { bangumi_id:, title:, title_cn:, cover_url:,
  #              episode_count:, air_date:, air_weekday:, summary:, rating: }
  def fetch_calendar
    response = @conn.get("/v0/calendar")
    response.body.map { |group| parse_group(group) }
  rescue Faraday::Error => e
    Rails.logger.error "BangumiClient#fetch_calendar failed: #{e.message}"
    []
  end

  private

  def parse_group(group)
    {
      weekday: {
        id: group.dig("weekday", "id"),
        cn: group.dig("weekday", "cn")
      },
      items: Array(group["items"]).map { |item| parse_item(item) }.compact
    }
  end

  def parse_item(item)
    return nil unless item["id"] && item["name"]

    {
      bangumi_id:    item["id"],
      title:         item["name"],
      title_cn:      item["name_cn"].presence || item["name"],
      cover_url:     item.dig("images", "large"),
      episode_count: item["eps"],
      air_date:      item["air_date"],
      air_weekday:   item["air_weekday"],
      summary:       item["summary"],
      rating:        item.dig("rating", "score")
    }
  end
end
```

- [ ] **Step 5: 运行测试**

```bash
bin/rails test test/services/bangumi_client_test.rb
```

预期输出：`2 runs, 5 assertions, 0 failures, 0 errors`

- [ ] **Step 6: Commit**

```bash
git add app/services/bangumi_client.rb test/services/bangumi_client_test.rb test/fixtures/files/bangumi_calendar.json
git commit -m "feat: add BangumiClient for Bangumi.tv API v0 calendar"
```

---

## Task 7: SearchAggregator Service

**Files:**
- Create: `app/services/search_aggregator.rb`
- Test: `test/services/search_aggregator_test.rb`

- [ ] **Step 1: 写测试**

新建 `test/services/search_aggregator_test.rb`：

```ruby
require "test_helper"

class SearchAggregatorTest < ActiveSupport::TestCase
  setup do
    # 构造两个 stub adapter
    result_a = Sources::TorrentResult.new(
      title: "Test A", magnet_uri: "magnet:?aaa",
      size_bytes: 1024, seeders: 10, leechers: 2,
      published_at: 1.hour.ago, source_site: "dmhy",
      source_url: "https://dmhy.org/1"
    )
    result_b = Sources::TorrentResult.new(
      title: "Test B", magnet_uri: "magnet:?bbb",
      size_bytes: 2048, seeders: 5, leechers: 1,
      published_at: 2.hours.ago, source_site: "nyaa",
      source_url: "https://nyaa.si/2"
    )

    adapter_a = Minitest::Mock.new
    adapter_a.expect(:search, [result_a], ["keyword", {}])

    adapter_b = Minitest::Mock.new
    adapter_b.expect(:search, [result_b], ["keyword", {}])

    Sources::Registry.stub(:all, [adapter_a, adapter_b]) do
      @results = SearchAggregator.search("keyword")
    end
  end

  test "returns results from all adapters" do
    assert_equal 2, @results.length
  end

  test "results are sorted by published_at desc" do
    assert @results.first.published_at > @results.last.published_at
  end
end
```

- [ ] **Step 2: 运行测试，确认失败**

```bash
bin/rails test test/services/search_aggregator_test.rb
```

预期输出：`NameError: uninitialized constant SearchAggregator`

- [ ] **Step 3: 实现 SearchAggregator**

新建 `app/services/search_aggregator.rb`：

```ruby
class SearchAggregator
  def self.search(keyword, filters = {})
    adapters = Sources::Registry.all
    results = []
    threads = adapters.map do |adapter|
      Thread.new { adapter.search(keyword, filters) }
    end
    threads.each { |t| results.concat(t.value) }
    results.sort_by { |r| r.published_at }.reverse
  end
end
```

- [ ] **Step 4: 运行测试**

```bash
bin/rails test test/services/search_aggregator_test.rb
```

预期输出：`2 runs, 2 assertions, 0 failures, 0 errors`

- [ ] **Step 5: Commit**

```bash
git add app/services/search_aggregator.rb test/services/search_aggregator_test.rb
git commit -m "feat: add SearchAggregator for parallel multi-source search"
```

---

## Task 8: 首页与导航布局

**Files:**
- Modify: `app/controllers/animes_controller.rb`
- Modify: `config/routes.rb`
- Modify: `app/views/layouts/application.html.erb`
- Create: `app/views/animes/index.html.erb`

- [ ] **Step 1: 配置路由**

打开 `config/routes.rb`，替换为：

```ruby
Rails.application.routes.draw do
  root "animes#index"

  resources :animes, only: [:index, :show]
  get  "search", to: "search#index"
  resources :subscriptions, only: [:index, :create, :update, :destroy]
  resources :notifications, only: [:index] do
    collection do
      patch :mark_all_read
    end
    member do
      patch :mark_read
    end
  end
end
```

- [ ] **Step 2: 创建 AnimesController**

新建（或替换）`app/controllers/animes_controller.rb`：

```ruby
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
```

- [ ] **Step 3: 更新 layout（导航栏 + 通知红点）**

打开 `app/views/layouts/application.html.erb`，将 `<body>` 内的内容替换为：

```erb
<body class="bg-gray-900 text-gray-100 min-h-screen">
  <nav class="bg-gray-800 border-b border-gray-700 px-6 py-3 flex items-center gap-6">
    <%= link_to "🎌 番剧追踪", root_path, class: "text-xl font-bold text-white" %>
    <%= link_to "搜索", search_path, class: "text-gray-300 hover:text-white" %>
    <%= link_to "我的追番", subscriptions_path, class: "text-gray-300 hover:text-white" %>
    <div class="ml-auto relative" id="notification-badge">
      <%= link_to notifications_path, class: "text-gray-300 hover:text-white flex items-center gap-1" do %>
        🔔 通知
        <% unread_count = Notification.unread.count %>
        <% if unread_count > 0 %>
          <span class="bg-red-500 text-white text-xs rounded-full px-1.5 py-0.5"><%= unread_count %></span>
        <% end %>
      <% end %>
    </div>
  </nav>

  <main class="px-6 py-6">
    <%= yield %>
  </main>
</body>
```

- [ ] **Step 4: 创建首页 view**

新建 `app/views/animes/index.html.erb`：

```erb
<h1 class="text-2xl font-bold mb-6">当季新番</h1>

<% weekday_names = %w[周日 周一 周二 周三 周四 周五 周六] %>

<% if @animes_by_weekday.empty? %>
  <div class="text-gray-400 text-center py-12">
    <p>暂无番剧数据。</p>
    <p class="mt-2 text-sm">请运行 <code class="bg-gray-800 px-1 rounded">BangumiSyncJob.perform_now</code> 同步数据。</p>
  </div>
<% else %>
  <% @animes_by_weekday.each do |weekday, animes| %>
    <section class="mb-8">
      <h2 class="text-lg font-semibold text-gray-400 mb-3 border-b border-gray-700 pb-1">
        <%= weekday_names[weekday] || "未知" %>
      </h2>
      <div class="grid grid-cols-2 sm:grid-cols-4 lg:grid-cols-6 gap-4">
        <% animes.each do |anime| %>
          <%= link_to anime_path(anime), class: "group block" do %>
            <div class="bg-gray-800 rounded-lg overflow-hidden hover:ring-2 hover:ring-blue-500 transition">
              <% if anime.cover_url.present? %>
                <img src="<%= anime.cover_url %>" alt="<%= anime.title_cn %>"
                     class="w-full aspect-[3/4] object-cover">
              <% else %>
                <div class="w-full aspect-[3/4] bg-gray-700 flex items-center justify-center text-gray-500">
                  无封面
                </div>
              <% end %>
              <div class="p-2">
                <p class="text-sm font-medium truncate"><%= anime.title_cn.presence || anime.title %></p>
                <% if anime.rating.present? %>
                  <p class="text-xs text-yellow-400">★ <%= "%.1f" % anime.rating %></p>
                <% end %>
              </div>
            </div>
          <% end %>
        <% end %>
      </div>
    </section>
  <% end %>
<% end %>
```

- [ ] **Step 5: 启动服务器并手动验证**

```bash
bin/rails server
```

打开浏览器访问 `http://localhost:3000`，应看到"当季新番"页面（目前无数据，显示提示文字）。

- [ ] **Step 6: Commit**

```bash
git add config/routes.rb app/controllers/animes_controller.rb \
        app/views/layouts/application.html.erb app/views/animes/
git commit -m "feat: add homepage with anime grid and navigation bar"
```

---

## Task 9: 番剧详情页与种子列表

**Files:**
- Create: `app/views/animes/show.html.erb`

- [ ] **Step 1: 创建番剧详情 view**

新建 `app/views/animes/show.html.erb`：

```erb
<div class="flex gap-6 mb-8">
  <% if @anime.cover_url.present? %>
    <img src="<%= @anime.cover_url %>" alt="<%= @anime.title_cn %>"
         class="w-40 rounded-lg flex-shrink-0 object-cover">
  <% end %>
  <div>
    <h1 class="text-2xl font-bold"><%= @anime.title_cn.presence || @anime.title %></h1>
    <p class="text-gray-400 text-sm mt-1"><%= @anime.title %></p>
    <div class="flex gap-4 mt-2 text-sm text-gray-300">
      <span>📅 <%= @anime.air_date %></span>
      <% if @anime.rating %><span>★ <%= "%.1f" % @anime.rating %></span><% end %>
      <% if @anime.episode_count %><span>共 <%= @anime.episode_count %> 集</span><% end %>
    </div>
    <p class="mt-3 text-gray-300 text-sm line-clamp-4"><%= @anime.summary %></p>

    <div class="mt-4">
      <% if @subscription %>
        <span class="bg-green-800 text-green-200 px-3 py-1 rounded text-sm">✓ 已订阅</span>
        <%= button_to "取消订阅", subscription_path(@subscription), method: :delete,
            class: "ml-2 text-sm text-red-400 hover:text-red-300" %>
      <% else %>
        <%= button_to "+ 订阅此番", subscriptions_path,
            params: { subscription: { anime_id: @anime.id, keyword: @anime.title_cn.presence || @anime.title } },
            class: "bg-blue-600 hover:bg-blue-700 text-white px-4 py-1.5 rounded text-sm" %>
      <% end %>
    </div>
  </div>
</div>

<h2 class="text-xl font-bold mb-4">种子列表 (<%= @torrents.count %> 条)</h2>

<%# 过滤器和批量操作栏 — 由 Task 10 的 Stimulus controller 驱动 %>
<div data-controller="torrent-filter magnet-copy" class="mb-4">
  <div class="flex flex-wrap gap-3 items-center mb-3">
    <select data-torrent-filter-target="subGroupFilter"
            data-action="change->torrent-filter#filter"
            class="bg-gray-800 border border-gray-600 rounded px-2 py-1 text-sm">
      <option value="">全部字幕组</option>
      <% @sub_groups.each do |sg| %>
        <option value="<%= sg %>"><%= sg %></option>
      <% end %>
    </select>

    <select data-torrent-filter-target="resolutionFilter"
            data-action="change->torrent-filter#filter"
            class="bg-gray-800 border border-gray-600 rounded px-2 py-1 text-sm">
      <option value="">全部分辨率</option>
      <% @resolutions.each do |res| %>
        <option value="<%= res %>"><%= res %></option>
      <% end %>
    </select>

    <label class="flex items-center gap-1 text-sm text-gray-300 cursor-pointer">
      <input type="checkbox" data-magnet-copy-target="selectAll"
             data-action="change->magnet-copy#toggleAll">
      全选
    </label>

    <button data-action="click->magnet-copy#copyVisible"
            data-magnet-copy-target="copyBtn"
            class="bg-gray-700 hover:bg-gray-600 px-3 py-1 rounded text-sm">
      复制全部磁力链
    </button>

    <span data-magnet-copy-target="selectedCount" class="text-sm text-gray-400 hidden">
      已选 0 条
    </span>
  </div>

  <table class="w-full text-sm" data-torrent-filter-target="table">
    <thead class="text-gray-400 border-b border-gray-700">
      <tr>
        <th class="py-2 w-8"></th>
        <th class="py-2 text-left">标题</th>
        <th class="py-2 text-right">大小</th>
        <th class="py-2 text-right">做种</th>
        <th class="py-2 text-center">来源</th>
        <th class="py-2 text-right">发布时间</th>
        <th class="py-2"></th>
      </tr>
    </thead>
    <tbody>
      <% @torrents.each do |torrent| %>
        <tr class="border-b border-gray-800 hover:bg-gray-800/50"
            data-sub-group="<%= torrent.sub_group %>"
            data-resolution="<%= torrent.resolution %>"
            data-magnet="<%= torrent.magnet_uri %>">
          <td class="py-2">
            <input type="checkbox" data-magnet-copy-target="row"
                   data-action="change->magnet-copy#updateCount">
          </td>
          <td class="py-2 max-w-md">
            <p class="truncate"><%= torrent.title %></p>
            <span class="text-xs text-gray-500">
              <%= torrent.sub_group %> · <%= torrent.resolution %>
              <% if torrent.episode_number %> · 第<%= torrent.episode_number %>集<% end %>
            </span>
          </td>
          <td class="py-2 text-right text-gray-400">
            <%= torrent.size_bytes ? number_to_human_size(torrent.size_bytes) : "-" %>
          </td>
          <td class="py-2 text-right text-green-400"><%= torrent.seeders || "-" %></td>
          <td class="py-2 text-center">
            <span class="bg-gray-700 px-1.5 py-0.5 rounded text-xs"><%= torrent.source_site %></span>
          </td>
          <td class="py-2 text-right text-gray-400 text-xs">
            <%= torrent.published_at&.strftime("%m/%d %H:%M") %>
          </td>
          <td class="py-2 pl-2">
            <%= link_to "磁力", torrent.magnet_uri,
                class: "bg-blue-700 hover:bg-blue-600 px-2 py-1 rounded text-xs" %>
          </td>
        </tr>
      <% end %>
    </tbody>
  </table>
</div>
```

- [ ] **Step 2: Commit**

```bash
git add app/views/animes/show.html.erb
git commit -m "feat: add anime detail page with torrent list and filter UI"
```

---

## Task 10: Stimulus Controllers（过滤 + 批量复制）

**Files:**
- Create: `app/javascript/controllers/torrent_filter_controller.js`
- Create: `app/javascript/controllers/magnet_copy_controller.js`

- [ ] **Step 1: 注册 Stimulus controllers**

打开 `app/javascript/controllers/index.js`，在末尾添加：

```javascript
import { application } from "controllers/application"

import TorrentFilterController from "./torrent_filter_controller"
application.register("torrent-filter", TorrentFilterController)

import MagnetCopyController from "./magnet_copy_controller"
application.register("magnet-copy", MagnetCopyController)
```

注意：Rails 8 的 importmap 项目可能已经有自动加载。检查该文件是否已有 `eagerLoadControllersFrom`，如果有则不需要手动注册，Rails 会自动识别文件名。

- [ ] **Step 2: 实现 TorrentFilterController**

新建 `app/javascript/controllers/torrent_filter_controller.js`：

```javascript
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["table", "subGroupFilter", "resolutionFilter"]

  filter() {
    const subGroup = this.subGroupFilterTarget.value
    const resolution = this.resolutionFilterTarget.value

    this.tableTarget.querySelectorAll("tbody tr").forEach(row => {
      const matchSub = !subGroup || row.dataset.subGroup === subGroup
      const matchRes = !resolution || row.dataset.resolution === resolution
      row.style.display = (matchSub && matchRes) ? "" : "none"
    })
  }
}
```

- [ ] **Step 3: 实现 MagnetCopyController**

新建 `app/javascript/controllers/magnet_copy_controller.js`：

```javascript
import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["selectAll", "row", "copyBtn", "selectedCount"]

  toggleAll(event) {
    const checked = event.target.checked
    this.rowTargets.forEach(checkbox => { checkbox.checked = checked })
    this.updateCount()
  }

  updateCount() {
    const selected = this.rowTargets.filter(cb => cb.checked)
    if (selected.length > 0) {
      this.selectedCountTarget.textContent = `已选 ${selected.length} 条`
      this.selectedCountTarget.classList.remove("hidden")
      this.copyBtnTarget.textContent = `复制已选 (${selected.length} 条)`
    } else {
      this.selectedCountTarget.classList.add("hidden")
      this.copyBtnTarget.textContent = "复制全部磁力链"
    }
  }

  copyVisible() {
    const selectedRows = this.rowTargets.filter(cb => cb.checked)
    let magnets

    if (selectedRows.length > 0) {
      // 有勾选：只复制已选行
      magnets = selectedRows.map(cb => cb.closest("tr").dataset.magnet)
    } else {
      // 无勾选：复制所有可见行
      magnets = Array.from(
        this.element.querySelectorAll("tbody tr:not([style*='display: none'])")
      ).map(row => row.dataset.magnet)
    }

    magnets = magnets.filter(Boolean)
    if (magnets.length === 0) return

    navigator.clipboard.writeText(magnets.join("\n")).then(() => {
      const btn = this.copyBtnTarget
      const original = btn.textContent
      btn.textContent = `已复制 ✓ (${magnets.length} 条)`
      btn.disabled = true
      setTimeout(() => {
        btn.textContent = original
        btn.disabled = false
      }, 2000)
    })
  }
}
```

- [ ] **Step 4: 手动验证**

启动服务器，访问任意番剧详情页，验证：
1. 字幕组/分辨率下拉过滤种子行生效
2. 勾选复选框后按钮文字更新
3. 点击复制后出现"已复制 ✓"提示

```bash
bin/rails server
```

- [ ] **Step 5: Commit**

```bash
git add app/javascript/controllers/
git commit -m "feat: add Stimulus controllers for torrent filter and batch magnet copy"
```

---

## Task 11: 搜索页

**Files:**
- Create: `app/controllers/search_controller.rb`
- Create: `app/views/search/index.html.erb`

- [ ] **Step 1: 创建 SearchController**

新建 `app/controllers/search_controller.rb`：

```ruby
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
```

- [ ] **Step 2: 创建搜索页 view**

新建 `app/views/search/index.html.erb`：

```erb
<h1 class="text-2xl font-bold mb-6">搜索种子</h1>

<%= form_with url: search_path, method: :get, data: { turbo_frame: "search-results" }, class: "mb-6" do |f| %>
  <div class="flex gap-3 flex-wrap">
    <%= f.text_field :q, value: @query, placeholder: "输入番剧名称...",
        class: "flex-1 min-w-48 bg-gray-800 border border-gray-600 rounded px-3 py-2 text-sm focus:outline-none focus:border-blue-500",
        autofocus: true %>

    <select name="resolution" class="bg-gray-800 border border-gray-600 rounded px-2 py-2 text-sm">
      <option value="">全部分辨率</option>
      <% %w[4K 1080p 720p].each do |res| %>
        <option value="<%= res %>" <%= "selected" if params[:resolution] == res %>><%= res %></option>
      <% end %>
    </select>

    <%= f.submit "搜索", class: "bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded text-sm cursor-pointer" %>
  </div>
<% end %>

<%= turbo_frame_tag "search-results" do %>
  <% if @query.blank? %>
    <p class="text-gray-500 text-center py-12">输入关键词开始搜索</p>
  <% elsif @results.empty? %>
    <p class="text-gray-500 text-center py-12">未找到 "<%= @query %>" 的相关种子</p>
  <% else %>
    <p class="text-gray-400 text-sm mb-3">找到 <%= @results.length %> 条结果</p>
    <table class="w-full text-sm">
      <thead class="text-gray-400 border-b border-gray-700">
        <tr>
          <th class="py-2 text-left">标题</th>
          <th class="py-2 text-right">大小</th>
          <th class="py-2 text-right">做种</th>
          <th class="py-2 text-center">来源</th>
          <th class="py-2 text-right">发布时间</th>
          <th class="py-2"></th>
        </tr>
      </thead>
      <tbody>
        <% @results.each do |result| %>
          <tr class="border-b border-gray-800 hover:bg-gray-800/50">
            <td class="py-2 max-w-lg">
              <p class="truncate"><%= result.title %></p>
              <span class="text-xs text-gray-500"><%= result.source_site %></span>
            </td>
            <td class="py-2 text-right text-gray-400">
              <%= result.size_bytes ? number_to_human_size(result.size_bytes) : "-" %>
            </td>
            <td class="py-2 text-right text-green-400"><%= result.seeders || "-" %></td>
            <td class="py-2 text-center">
              <span class="bg-gray-700 px-1.5 py-0.5 rounded text-xs"><%= result.source_site %></span>
            </td>
            <td class="py-2 text-right text-gray-400 text-xs">
              <%= result.published_at&.strftime("%m/%d %H:%M") %>
            </td>
            <td class="py-2 pl-2">
              <%= link_to "磁力", result.magnet_uri,
                  class: "bg-blue-700 hover:bg-blue-600 px-2 py-1 rounded text-xs" %>
            </td>
          </tr>
        <% end %>
      </tbody>
    </table>
  <% end %>
<% end %>
```

- [ ] **Step 3: 手动验证**

访问 `http://localhost:3000/search`，输入关键词，确认出现搜索结果表格。

- [ ] **Step 4: Commit**

```bash
git add app/controllers/search_controller.rb app/views/search/
git commit -m "feat: add search page with multi-source aggregation and Turbo Frame results"
```

---

## Task 12: 追番订阅

**Files:**
- Create: `app/controllers/subscriptions_controller.rb`
- Create: `app/views/subscriptions/index.html.erb`

- [ ] **Step 1: 创建 SubscriptionsController**

新建 `app/controllers/subscriptions_controller.rb`：

```ruby
class SubscriptionsController < ApplicationController
  def index
    @subscriptions = Subscription.includes(:anime).order(created_at: :desc)
  end

  def create
    @subscription = Subscription.new(subscription_params)
    @subscription.keyword ||= @subscription.anime&.title_cn.presence || @subscription.anime&.title

    if @subscription.save
      redirect_back fallback_location: subscriptions_path,
                    notice: "已订阅 #{@subscription.anime.title_cn}"
    else
      redirect_back fallback_location: root_path,
                    alert: "订阅失败：#{@subscription.errors.full_messages.join(', ')}"
    end
  end

  def update
    @subscription = Subscription.find(params[:id])
    @subscription.update!(active: params[:subscription][:active])
    redirect_to subscriptions_path, notice: "已更新订阅状态"
  end

  def destroy
    Subscription.find(params[:id]).destroy
    redirect_to subscriptions_path, notice: "已取消订阅"
  end

  private

  def subscription_params
    params.require(:subscription).permit(:anime_id, :keyword, :sub_group, :resolution, :active)
  end
end
```

- [ ] **Step 2: 创建订阅管理 view**

新建 `app/views/subscriptions/index.html.erb`：

```erb
<h1 class="text-2xl font-bold mb-6">我的追番</h1>

<% if @subscriptions.empty? %>
  <p class="text-gray-500 text-center py-12">还没有订阅任何番剧。去首页选一部吧！</p>
<% else %>
  <div class="space-y-3">
    <% @subscriptions.each do |sub| %>
      <div class="bg-gray-800 rounded-lg p-4 flex items-center gap-4">
        <% if sub.anime.cover_url.present? %>
          <img src="<%= sub.anime.cover_url %>" class="w-12 h-16 object-cover rounded flex-shrink-0">
        <% end %>

        <div class="flex-1">
          <%= link_to sub.anime.title_cn.presence || sub.anime.title,
              anime_path(sub.anime), class: "font-medium hover:text-blue-400" %>
          <div class="text-xs text-gray-400 mt-1">
            关键词：<%= sub.keyword %>
            <% if sub.sub_group.present? %> · 字幕组：<%= sub.sub_group %><% end %>
            <% if sub.resolution.present? %> · 分辨率：<%= sub.resolution %><% end %>
          </div>
        </div>

        <div class="flex items-center gap-3">
          <% if sub.active? %>
            <%= button_to "暂停", subscription_path(sub),
                params: { subscription: { active: false } }, method: :patch,
                class: "text-xs text-yellow-400 hover:text-yellow-300 border border-yellow-700 px-2 py-1 rounded" %>
          <% else %>
            <span class="text-xs text-gray-500">已暂停</span>
            <%= button_to "恢复", subscription_path(sub),
                params: { subscription: { active: true } }, method: :patch,
                class: "text-xs text-green-400 hover:text-green-300 border border-green-700 px-2 py-1 rounded" %>
          <% end %>

          <%= button_to "删除", subscription_path(sub), method: :delete,
              data: { turbo_confirm: "确定取消订阅「#{sub.anime.title_cn}」？" },
              class: "text-xs text-red-400 hover:text-red-300" %>
        </div>
      </div>
    <% end %>
  </div>
<% end %>
```

- [ ] **Step 3: Commit**

```bash
git add app/controllers/subscriptions_controller.rb app/views/subscriptions/
git commit -m "feat: add subscription management (CRUD) for anime tracking"
```

---

## Task 13: 站内通知与 Turbo Stream 红点

**Files:**
- Create: `app/controllers/notifications_controller.rb`
- Create: `app/views/notifications/index.html.erb`
- Create: `app/views/layouts/_notification_badge.html.erb`

- [ ] **Step 1: 创建 NotificationsController**

新建 `app/controllers/notifications_controller.rb`：

```ruby
class NotificationsController < ApplicationController
  def index
    @notifications = Notification.includes(:torrent, subscription: :anime)
                                  .order(created_at: :desc)
                                  .limit(100)
  end

  def mark_read
    Notification.find(params[:id]).update!(read: true)
    render turbo_stream: turbo_stream.replace(
      "notification-badge",
      partial: "layouts/notification_badge"
    )
  end

  def mark_all_read
    Notification.unread.update_all(read: true)
    redirect_to notifications_path
  end
end
```

- [ ] **Step 2: 创建通知红点 partial**

新建 `app/views/layouts/_notification_badge.html.erb`：

```erb
<div id="notification-badge">
  <%= link_to notifications_path, class: "text-gray-300 hover:text-white flex items-center gap-1" do %>
    🔔 通知
    <% unread_count = Notification.unread.count %>
    <% if unread_count > 0 %>
      <span class="bg-red-500 text-white text-xs rounded-full px-1.5 py-0.5"><%= unread_count %></span>
    <% end %>
  <% end %>
</div>
```

- [ ] **Step 3: 更新 layout 使用 partial**

打开 `app/views/layouts/application.html.erb`，将导航栏中通知相关部分替换为：

```erb
<div class="ml-auto">
  <%= render "layouts/notification_badge" %>
</div>
```

（即将之前内联的通知红点代码替换为 render partial）

- [ ] **Step 4: 创建通知中心 view**

新建 `app/views/notifications/index.html.erb`：

```erb
<div class="flex items-center justify-between mb-6">
  <h1 class="text-2xl font-bold">通知中心</h1>
  <% if Notification.unread.any? %>
    <%= button_to "全部标记已读", mark_all_read_notifications_path, method: :patch,
        class: "text-sm text-gray-400 hover:text-white border border-gray-600 px-3 py-1 rounded" %>
  <% end %>
</div>

<% if @notifications.empty? %>
  <p class="text-gray-500 text-center py-12">暂无通知</p>
<% else %>
  <div class="space-y-2">
    <% @notifications.each do |notification| %>
      <div class="bg-gray-800 rounded-lg p-4 flex items-center gap-4
                  <%= 'opacity-50' unless !notification.read %>">
        <div class="flex-1">
          <p class="<%= notification.read ? 'text-gray-400' : 'text-white font-medium' %>">
            <%= notification.message %>
          </p>
          <p class="text-xs text-gray-500 mt-1">
            <%= notification.created_at.strftime("%Y-%m-%d %H:%M") %>
          </p>
        </div>

        <% if notification.torrent %>
          <%= link_to "磁力", notification.torrent.magnet_uri,
              class: "bg-blue-700 hover:bg-blue-600 px-3 py-1 rounded text-sm flex-shrink-0" %>
        <% end %>

        <% unless notification.read %>
          <%= button_to "✓", mark_read_notification_path(notification), method: :patch,
              class: "text-gray-500 hover:text-white flex-shrink-0" %>
        <% end %>
      </div>
    <% end %>
  </div>
<% end %>
```

- [ ] **Step 5: Commit**

```bash
git add app/controllers/notifications_controller.rb app/views/notifications/ app/views/layouts/
git commit -m "feat: add notifications center with Turbo Stream badge update on mark-read"
```

---

## Task 14: 后台任务（BangumiSyncJob + SubscriptionCheckJob）

**Files:**
- Create: `app/jobs/bangumi_sync_job.rb`
- Create: `app/jobs/subscription_check_job.rb`
- Create: `config/recurring.yml`
- Test: `test/jobs/bangumi_sync_job_test.rb`
- Test: `test/jobs/subscription_check_job_test.rb`

- [ ] **Step 1: 写 BangumiSyncJob 测试**

新建 `test/jobs/bangumi_sync_job_test.rb`：

```ruby
require "test_helper"

class BangumiSyncJobTest < ActiveJob::TestCase
  test "creates anime from bangumi calendar data" do
    fake_data = [{
      weekday: { id: 1, cn: "星期一" },
      items: [{
        bangumi_id: 99999,
        title: "Test Anime",
        title_cn: "测试番剧",
        cover_url: "https://example.com/cover.jpg",
        episode_count: 12,
        air_date: "2026-04-01",
        air_weekday: 1,
        summary: "Test summary",
        rating: 8.5
      }]
    }]

    BangumiClient.any_instance.stub(:fetch_calendar, fake_data) do
      assert_difference "Anime.count", 1 do
        BangumiSyncJob.perform_now
      end
    end

    anime = Anime.find_by(bangumi_id: 99999)
    assert_equal "Test Anime", anime.title
    assert_equal "测试番剧", anime.title_cn
  end

  test "updates existing anime without creating duplicate" do
    Anime.create!(bangumi_id: 99998, title: "Old Title",
                  season_year: 2026, season_quarter: 2)

    fake_data = [{
      weekday: { id: 1, cn: "星期一" },
      items: [{
        bangumi_id: 99998,
        title: "New Title",
        title_cn: "新标题",
        cover_url: nil, episode_count: 12,
        air_date: "2026-04-01", air_weekday: 1,
        summary: "", rating: nil
      }]
    }]

    BangumiClient.any_instance.stub(:fetch_calendar, fake_data) do
      assert_no_difference "Anime.count" do
        BangumiSyncJob.perform_now
      end
    end

    assert_equal "New Title", Anime.find_by(bangumi_id: 99998).title
  end
end
```

- [ ] **Step 2: 运行测试，确认失败**

```bash
bin/rails test test/jobs/bangumi_sync_job_test.rb
```

预期输出：`NameError: uninitialized constant BangumiSyncJob`

- [ ] **Step 3: 实现 BangumiSyncJob**

新建 `app/jobs/bangumi_sync_job.rb`：

```ruby
class BangumiSyncJob < ApplicationJob
  queue_as :default

  def perform
    client = BangumiClient.new
    groups = client.fetch_calendar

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
end
```

- [ ] **Step 4: 运行 BangumiSyncJob 测试**

```bash
bin/rails test test/jobs/bangumi_sync_job_test.rb
```

预期输出：`2 runs, 3 assertions, 0 failures, 0 errors`

- [ ] **Step 5: 写 SubscriptionCheckJob 测试**

新建 `test/jobs/subscription_check_job_test.rb`：

```ruby
require "test_helper"

class SubscriptionCheckJobTest < ActiveJob::TestCase
  setup do
    @anime = Anime.create!(
      bangumi_id: 77777, title: "Check Test Anime",
      title_cn: "检测测试番", season_year: 2026, season_quarter: 2
    )
    @subscription = Subscription.create!(
      anime: @anime,
      keyword: "检测测试番",
      last_checked_at: 1.hour.ago
    )
  end

  test "creates notification when new torrent found" do
    new_torrent_result = Sources::TorrentResult.new(
      title: "[ANi] 检测测试番 - 01 [1080P].mp4",
      magnet_uri: "magnet:?xt=urn:btih:TESTTESTTEST",
      size_bytes: 700_000_000,
      seeders: 10, leechers: 2,
      published_at: 30.minutes.ago,
      source_site: "dmhy",
      source_url: "https://dmhy.org/test"
    )

    SearchAggregator.stub(:search, [new_torrent_result]) do
      assert_difference "Notification.count", 1 do
        SubscriptionCheckJob.perform_now
      end
    end

    notification = Notification.last
    assert_includes notification.message, "检测测试番"
    assert_equal false, notification.read
  end

  test "does not create duplicate notification for same torrent" do
    existing_torrent = Torrent.create!(
      anime: @anime,
      title: "[ANi] 检测测试番 - 01 [1080P].mp4",
      magnet_uri: "magnet:?xt=urn:btih:AAAA",
      published_at: 2.hours.ago,
      source_site: "dmhy"
    )
    Notification.create!(
      subscription: @subscription,
      torrent: existing_torrent,
      message: "test"
    )

    result = Sources::TorrentResult.new(
      title: existing_torrent.title,
      magnet_uri: existing_torrent.magnet_uri,
      size_bytes: nil, seeders: nil, leechers: nil,
      published_at: 2.hours.ago,
      source_site: "dmhy", source_url: "https://dmhy.org/1"
    )

    SearchAggregator.stub(:search, [result]) do
      assert_no_difference "Notification.count" do
        SubscriptionCheckJob.perform_now
      end
    end
  end
end
```

- [ ] **Step 6: 实现 SubscriptionCheckJob**

新建 `app/jobs/subscription_check_job.rb`：

```ruby
class SubscriptionCheckJob < ApplicationJob
  queue_as :default

  def perform
    Subscription.active.includes(:anime).each do |subscription|
      check_subscription(subscription)
      subscription.update_column(:last_checked_at, Time.current)
    end
  end

  private

  def check_subscription(subscription)
    since = subscription.last_checked_at || 7.days.ago
    filters = {
      sub_group:  subscription.sub_group.presence,
      resolution: subscription.resolution.presence
    }.compact

    results = SearchAggregator.search(subscription.keyword, filters)
    new_results = results.select { |r| r.published_at > since }

    new_results.each do |result|
      next if Torrent.exists?(magnet_uri: result.magnet_uri)

      torrent = Torrent.create!(
        anime:          subscription.anime,
        title:          result.title,
        magnet_uri:     result.magnet_uri,
        size_bytes:     result.size_bytes,
        seeders:        result.seeders,
        leechers:       result.leechers,
        published_at:   result.published_at,
        source_site:    result.source_site,
        source_url:     result.source_url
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
```

- [ ] **Step 7: 运行 SubscriptionCheckJob 测试**

```bash
bin/rails test test/jobs/subscription_check_job_test.rb
```

预期输出：`2 runs, 3 assertions, 0 failures, 0 errors`

- [ ] **Step 8: 配置 Solid Queue 定时任务**

新建 `config/recurring.yml`：

```yaml
production: &production
  bangumi_sync:
    class: BangumiSyncJob
    schedule: "0 2 * * *"
    description: "每天凌晨2点同步Bangumi当季新番"

  subscription_check:
    class: SubscriptionCheckJob
    schedule: "*/30 * * * *"
    description: "每30分钟检查追番订阅新集"

development:
  <<: *production
```

- [ ] **Step 9: 运行全部测试**

```bash
bin/rails test
```

预期输出：所有测试通过，0 failures, 0 errors

- [ ] **Step 10: 手动触发 Job 验证**

在 Rails console 中手动执行：

```bash
bin/rails console
```

```ruby
BangumiSyncJob.perform_now
# 预期：日志显示 "BangumiSyncJob: synced X animes"
Anime.count
# 预期：大于 0
```

- [ ] **Step 11: 最终 Commit**

```bash
git add app/jobs/ config/recurring.yml test/jobs/
git commit -m "feat: add BangumiSyncJob and SubscriptionCheckJob with Solid Queue recurring config"
```

---

## 验证清单

按顺序执行以下验证：

- [ ] `bin/rails test` — 全部通过
- [ ] `bin/rails server` + 访问 `http://localhost:3000` — 显示"当季新番"页面
- [ ] Rails console 执行 `BangumiSyncJob.perform_now` — 番剧卡片出现在首页
- [ ] 访问任意番剧详情页 — 种子列表、过滤器、复制按钮正常
- [ ] 搜索页输入关键词 — 返回聚合结果
- [ ] 从详情页订阅一部番剧 — 在"我的追番"页看到它
- [ ] Rails console 执行 `SubscriptionCheckJob.perform_now` — 通知中心出现通知
- [ ] 点击通知的 ✓ 按钮 — 导航栏红点数量实时减少
- [ ] 在详情页过滤字幕组后点"复制全部磁力链" — 剪贴板内容为换行分隔的 magnet: 链接
