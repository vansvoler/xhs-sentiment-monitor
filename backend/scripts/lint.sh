#!/bin/bash
# 后端静态检查：ruff（风格/导入/命名）+ mypy（类型）
# 用法：bash scripts/lint.sh [ruff/mypy 的检查路径，默认 src/]
set -uo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

TARGET="${1:-src/}"
status=0

echo "== ruff =="
uv run --extra dev ruff check "$TARGET" || status=1

echo "== mypy =="
uv run --extra dev mypy "$TARGET" || status=1

exit "$status"
