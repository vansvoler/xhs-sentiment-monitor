# 小红书舆情监控

监控品牌、竞品和行业关键词在小红书上的笔记：每天自动采集一次，用大模型判断情感和是否真的相关，生成负面告警、竞品对比、趋势和 KOL 候选名单，在网页看板上实时查看。

> 官方情报（UCAS / 大学官网 / 考试局 / 签证）已拆分为独立项目 `study-abroad-intel`，本仓库只做小红书舆情。

## 技术栈

- 后端：Python 3.11+ / FastAPI / MongoDB / APScheduler
- 数据源：TikHub 小红书接口（按次计费）
- 情感与相关性：OpenAI 兼容接口的大模型（现用 DeepSeek），失败时降级为规则匹配
- 前端：Next.js 16 / React 19 / Tailwind CSS 4 / Recharts
- 实时推送：WebSocket

## 快速开始

环境要求：Python 3.11+、[uv](https://docs.astral.sh/uv/)、MongoDB、Node.js。

```bash
# 1. 后端依赖与配置
cd backend
uv venv --python 3.11 && uv pip install -e ".[dev]"
cp .env.example .env        # 填 TIKHUB_TOKEN、MONGODB_URL、监控词、SENTIMENT_* 等

# 2. 前端依赖与配置
cd ../frontend
npm install                 # 并在 .env.local 配 NEXT_PUBLIC_API_URL / NEXT_PUBLIC_WS_URL

# 3. 回到根目录一键启动前后端
cd ..
bash scripts/dev-all.sh
```

- 看板：http://localhost:3000/dashboard（另有 `/dashboard/kol`、`/dashboard/negative`）
- 接口文档：http://localhost:8000/docs
- 连通检查：`bash scripts/smoke.sh`

## 页面

| 页面 | 作用 |
|------|------|
| `/dashboard` | 舆情总览：情感分布、趋势、竞品对比、热门话题、告警、监控词管理 |
| `/dashboard/negative` | 负面舆情工作台：按影响力排序，标记处置状态 |
| `/dashboard/kol` | KOL 挖掘：按关联度与互动打分的候选名单，可人工入选 / 排除 |

## 注意

- TikHub 每次成功调用都扣费，采集每天只在北京时间 8 点跑一次，重启不会重复采集。
- 开发说明（命令、架构、约束）见 `CLAUDE.md` 与 `docs/agent/`。

## 许可证

MIT
