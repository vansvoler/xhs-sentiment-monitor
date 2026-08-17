# 负面筛选错误修复 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 修复负面筛选接口 500 及前端保留旧列表造成的误导。

**Architecture:** 在后端模型输入边界归一历史枚举值并清理存量数据；前端显式管理列表错误状态，失败时清空旧数据。保持现有 API、筛选参数和列表组件结构不变。

**Tech Stack:** FastAPI、Pydantic v2、MongoDB、Next.js 16、React 19、TypeScript

---

### Task 1: 后端历史类型兼容

**Files:**
- Create: `backend/tests/models/test_note.py`
- Modify: `backend/src/models/note.py`

- [ ] 编写测试，断言 `Note.model_validate()` 把输入 `type="note"` 归一为 `NoteType.NORMAL`。
- [ ] 通过 `bash backend/scripts/test.sh tests/models/test_note.py -q` 确认测试先失败。
- [ ] 在 `Note` 上增加 `field_validator("type", mode="before")`，仅映射 `note -> normal`。
- [ ] 重新运行测试并确认通过。

### Task 2: 前端失败状态

**Files:**
- Modify: `frontend/src/components/xhs-sentiment/xhs-sentiment-dashboard.tsx`

- [ ] 增加 `notesError` 状态。
- [ ] 请求开始时清除错误；请求失败时清空 `notes`、关闭分页并写入错误文案。
- [ ] 在列表区域优先展示错误文案，成功请求继续展示 `NotesTable`。
- [ ] 运行前端 lint 和生产构建。

### Task 3: 数据清理与端到端验证

**Files:**
- Modify data: MongoDB `xhs_sentiment.notes`

- [ ] 将目标记录 `69fc85b50000000035026c2a` 的 `type` 从 `note` 更新为 `normal`，并确认只修改一条。
- [ ] 验证所有非法 `type` 计数为 0。
- [ ] 验证品牌负面接口返回 200、只有一条且情感为 negative。
- [ ] 运行 `bash scripts/smoke.sh` 并确认通过。

