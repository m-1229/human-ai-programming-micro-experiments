#!/usr/bin/env bash
# 第 13 周「技术债重构」一键复现脚本
#
# 流程：
#   1. 在 work/ 中重建重构版目录，复制 focus_stats 包 + 数据 + 测试
#   2. 运行重构版验收测试（同一套 5 条断言，证明行为不变）
#   3. 运行重构版入口，落盘输出与 summary.json
#   4. 与 week01 原脚本的 summary.json 做 diff（证明输出契约一致）
#
# 依赖：python（标准库即可，重构版已去 rich 依赖）、git、bash

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WEEK01="$(cd "$HERE/../week01-dependency-crash" && pwd)"
WORK="$HERE/work"
REFACTORED="$HERE/templates/refactored"
EVIDENCE="$HERE/evidence"

# 用 week01 的 venv python（已装 rich，用于跑「原脚本」基线；重构版不需要 rich）
PY="$WEEK01/.venv/Scripts/python.exe"
if [ ! -x "$PY" ]; then
  PY="python"
fi

echo "=== 重建 work/ ==="
rm -rf "$WORK"
mkdir -p "$WORK"

cp -R "$REFACTORED/." "$WORK/refactored/"

# 复制数据（重构版包内需 focus_log.csv）
cp "$WEEK01/peer-handoff/focus_log.csv" "$WORK/refactored/focus_stats/focus_log.csv"

cd "$WORK/refactored"

echo ""
echo "=== 1. 重构版验收测试（同一套 5 条断言）==="
"$PY" -m unittest discover -s tests -v 2>&1 | tee "$EVIDENCE/02-refactored-tests-green.log"

echo ""
echo "=== 2. 重构版入口运行输出 ==="
"$PY" focus_stats.py 2>&1 | tee "$EVIDENCE/03-refactored-run.log"

echo ""
echo "=== 3. summary.json 对比（重构版 vs week01 原脚本）==="
REF_SUMMARY="$WORK/refactored/focus_stats/out/summary.json"
ORIG_SUMMARY="$WEEK01/peer-handoff/out/summary.json"
{
  echo "# summary.json 对比"
  echo "# 重构版: $REF_SUMMARY"
  echo "# 原脚本: $ORIG_SUMMARY"
  echo ""
  echo '$ diff <原 summary.json> <重构 summary.json>'
} > "$EVIDENCE/04-summary-diff.log"

if [ -f "$ORIG_SUMMARY" ]; then
  if diff -u "$ORIG_SUMMARY" "$REF_SUMMARY" >> "$EVIDENCE/04-summary-diff.log" 2>&1; then
    echo "  [结论] summary.json 完全一致（输出契约不变）" >> "$EVIDENCE/04-summary-diff.log"
  else
    echo "  [结论] summary.json 存在差异！" >> "$EVIDENCE/04-summary-diff.log"
  fi
else
  echo "  [提示] 原脚本 summary.json 不存在，跳过 diff（可先跑 week01 原脚本生成）" >> "$EVIDENCE/04-summary-diff.log"
fi

echo ""
echo "=== 完成，证据已写入 $EVIDENCE ==="
ls -1 "$EVIDENCE"
