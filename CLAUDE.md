# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

小红书舆情监控：TikHub 搜索 → MongoDB → LLM 情感 + 相关性判定 → 告警 / 竞品 / KOL 挖掘 → WebSocket 推到 Next.js 看板。官方情报（UCAS / 大学官网 / 考试局 / 签证）已拆到独立项目 `study-abroad-intel`，本仓库不再做。

## 常用命令（一律走脚本）

```bash
bash scripts/dev-all.sh              # 根目录：同时起前后端，日志写 logs/，Ctrl-C 一起关
bash scripts/smoke.sh                # 根目录：检查看板与后端接口连通

cd backend
uv venv --python 3.11 && uv pip install -e ".[dev]"   # 首次初始化
bash scripts/dev.sh                  # 前台启动（:8000，文档 /docs，探活 /health）
bash scripts/start.sh / stop.sh      # 后台启停（stop 连带清 8000 端口上的 reload 子进程）
bash scripts/test.sh                 # 全部测试；参数透传给 pytest，如：
bash scripts/test.sh tests/models/test_note.py::test_legacy_note_type_is_normalized
bash scripts/lint.sh                 # ruff + mypy；存量有欠账，新代码不许新增
uv run python -m src.collectors.xhs_api 口红   # 单轮采集冒烟（会扣费，不跑调度器）

cd frontend
bash scripts/dev.sh                  # :3000，入口 /dashboard
bash scripts/lint.sh
npm run build
```

## 架构

- **后端** `backend/`：`main.py` 挂路由、启动 MongoDB / 调度器 / WebSocket 心跳。`src/collectors`（调度 + TikHub 采集）、`src/analyzers`（LLM 情感，失败降级规则匹配）、`src/services`（告警 / 竞品 / 趋势 / KOL / 负面流 / 词表）、`src/api`（薄路由层）、`src/db`（连接 + 公共过滤条件）、`src/maintenance`（清理脚本的实现）。
- **调度**：只有一个每日任务 `daily_collect`（北京 8 点），串行"采集 → 情感分析 → 告警扫描"；启动时若当天还没采过才补一次。详见 `docs/agent/collection.md`。
- **路由**（`/api/` 下）：`notes` `comments` `sentiment` `trends` `competitors` `alerts` `kol` `config`，全部读 MongoDB。
- **WebSocket** `/ws`：`new_note` | `sentiment_update` | `alert` | `heartbeat`。
- **前端** `frontend/src/`：三个页面 `app/dashboard`（主看板）、`dashboard/kol`、`dashboard/negative`。接口调用和类型都按业务拆文件，统一从 `lib/api/index.ts`、`types/index.ts` 导出；`lib/websocket.tsx` 是全局唯一连接，组件用 `useWebSocket` 订阅。Next.js 16 与训练数据差异大，动前端前先看 `frontend/AGENTS.md`。

## 关键约束

- **TikHub 每次成功调用都扣费**：采集每天一次，别无谓重启、别手动多跑采集；一页固定 20 条。接口版本、重试、排序不可靠等坑见 `docs/agent/collection.md`。
- **监控词表以数据库为准**：运行时词表在 `monitor_keywords`，`.env` 只在空表时播种；改词表要同步 `.env`。
- **相关性过滤**：所有读侧必须用 `src/db/filters.py::ON_TOPIC` 排除 off_topic 笔记。
- **聚合口径**：按 `search_keyword` 聚合（`category` 只是桶），按 `published_at` 做时间轴，按 `dedup_key` 去重。
- **评论采集已关停**：前端只做笔记级舆情，别重新接评论。
- 清理脚本（去重 / 噪声 / 孤儿词）默认只预览，加 `--apply` 才执行。

## 专题文档（按需读）

| 任务 | 文档 |
|------|------|
| 采集、调度、TikHub 接口 | `docs/agent/collection.md` |
| 字段口径、词表、相关性、清理、告警、负面工作台 | `docs/agent/data-model.md` |
| KOL 打分 / 账号分类 / 人工态 | `docs/agent/kol.md`（完整设计 `docs/kol-discovery-design.md`） |

## 环境配置

- 后端 `backend/.env`（模板 `.env.example`）：`TIKHUB_TOKEN`、`MONGODB_URL`（默认 `localhost:27017`）、`MONITOR_KEYWORDS` / `COMPETITORS`（JSON 数组，仅播种用）、`SENTIMENT_PROVIDER=llm` + `SENTIMENT_API_BASE` / `SENTIMENT_API_KEY` / `SENTIMENT_MODEL`（现用 DeepSeek，OpenAI 兼容接口）。
- 前端 `frontend/.env.local`：`NEXT_PUBLIC_API_URL`、`NEXT_PUBLIC_WS_URL`。
- 包管理：后端 uv（禁止 pip / poetry），前端 npm。
