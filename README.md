# bt-torrent-seeker

个人动画 BT 下载聚合站。跨站搜索（动漫花园 + Nyaa）、Bangumi.tv 番剧元数据同步、追番订阅与新集通知。

## 功能特性

- **跨站聚合搜索** — 同时搜索 DMHY 和 Nyaa，返回合并结果并附带磁力链接
- **当季新番浏览** — 从 Bangumi.tv 每日同步当季番剧，按放送星期分组展示
- **追番订阅** — 订阅指定番剧，支持按字幕组、分辨率过滤
- **站内通知** — 发现新集时自动推送应用内通知，Turbo Stream 实时更新
- **批量复制磁力链** — 前端复选框 + 批量复制，支持按字幕组/分辨率过滤

## 技术栈

| 组件 | 技术 |
|------|------|
| 框架 | Ruby on Rails 8.1.3 |
| 数据库 | SQLite3 |
| 后台任务 | Solid Queue |
| 前端 | Hotwire (Turbo + Stimulus)、Tailwind CSS |
| 资源管道 | Propshaft + ImportMap（无 Node.js 构建步骤） |
| HTTP 客户端 | Faraday 2.0 + Nokogiri (RSS 解析) |

## 快速开始

**依赖要求：** Ruby 3.x

```bash
bundle install
bin/rails db:create db:migrate
bin/rails db:seed              # 可选：加载示例数据
bin/rails server               # 访问 http://localhost:3000
bin/rails solid_queue:start    # 另开终端，启动 Solid Queue worker
```

## 后台任务

| 任务 | 计划 | 说明 |
|------|------|------|
| `BangumiSyncJob` | 每日凌晨 2 点 | 从 Bangumi.tv 同步当季番剧 |
| `SubscriptionCheckJob` | 每 30 分钟 | 检查订阅，发现新集创建通知 |

计划配置见 `config/recurring.yml`。

## 数据源扩展

如需添加新 BT 站点：

1. 在 `app/services/sources/` 中新建适配器，继承 `Sources::Base`
2. 实现 `search(keyword, filters = {})` 和 `fetch_latest(keyword, since:)`
3. 在 `config/initializers/sources.rb` 中注册：
   ```ruby
   Sources::Registry.register(Sources::YourAdapter)
   ```

## 测试

```bash
bin/rails test                  # 全部测试
bin/rails test test/models/
bin/rails test test/services/
bin/rails test test/jobs/
```

## 代码质量

```bash
bin/brakeman        # 安全扫描
bundler-audit       # Gem 漏洞检查
bin/rubocop         # 代码风格（Rails Omakase）
```

## 部署

项目已配置 Kamal + Docker，部署配置见 `config/deploy.yml`。

```bash
kamal deploy
```
