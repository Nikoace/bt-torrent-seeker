# bt-torrent-seeker

A personal anime BitTorrent download aggregator built with Rails 8. Aggregates torrent search results from DMHY and Nyaa, syncs current-season anime metadata from Bangumi.tv, and provides a subscription system with in-app notifications when new episodes are found.

## Tech Stack

- **Framework**: Ruby on Rails 8.1.3 (monolithic)
- **Database**: SQLite3
- **Background Jobs**: Solid Queue (Rails 8 built-in)
- **Frontend**: Hotwire (Turbo + Stimulus), Tailwind CSS, Propshaft + ImportMap
- **HTTP**: Faraday 2.0, Nokogiri (RSS parsing)
- **Testing**: MiniTest
- **Security**: Brakeman, Bundler Audit, RuboCop (Omakase)

## Project Structure

```
app/
  controllers/          # Thin controllers; business logic lives in services
  models/               # Anime, Torrent, Subscription, Notification
  services/
    bangumi_client.rb          # Bangumi.tv API v0 client
    search_aggregator.rb       # Parallel multi-source search
    torrent_filename_parser.rb # Regex metadata extraction from torrent titles
    sources/
      base.rb           # Abstract adapter interface
      registry.rb       # Adapter registration (singleton)
      dmhy.rb           # 動漫花園 RSS adapter
      nyaa.rb           # Nyaa.si RSS adapter
  jobs/
    bangumi_sync_job.rb        # Daily (2 AM) — sync current-season anime from Bangumi
    subscription_check_job.rb  # Every 30 min — check subscriptions for new episodes
  javascript/controllers/
    magnet_copy_controller.js   # Clipboard copy of magnet URIs with filtering
    torrent_filter_controller.js # Client-side sub-group/resolution filtering
config/
  initializers/sources.rb      # Register enabled BT site adapters
  recurring.yml                # Solid Queue cron configuration
db/schema.rb                   # Current database schema
docs/superpowers/
  plans/                       # Implementation plan (checkbox task list)
  specs/                       # Original design specification
```

## Data Models

### Anime
Synced from Bangumi.tv. Scope `current_season` returns this year/quarter's anime.
- Key: `bangumi_id` (unique index)
- Fields: `title`, `title_cn`, `cover_url`, `episode_count`, `air_date`, `air_weekday`, `summary`, `rating`, `season_year`, `season_quarter`

### Torrent
Scraped from BT sources. `before_create` runs `TorrentFilenameParser` to auto-fill metadata.
- Fields: `anime_id` (optional FK), `title`, `magnet_uri` (required, must start with `magnet:`), `size_bytes`, `seeders`, `leechers`, `published_at`, `source_site`, `source_url`, `episode_number`, `sub_group`, `resolution`

### Subscription
User follow on a specific anime with optional keyword/filter overrides.
- Fields: `anime_id`, `keyword` (defaults to `title_cn`), `sub_group`, `resolution`, `active` (default true), `last_checked_at`
- Scope: `active`

### Notification
Created by `SubscriptionCheckJob` when a new matching torrent is found.
- Fields: `subscription_id`, `torrent_id`, `message`, `read` (default false)
- Message format: `"<title_cn> 第<NN>集 [<sub_group>] [<resolution>] 已更新"`
- Scope: `unread`
- Badge updates via Turbo Stream (no page reload)

## Common Development Tasks

```bash
# Setup
bundle install
bin/rails db:create db:migrate

# Run
bin/rails server              # Web server at http://localhost:3000
bin/rails solid_queue:start   # Solid Queue worker (needed for background jobs in dev)

# Test
bin/rails test                # All MiniTest tests
bin/rails test test/models/
bin/rails test test/services/
bin/rails test test/jobs/

# Code quality
bin/brakeman                  # Security scan
bundler-audit                 # Gem vulnerability audit
bin/rubocop                   # Style check (Rails Omakase)

# Database
bin/rails db:seed             # Load sample data
bin/rails db:reset            # Drop + create + migrate + seed
```

## Key Patterns & Conventions

### Adding a New BT Source Adapter
1. Create `app/services/sources/<name>.rb` subclassing `Sources::Base`
2. Implement `search(keyword, filters = {})` returning `Array<TorrentResult>`
3. Implement `fetch_latest(keyword, since:)` returning results newer than `since`
4. Register in `config/initializers/sources.rb`:
   ```ruby
   Sources::Registry.register(Sources::YourAdapter)
   ```

### Torrent Metadata
Always use `TorrentFilenameParser.parse(title)` — do not duplicate regex logic. Returns `{ sub_group:, episode:, resolution: }`. Resolution is normalized to: `"4K"`, `"1080p"`, `"720p"`, `"480p"`.

### Season Calculation
- Quarter 1: Jan–Mar, Quarter 2: Apr–Jun, Quarter 3: Jul–Sep, Quarter 4: Oct–Dec
- `Anime.current_season` uses `Date.today` to derive year + quarter

### Frontend Updates
- Use **Turbo Streams** for partial DOM updates (notification badge, mark-read)
- Use **Turbo Frames** for section reloads (search results)
- No Node.js build step — add packages with `bin/importmap pin <package>`

### Search Aggregation
`SearchAggregator.search` spawns one thread per registered adapter with a `Mutex` for result collection. Individual adapter failures are rescued and logged — they do not cascade.

## Routes Overview

```
GET  /                              → animes#index (current season grid)
GET  /animes/:id                    → animes#show
GET  /animes/:id/torrents           → animes#torrents
GET  /search?q=...                  → search#index
GET  /subscriptions                 → subscriptions#index
POST /subscriptions                 → subscriptions#create
PATCH /subscriptions/:id            → subscriptions#update
DELETE /subscriptions/:id           → subscriptions#destroy
GET  /notifications                 → notifications#index
PATCH /notifications/:id/mark_read  → notifications#mark_read
PATCH /notifications/mark_all_read  → notifications#mark_all_read
```
