# 采集链路与 TikHub 约束

## 链路

```
APScheduler (collectors/scheduler.py)
  daily_collect  每天北京时间 DAILY_COLLECT_HOUR(=8) 点一次，串行跑：
    ├─ 关键词采集 → 入库新笔记 → 广播 new_note
    ├─ analyze_sentiment  LLM 情感 + relevance；判负即触发告警
    └─ scan_alerts        按关键词扫负面率 / 声量突增 → alerts
  启动补采：错过当天采集点且今天没采过才补一次（读 job_state.last_run_at）
  collect_comments  已关停（ENABLE_COMMENT_COLLECTION=False，评论接口 $0.01/次太贵）
         │
         ▼
  DataCollector (collectors/xhs_api.py)  采集 + 字面过滤 + 超龄过滤 + upsert
         │
         ▼
  TikHubClient (collectors/tikhub.py)   search_notes 400 时重试 3 次（2s/4s 递增）
         │
         ▼
  XHSAdapter → _Http：主域名 api.tikhub.dev 失败切 api.tikhub.io
```

采集器读运行时词表 `monitor_keywords`（不读 `.env`），见 [data-model.md](data-model.md)。

## TikHub 约束

- **每次成功调用都扣费**。采集每天只跑一次；`daily_collect` 结束写 `job_state.last_run_at`，重启 / reload 当天不重复采集。开发时别无谓重启、别手动多跑。
- **一页固定 20 条**，`MAX_NOTES_PER_PAGE` 别调超过 20。
- **只剩 `app_v2` / `pgy` / `web_v3`**：`app` / `web` / `web_v2` 全系 2026-07 实测 404。本项目三个端点全走 `app_v2`，路径写死在 `collectors/tikhub.py` 的 `_SEARCH_PATH` / `_USER_INFO_PATH` / `_COMMENTS_PATH`，没有服务商优先级配置。上游再改接口时，`curl https://api.tikhub.dev/openapi.json` 免费拉全量路径核对。
- **搜索偶发 400**：重试 3 次仍失败，当作"笔记被删 / 受限"处理。
- **`sort_type=time_descending` 只是软提示**：会混排老的高互动帖，同一词两次结果可能不同。入库用 `SEARCH_MAX_AGE_DAYS`（默认 180）丢弃超龄帖；抓更早历史需下调或临时置 0。
- **双排序互补采样**：时间流会漏排序靠后的真实用户帖（求避雷 / 比价帖），故品牌词每天额外补 1 页 `general` 排序（`SEARCH_GENERAL_PAGES_BY_CATEGORY`，竞品 / 行业词不补）。被平台搜索端压制的避雷帖两种排序都捞不到（已实测），只能人工发现后补录。
- 历史回填：`backend/temp/backfill_brand.py [关键词] [页数] [排序]`（会扣费）。
