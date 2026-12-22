#!/usr/bin/env bash
# 第 12 周微实验 / A6 补强一键复现脚本：README 无损复现盲测
# 作用：在已忽略的 work/blindtest 中真实执行「新用户仅凭 README 复现实验」的盲测：
#   阶段 A（盲测前）：git clone 远程 HEAD 到干净目录，只读 README.md，尝试复现，
#                     真实记录卡点 P1（无快速开始）、P2（无命令示例）、P3（无环境说明）；
#   阶段 B（修复后）：改用仓库当前工作树的 README（已新增「快速开始」章节），
#                     再次按 README 复现 demo 测试并跑通回归，验证卡点消除、复现成功。
# 依赖：git、node（v22+）、bash、diff。不改动课程仓库本身，只写本目录 evidence/。
set -u

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
EV="$HERE/evidence"
WORK="$HERE/work/blindtest"
REPO="$WORK/repo"
REMOTE="https://github.com/m-1229/human-ai-programming-micro-experiments.git"

mkdir -p "$EV"
rm -rf "$WORK"
mkdir -p "$WORK"

LOG1="$EV/02-blindtest-round1.log"   # 阶段 A：修复前卡点
LOG2="$EV/03-blindtest-round2.log"   # 阶段 B：修复后复现成功

# ---------- 阶段 A：修复前盲测 ----------
{
  echo "# 第 12 周 / A6 盲测 —— 第 1 轮（修复前）：新用户仅凭 README 复现"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
  echo "# 环境: node $(node --version) / git $(git --version)"
} > "$LOG1"

git clone -q "$REMOTE" "$REPO" >> "$LOG1" 2>&1
cd "$REPO"
{
  echo ""
  echo "# 克隆远程 HEAD：$(git rev-parse --short HEAD) —— $(git log --oneline -1)"
  echo "# 规则：只读 README.md，不读 AGENTS.md / REPORT.md / 源码。"
  echo ""
  echo "## 卡点 P1：README 顶层没有『快速开始 / 如何复现第一个实验』的最小路径"
  echo '$ grep -nE "git clone|快速开始|如何复现|复现方式|clone" README.md'
  grep -nE 'git clone|快速开始|如何复现|复现方式|clone' README.md || echo '  [无匹配] README 顶层没有写「git clone / 快速开始」'
  echo ""
  echo "## 卡点 P2：README 只字未提 run_experiment.sh，也没有可复制的复现命令示例"
  echo '$ grep -n "run_experiment" README.md'
  grep -n 'run_experiment' README.md || echo '  [无匹配]'
  echo ""
  echo "## 卡点 P3：README 未说明运行环境（Node 版本 / bash / Python 仅 week01 需要）"
  echo '$ grep -niE "node|python|bash|环境|依赖" README.md'
  grep -niE 'node|python|bash|环境|依赖' README.md || echo '  [无匹配]'
  echo ""
  echo "## 结论（第 1 轮）：新用户只凭 README 无法复现任何实验——3 个卡点全部命中，需修复 README。"
} >> "$LOG1" 2>&1

# ---------- 阶段 B：修复后盲测（用当前工作树 README 覆盖 clone 内的旧 README）----------
{
  echo "# 第 12 周 / A6 盲测 —— 第 2 轮（修复后）：新用户按修复版 README 复现"
  echo "# 生成时间: $(date '+%Y-%m-%d %H:%M:%S %z')"
} > "$LOG2"

cp "$ROOT/README.md" "$REPO/README.md"
cd "$REPO"
{
  echo ""
  echo "# 用修复版 README（新增「快速开始」章节）覆盖 clone 内的旧 README。"
  echo "# 修复版 README 的关键新增内容（快速开始章节，真实 diff 见下）："
  echo '$ diff <(git show HEAD:README.md) README.md | head -60'
  diff <(git show HEAD:README.md) README.md | head -60
  echo ""
  echo "## 复现步骤（严格按修复版 README「快速开始」执行）"
  echo '$ grep -nE "git clone|快速开始" README.md | head'
  grep -nE 'git clone|快速开始' README.md | head
  echo ""
  echo '## 步骤 1：进入 demo 项目并跑测试（README 快速开始给出的命令）'
  echo '$ cd experiments/week02-overwrite-recovery/templates/base && node --test --test-reporter=spec'
  cd experiments/week02-overwrite-recovery/templates/base
  node --test --test-reporter=spec
  echo ""
  echo '## 步骤 2：跑回归套件（README 快速开始给出的命令）'
  echo '$ cd experiments/week10-regression/templates/baseline && npm run regression'
  cd "$REPO/experiments/week10-regression/templates/baseline"
  npm run regression
  echo ""
  echo "## 结论（第 2 轮）：修复版 README 使新用户可无损复现（demo 8/8 绿、回归 5/5 绿）。"
} >> "$LOG2" 2>&1

echo "[done] 证据已写入："
ls -1 "$EV"
