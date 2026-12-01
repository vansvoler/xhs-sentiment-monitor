# 数据模型、相关性过滤与清理

## 字段口径

- 笔记 `category` 只存桶值（`brand` / `competitor` / `industry`），真正的关键词在 `search_keyword`。
- 竞品 / 趋势 / 告警一律按 `search_keyword` 聚合，用 `published_at`（发布时间）做时间轴，不用 `collected_at`（抓取时间）。
- 上游会给同一篇笔记返回不同的 `note_id`，故按 `dedup_key`（`user_id|published_at`）去重入库。
- `init_mongodb()` 启动时为 `notes`、`comments`、`alerts`、`kol_profiles`、`monitor_keywords` 建索引。

## 监控词表

- 运行时词表存 `monitor_keywords`，`/api/config/keywords` GET/POST/DELETE 增删，前端按品牌 / 竞品 / 行业 tab 就地管理。
- `.env` 的三组词只在 `monitor_keywords` 为空时播种一次。**改运行时词表后同步改 `.env`**，否则清库重启会让废词复活。
- 竞品对比（`/competitors/compare`）的词组也来自 `monitor_keywords`：全部品牌词聚合成一根柱置首，各竞品同场比，统计全部相关笔记。曾试过按作者昵称剔除"自家号"，但素人 KOC 号昵称无品牌名，挡不住还给假准确感，已回退，别再加。

## 相关性双重过滤

1. **入库前字面过滤**：标题 / 正文 / 标签须含关键词（`SEARCH_REQUIRE_KEYWORD_MATCH`）。
2. **入库后语义判定**：情感分析的同一次 LLM 调用顺带判 `relevance`（`on_topic` / `off_topic`，同名异物如"犀牛"指动物即 off_topic）。所有读侧统一用 `src/db/filters.py::ON_TOPIC` 排除噪声，新接口也必须用它。

- **裸监控词有歧义**（简称 / 缩写，如"学通"会误收"师学通"）：在 `SENTIMENT_KEYWORD_HINTS` 补该词真实指代，LLM 判相关性时带上。
- **过短的缩写救不回来**：`yxt` 同时是歌手粉丝缩写、游戏黑话、骑行俱乐部、墨水屏品牌，121 篇几乎无一相关；否定式 hint（"非其他 yxt"）对 LLM 无效。这类词直接删词清数据。
- 改词表 / hints 后重判存量：用 `mongosh` 清掉相关笔记的 `relevance` 字段，下轮 `analyze_sentiment` 自动补判。

## 清理脚本（`backend/scripts/`，默认只预览，加 `--apply` 才执行）

| 脚本 | 用途 |
|------|------|
| `dedup_notes.sh` | 按 `dedup_key` 清历史重复笔记 |
| `purge_offtopic.sh` | 清字面噪声 |
| `purge_orphan_keywords.sh` | 清 `search_keyword` 已不在监控词里的孤儿数据；`--keyword` 定向清某词，拒绝清仍在监控的词 |

## 告警与负面工作台

- `/alerts` 三类：负面单条 / 关键词负面率 / 声量突增，按 `alert_id` 去重，命中即 WebSocket 推送 `alert`。
- `/sentiment/negative`：后端支持笔记 + 评论统一条目（评论 `$lookup` 父笔记取监控词），按影响力（笔记=粉丝数、评论=点赞）或时间排序，处置状态写原文档 `handle_status`（open / handled）。
- **评论采集关停后前端只展示笔记**（`/dashboard/negative` 写死 `kind=note`）；评论接口保留但前端不调，情感分布图和笔记列表的评论展开也已移除，保持"纯笔记级舆情"口径。
