# 动画BT下载聚合站 MVP — 设计文档

**日期：** 2026-04-09  
**技术栈：** Ruby on Rails 8 + SQLite + Solid Queue + Hotwire + Tailwind CSS

---

## 背景与目标

构建一个个人使用的动画BT下载聚合站，核心需求：

- 跨多个BT站点聚合搜索，直接获取磁力链接
- 从 Bangumi.tv 获取当季新番信息和番剧元数据
- 支持追番订阅，新集更新时站内通知提醒
- 插件化数据源架构，方便后续扩展新站点
- 本地运行，后续可小范围分享给朋友

---

## 技术选型

| 组件 | 选择 | 理由 |
|------|------|------|
| Web 框架 | Rails 8 | 约定式开发，新手友好，生态成熟 |
| 数据库 | SQLite | 本地运行零配置 |
| 后台任务 | Solid Queue | Rails 8 内置，无需额外依赖 |
| 前端 | Hotwire (Turbo + Stimulus) | 无需写大量 JS，现代化交互 |
| CSS | Tailwind CSS | 快速构建 UI |
| HTTP 客户端 | Faraday | BT 站点抓取 + Bangumi API |
| HTML 解析 | Nokogiri | 解析 BT 站 HTML |

---

## 系统架构

```
┌──────────────────────────────────────────────┐
│                Rails 8 App                   │
│                                              │
│  ┌───────────────────────────────────────┐   │
│  │        Bangumi.tv API 集成             │   │
│  │  (当季新番列表 / 番剧详情 / 封面图)    │   │
│  └───────────────┬───────────────────────┘   │
│                  │                            │
│  ┌───────────────┴───────────────────────┐   │
│  │           番剧数据库 (Anime)           │   │
│  │  名称/简介/封面/集数/放送时间/评分      │   │
│  └───────────────┬───────────────────────┘   │
│                  │                            │
│  ┌──────────┐    │    ┌──────────┐ ┌────────┐│
│  │  Web UI   │   │    │  搜索引擎 │ │ 通知   ││
│  │ (Hotwire) │   │    │          │ │ 系统   ││
│  └────┬─────┘   │    └────┬─────┘ └───┬────┘│
│       │          │         │           │     │
│  ┌────┴──────────┴─────────┴───────────┴──┐  │
│  │         数据层 (ActiveRecord)            │  │
│  └────────────────┬───────────────────────┘  │
│                   │                          │
│  ┌────────────────┴───────────────────────┐  │
│  │     Source Adapters (BT站点, 插件化)     │  │
│  │  [ dmhy ]  [ nyaa ]  [ ... ]           │  │
│  └────────────────────────────────────────┘  │
│                                              │
│  ┌────────────────────────────────────────┐  │
│  │  Solid Queue (定时同步Bangumi/抓取/通知) │  │
│  └────────────────────────────────────────┘  │
│                                              │
│  ┌────────────────────────────────────────┐  │
│  │            SQLite Database              │  │
│  └────────────────────────────────────────┘  │
└──────────────────────────────────────────────┘
```

---

## 数据模型

### Anime（番剧）
从 Bangumi.tv 同步的番剧元数据。

| 字段 | 类型 | 说明 |
|------|------|------|
| bangumi_id | integer | Bangumi.tv 的番剧ID（唯一键） |
| title | string | 日文原名 |
| title_cn | string | 中文名 |
| cover_url | string | 封面图URL |
| episode_count | integer | 总集数 |
| air_date | date | 首播日期 |
| air_weekday | integer | 放送星期（0=周日, 1=周一, ...） |
| summary | text | 简介 |
| rating | decimal | Bangumi 评分 |
| season_year | integer | 所属年份 |
| season_quarter | integer | 所属季度（1/2/3/4） |

### Torrent（种子）
从 BT 站抓取的种子条目。

| 字段 | 类型 | 说明 |
|------|------|------|
| anime_id | integer | 关联番剧（可为空，未匹配时） |
| title | string | 种子标题 |
| magnet_uri | text | 磁力链接 |
| size_bytes | bigint | 文件大小 |
| seeders | integer | 做种数 |
| leechers | integer | 下载数 |
| published_at | datetime | 发布时间 |
| source_site | string | 来源站点标识（如 dmhy/nyaa） |
| source_url | string | 种子原始页面URL |
| episode_number | integer | 集数（解析自标题） |
| sub_group | string | 字幕组 |
| resolution | string | 分辨率（720p/1080p/4K） |

### Subscription（订阅）
追番订阅，记录用户对某番剧的偏好过滤条件。

| 字段 | 类型 | 说明 |
|------|------|------|
| anime_id | integer | 订阅的番剧 |
| keyword | string | 搜索关键词（默认用番剧名） |
| sub_group | string | 偏好字幕组（可为空=不限） |
| resolution | string | 偏好分辨率（可为空=不限） |
| active | boolean | 是否激活 |
| last_checked_at | datetime | 上次检查时间 |

### Notification（通知）
追番有新集时生成的站内通知。

| 字段 | 类型 | 说明 |
|------|------|------|
| subscription_id | integer | 关联订阅 |
| torrent_id | integer | 匹配到的种子 |
| message | string | 通知文本 |
| read | boolean | 是否已读（默认 false） |

