#!/usr/bin/env bash
# 第 11 周微实验 / A6 补强一键复现脚本：可验证微里程碑进度审计
# 作用：真实统计原子提交（git log / git rev-list），并真实运行各演示项目测试，
#       落盘 evidence/01-milestone-audit.log，作为里程碑验收证据。
# 依赖：git、node（v22+）、bash。只读课程仓库，不写入任何 work/，不改动仓库本体。
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
EV="$HERE/evidence"
LOG="$EV/01-milestone-audit.log"

mkdir -p "$EV"

{
  echo "# 第 11 周 / A6 微里程碑进度审计 —— 真实证据"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "# 环境: node $(node --version) / git $(git --version)"
  echo ""
  echo "## 1. 原子提交记录（全部提交历史，按 scope 归类）"
  echo '$ git log --oneline --no-merges'
} > "$LOG"

(cd "$ROOT" && git log --oneline --no-merges) >> "$LOG"

{
  echo ""
  echo '$ git rev-list --count HEAD'
  echo "总提交数: $(cd "$ROOT" && git rev-list --count HEAD)"
  echo ""
  echo "## 2. 演示项目测试通过率（真实运行）"
} >> "$LOG"

# demo 单测
{
  echo '$ cd experiments/week02-overwrite-recovery/templates/base && node --test --test-reporter=spec'
  echo '  [focus-log-calc 单测输出，节选]'
  (cd "$ROOT/experiments/week02-overwrite-recovery/templates/base" && node --test --test-reporter=spec 2>&1 | grep -E '^ℹ (tests|pass|fail)')
} >> "$LOG"

# 回归套件
{
  echo '$ cd experiments/week10-regression/templates/baseline && npm run regression'
  echo '  [回归套件输出，节选]'
  (cd "$ROOT/experiments/week10-regression/templates/baseline" && npm run regression 2>&1 | grep -E '^ℹ (tests|pass|fail)')
} >> "$LOG"

# 契约测试（work/demo-repo 由 week05 脚本重建，可能不存在）
{
  echo '$ cd experiments/week05-schema-contract/work/demo-repo && npm test'
  if [ -f "$ROOT/experiments/week05-schema-contract/work/demo-repo/package.json" ]; then
    echo '  [契约测试输出，节选]'
    (cd "$ROOT/experiments/week05-schema-contract/work/demo-repo" && npm test 2>&1 | grep -E '^ℹ (tests|pass|fail)')
  else
    echo '  [跳过] work/demo-repo 不存在（被 gitignore，需先 bash experiments/week05-schema-contract/run_experiment.sh 重建）'
  fi
} >> "$LOG"

echo "[done] 证据已写入：$LOG"
