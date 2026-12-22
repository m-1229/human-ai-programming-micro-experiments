#!/usr/bin/env bash
# 第 7 周微实验 / A4 交接验证一键复现脚本（Git Bash / Linux / macOS）
# 作用：
#   1) 把课程仓库复制两份到 work/：no-doc（删除所有 .md 文档）与 with-doc（只保留根 README.md + AGENTS.md）；
#   2) 用 tools/handover_probe.js 模拟「新会话」在两种条件下回答 10 个接手问题，并完成同一个小修改
#      （为 focus-log-calc 增加 longestMinutes 字段、更新终端摘要与测试），记录真实输出与耗时；
#   3) 对真实仓库根目录只读 README.md + AGENTS.md 做关键信息可达性检查（docs-check）。
# 依赖：git、node（v22+）、bash、diff。不会改动课程仓库本身。
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
WORK="$HERE/work"
EV="$HERE/evidence"
PROBE="$HERE/tools/handover_probe.js"
DEMO_REL="experiments/week02-overwrite-recovery/templates/base"

mkdir -p "$EV"
rm -rf "$WORK"
mkdir -p "$WORK/no-doc" "$WORK/with-doc"

copy_repo() {
  local dest="$1"
  cd "$ROOT" || exit 1
  git ls-files -co --exclude-standard | grep -v '^experiments/week07-agents-handover/' | while IFS= read -r f; do
    [ -f "$f" ] || continue
    mkdir -p "$dest/$(dirname "$f")"
    cp "$f" "$dest/$f"
  done
}

copy_repo "$WORK/no-doc"
copy_repo "$WORK/with-doc"

# 无文档副本：删除全部 .md
(cd "$WORK/no-doc" && find . -type f -name '*.md' -delete)
# 有文档副本：只保留根 README.md 与 AGENTS.md
(cd "$WORK/with-doc" && find . -type f -name '*.md' | grep -v -E '^\./(README\.md|AGENTS\.md)$' | while IFS= read -r f; do rm -f "$f"; done)

# ---------- 01 无文档接手 ----------
LOG01="$EV/01-no-doc-handover.log"
{
  echo "# 第 7 周交接实验 — 场景 A：无文档接手"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "# 源仓库 HEAD: $(git -C "$ROOT" rev-parse HEAD)"
  echo "# 副本: work/no-doc（课程仓库副本，删除所有 .md 说明文档，仅保留代码/脚本/模板/历史证据日志）"
  echo "# 副本 .md 文档数量: $(cd "$WORK/no-doc" && find . -type f -name '*.md' | wc -l)"
  echo "# 副本文件总数: $(cd "$WORK/no-doc" && find . -type f | wc -l)"
  echo
  node "$PROBE" --mode no-doc --target "$WORK/no-doc" 2>&1
  echo "[probe exit code: $?]"
  echo
  echo "============================================================"
  echo "[真实 diff] 无文档副本中小修改实际改动了哪些文件（对比源仓库模板）"
  echo "============================================================"
  for f in src/stats.js src/report.js tests/stats.test.js tests/report.test.js; do
    diff -u "$ROOT/$DEMO_REL/$f" "$WORK/no-doc/$DEMO_REL/$f" 2>&1 | sed -n '1,60p'
  done
} > "$LOG01" 2>&1

# ---------- 02 有 AGENTS.md + README 接手 ----------
LOG02="$EV/02-with-agents-card-handover.log"
{
  echo "# 第 7 周交接实验 — 场景 B：只凭根目录 AGENTS.md + README.md 接手"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "# 源仓库 HEAD: $(git -C "$ROOT" rev-parse HEAD)"
  echo "# 副本: work/with-doc（课程仓库副本，仅保留根 README.md 与 AGENTS.md 两份文档，其余 .md 已删除）"
  echo "# 副本 .md 文档: $(cd "$WORK/with-doc" && find . -type f -name '*.md' | sort | tr '\n' ' ')"
  echo
  node "$PROBE" --mode with-doc --target "$WORK/with-doc" 2>&1
  echo "[probe exit code: $?]"
  echo
  echo "============================================================"
  echo "[真实 diff] 有文档副本中小修改实际改动了哪些文件（对比源仓库模板）"
  echo "============================================================"
  for f in src/stats.js src/report.js tests/stats.test.js tests/report.test.js; do
    diff -u "$ROOT/$DEMO_REL/$f" "$WORK/with-doc/$DEMO_REL/$f" 2>&1 | sed -n '1,60p'
  done
} > "$LOG02" 2>&1

# ---------- 03 真实仓库根目录 README + AGENTS 可达性 ----------
LOG03="$EV/03-root-readme-agents-keyfacts.log"
{
  echo "# 第 7 周 / A4 交接验证 — 真实仓库根目录只读 README.md + AGENTS.md 的关键信息可达性"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "# 源仓库 HEAD: $(git -C "$ROOT" rev-parse HEAD)"
  echo
  node "$PROBE" --mode docs-check --target "$ROOT" 2>&1
  echo "[probe exit code: $?]"
} > "$LOG03" 2>&1

echo "[done] 证据已写入:"
ls -1 "$EV"
