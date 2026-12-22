#!/usr/bin/env bash
# 第 10 周微实验 / A5 补强一键复现脚本（Git Bash / Linux / macOS）
# 作用：在已忽略的 work/demo-repo 中真实执行「回归套件 + MR 评审」全流程：
#   1) 基线仓库（focus-log-calc）+ 新增回归测试套件（5 条，覆盖正常/空值/非法边界）；
#   2) 提交基线后新建 feature/robustness 分支，引入真实缺陷（放宽 isValid 判空）；
#   3) 运行回归套件真实失败（1 条非法边界用例 AssertionError）——对应 MR 意见 1；
#   4) 回 main 修复（恢复 Number.isFinite），回归 5/5 全绿、全量 10/10 全绿；
#   5) 评审文档 MR-REVIEW.md 入库；--no-ff 合并 feature 分支保留合并提交。
# 依赖：git、node（v22+）、bash、diff。不会改动课程仓库本身。
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
T="$HERE/templates"
WORK="$HERE/work"
EV="$HERE/evidence"
DEMO="$WORK/demo-repo"

mkdir -p "$EV"
rm -rf "$WORK"
mkdir -p "$WORK"

run() {
  local cwd="$1"; local log="$2"; local cmd="$3"
  printf '\n$ %s\n' "$cmd" >> "$log"
  (cd "$cwd" && eval "$cmd") >> "$log" 2>&1
  printf '[exit code: %s]\n' "$?" >> "$log"
}
note() { local log="$1"; shift; printf '\n# %s\n' "$*" >> "$log"; }

LOG01="$EV/01-regression-suite-baseline.log"
LOG02="$EV/02-mr-feature-regression-fail.log"
LOG03="$EV/03-fix-merge-green.log"

# ---------- 1) 基线仓库 + 回归套件 ----------
{
  echo "# 第 10 周 / A5 — 阶段 1：基线仓库 + 回归测试套件"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "# 环境: node $(node --version) / git $(git --version)"
} > "$LOG01"

mkdir -p "$DEMO"
cp -R "$T/baseline/." "$DEMO/"
rm -rf "$DEMO/.git" "$DEMO/out"

cd "$DEMO"
git init -q -b main
git config user.name "Wardell"
git config user.email "wardell@example.local"
git config core.quotepath false
git config core.autocrlf false

note "$LOG01" "# 初始化演示仓库，写入基线项目（focus-log-calc）与新增回归套件 tests/regression/regression.test.js、npm run regression 脚本。"
run "$DEMO" "$LOG01" "git status --short --branch"
run "$DEMO" "$LOG01" "git add ."
run "$DEMO" "$LOG01" "git commit -q -m 'chore: bootstrap focus-log-calc with regression suite'"
run "$DEMO" "$LOG01" "git log --oneline -1"

note "$LOG01" "# 一条命令跑回归套件（5 条核心用例：正常/空值/非法边界）——真实输出："
run "$DEMO" "$LOG01" "npm run regression"

note "$LOG01" "# 全量单测（既有 5 条 + 回归 5 条 = 10 条）——真实输出："
run "$DEMO" "$LOG01" "npm test"

# ---------- 2) feature/robustness 分支引入缺陷 ----------
{
  echo "# 第 10 周 / A5 — 阶段 2：feature/robustness 引入缺陷，回归套件真实失败"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
} > "$LOG02"

BASE_SHORT=$(git rev-parse --short HEAD)
note "$LOG02" "# 在基线提交 $BASE_SHORT 上新建 feature/robustness 分支。"
run "$DEMO" "$LOG02" "git checkout -q -b feature/robustness"
cp "$T/feature/src/stats.js" "$DEMO/src/stats.js"
run "$DEMO" "$LOG02" "git add src/stats.js"
run "$DEMO" "$LOG02" "git commit -q -m 'refactor: loosen minutes validation (WIP)'"

note "$LOG02" "# 缺陷：isValid 把 Number.isFinite 放宽为 !Number.isNaN，字符串 '30' 被当作有效分钟数。真实 diff："
run "$DEMO" "$LOG02" "git diff HEAD~1 -- src/stats.js"

note "$LOG02" "# 在 feature 分支上跑回归套件——真实失败（非法边界用例）："
run "$DEMO" "$LOG02" "npm run regression"

# ---------- 3) 回 main 修复 + 合并 ----------
{
  echo "# 第 10 周 / A5 — 阶段 3：按评审意见修复、回归全绿、--no-ff 合并"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
} > "$LOG03"

note "$LOG03" "# 回 main，按 MR 意见 1 修复 isValid（恢复 Number.isFinite），并把评审文档 MR-REVIEW.md 入库。"
run "$DEMO" "$LOG03" "git checkout -q main"
cp "$T/baseline/src/stats.js" "$DEMO/src/stats.js"
mkdir -p "$DEMO/docs"
cp "$T/review/docs/MR-REVIEW.md" "$DEMO/docs/MR-REVIEW.md"
run "$DEMO" "$LOG03" "git add src/stats.js docs/MR-REVIEW.md"
run "$DEMO" "$LOG03" "git commit -q -m 'fix: restore Number.isFinite validation and add MR review record'"

note "$LOG03" "# 修复后回归套件——真实全绿："
run "$DEMO" "$LOG03" "npm run regression"
note "$LOG03" "# 全量单测——真实全绿（10 条）："
run "$DEMO" "$LOG03" "npm test"

note "$LOG03" "# --no-ff 合并 feature/robustness，保留合并提交（合并结果与 main 修复后一致）。"
run "$DEMO" "$LOG03" "git merge --no-ff feature/robustness -m 'merge: robustness branch after review'"
run "$DEMO" "$LOG03" "git log --oneline --graph --decorate --all"
run "$DEMO" "$LOG03" "git status --short --branch"

echo "[done] 证据已写入:"
ls -1 "$EV"