---

## 核心功能

### 1. 搜索功能
- 输入关键词 → 并行查询所有已注册 Source Adapters → 合并去重 → 按发布时间排序
- 过滤器：字幕组、分辨率（720p/1080p/4K）、数据源站点
- 结果展示：标题、大小、做种数、磁力链接按钮、来源站点标签
- 点击磁力链接触发 `magnet:` 协议，调起本地 BT 客户端

### 2. 当季新番浏览
- 每日定时同步 Bangumi.tv API，获取当季新番列表
- 首页展示番剧卡片网格（封面+名称+放送星期+评分），按放送星期分组
- 点击番剧进入详情页（简介、关联种子列表、一键订阅按钮）

### 3. 追番订阅
- 在番剧详情页点击"订阅"，可选设置偏好字幕组和分辨率
- 后台定时任务每 30 分钟运行：遍历活跃订阅 → 用关键词搜索各 BT 站 → 发现 `published_at > last_checked_at` 的新种子则创建 Notification
- 订阅管理页：查看所有订阅、暂停/恢复、修改过滤条件

### 4. 站内通知
- 导航栏显示未读通知数量红点（Turbo Stream 实时更新，无需刷新页面）
- 通知列表：「[番剧名] 第X集 [字幕组] [分辨率] 已更新」+ 磁力链接
- 支持标记单条已读、一键全部已读

### 5. 批量复制磁力链接
在番剧详情页的种子列表上方提供过滤+批量操作栏：

- **过滤器**：按字幕组、分辨率筛选种子列表（前端过滤，无需请求后端）
- **全选复选框**：勾选/取消所有可见行
- **复制全部磁力链**：将当前过滤条件下所有可见种子的 `magnet_uri` 以换行拼接后写入剪贴板
- **复制已选（N条）**：仅复制打勾行的磁力链接，N 实时更新

实现方式：纯前端 Stimulus controller，所有 `magnet_uri` 在页面渲染时写入行元素的 `data-magnet` 属性，无需额外后端接口。按钮点击后文字临时变为"已复制 ✓"给予视觉反馈。

### 6. Source Adapter 插件化

```ruby
# app/services/sources/base.rb
module Sources
  class Base
    # 搜索关键词，返回 TorrentResult 数组
    def search(keyword, filters = {})
      raise NotImplementedError
    end

    # 获取番剧最新种子（since 为时间戳）
    def fetch_latest(anime, since:)
      raise NotImplementedError
    end
  end
end

# app/services/sources/dmhy.rb
module Sources
  class Dmhy < Base
    # 解析动漫花园 RSS/搜索页
  end
end

# app/services/sources/nyaa.rb
module Sources
  class Nyaa < Base
    # 解析 nyaa.si RSS/搜索页
  end
end
```

注册方式：在 `config/initializers/sources.rb` 中配置启用的适配器列表。新增数据源只需实现一个适配器类并注册。

---

## 页面结构

| 页面 | 路由 | 说明 |
|------|------|------|
| 首页/当季新番 | `GET /` | 番剧卡片网格，按放送星期分组 |
| 搜索页 | `GET /search?q=` | 搜索框+过滤器+Turbo Frame结果列表 |
| 番剧详情 | `GET /anime/:id` | 封面、简介、评分、种子列表、订阅按钮 |
| 订阅管理 | `GET /subscriptions` | 已订阅番剧列表，管理过滤条件 |
| 通知中心 | `GET /notifications` | 通知列表，标记已读操作 |

**前端交互要点：**
- Turbo Frame：搜索结果局部刷新、通知分页加载
- Turbo Stream：实时更新通知红点数量
- Stimulus：磁力链接复制、过滤器切换等轻量 JS 交互
- UI 风格：暗色主题，番剧卡片突出封面图，搜索结果高密度表格

---

## 定时任务（Solid Queue）

| 任务 | 频率 | 说明 |
|------|------|------|
| `BangumiSyncJob` | 每天凌晨2点 | 同步 Bangumi.tv 当季新番列表和元数据 |
| `SubscriptionCheckJob` | 每30分钟 | 检查所有活跃订阅，匹配新种子，生成通知 |

---

## MVP 范围（不包含）

- 用户注册/登录系统（后续加 user_id 扩展）
- 番剧评论或社区功能
- 种子文件（.torrent）下载，仅提供磁力链接
- 视频播放集成

---

## 验证方案

1. `rails server` 启动后访问 `http://localhost:3000`，应显示当季新番卡片网格
2. 搜索页输入关键词，应返回来自多个 BT 站的聚合结果
3. 点击磁力链接按钮，浏览器应触发 `magnet:` 协议
4. 订阅一部番剧后，手动触发 `SubscriptionCheckJob`，应在通知中心看到新通知
5. `BangumiSyncJob` 运行后，数据库 `animes` 表应有当季新番数据
6. 在通知中心标记已读后，导航栏红点数量应实时减少（Turbo Stream）
7. 在番剧详情页按字幕组过滤后，点击"复制全部磁力链"，剪贴板内容应为换行分隔的多条 magnet: 链接
