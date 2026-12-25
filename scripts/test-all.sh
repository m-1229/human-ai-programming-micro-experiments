#!/usr/bin/env bash
# 全量测试聚合脚本：一条命令跑通仓库所有测试集。
#
# 用法：bash scripts/test-all.sh
# 覆盖：
#   1. focus-log-calc 单测（week02 基线，零依赖）      8 条
#   2. 回归套件（week10，零依赖）                      5 条
#   3. 数据清洗工具（project，零依赖）                 9 条
#   4. week01 Python 验收测试（需 .venv，已装 rich）    5 条
#   5. 契约测试（week05，通过 run_experiment.sh 重建 work 并 npm install）19 条
#
# 依赖：bash、node v20+、python（含 .venv）、git、npm（联网，仅契约测试）
# 退出码：任一测试集失败即非零。

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
FAILED=0

say() { printf '\n\033[1;36m==== %s ====\033[0m\n' "$1"; }

# 1. focus-log-calc 单测
say "1/5 focus-log-calc 单测（week02 基线）"
( cd "$ROOT/experiments/week02-overwrite-recovery/templates/base" && node --test --test-reporter=spec ) || FAILED=1

# 2. 回归套件
say "2/5 回归套件（week10）"
( cd "$ROOT/experiments/week10-regression/templates/baseline" && npm run regression ) || FAILED=1

# 3. 数据清洗工具
say "3/5 数据清洗工具（project）"
( cd "$ROOT/project" && npm test ) || FAILED=1

# 4. week01 Python 验收测试
say "4/5 week01 Python 验收测试"
PY="$ROOT/experiments/week01-dependency-crash/.venv/Scripts/python.exe"
if [ -x "$PY" ]; then
  ( cd "$ROOT/experiments/week01-dependency-crash" && "$PY" -m unittest discover -s tests -v ) || FAILED=1
else
  echo "[跳过] 未找到 .venv，请先在 week01 目录执行 python -m venv .venv 并安装 requirements.txt"
  FAILED=1
fi

# 5. 契约测试（week05，优先复用已重建的 work，避免重写 evidence）
say "5/5 契约测试（week05）"
DEMO="$ROOT/experiments/week05-schema-contract/work/demo-repo"
if [ -f "$DEMO/package.json" ] && [ -d "$DEMO/node_modules" ]; then
  ( cd "$DEMO" && npm test ) || FAILED=1
else
  echo "[契约测试] work 未重建，先运行 run_experiment.sh（会重建 work 并重写 week05 的 evidence）"
  ( cd "$ROOT" && bash experiments/week05-schema-contract/run_experiment.sh >/dev/null 2>&1 ) && \
    ( cd "$DEMO" && npm test ) || FAILED=1
fi

say "完成"
if [ "$FAILED" -eq 0 ]; then
  echo "全部测试集通过。"
else
  echo "存在失败测试集，请检查上方输出。"
fi
exit "$FAILED"
