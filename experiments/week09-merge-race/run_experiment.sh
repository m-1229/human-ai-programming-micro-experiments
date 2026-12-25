#!/usr/bin/env bash
# 第 9 周微实验一键复现脚本（Git Bash / Linux / macOS）
# 场景：静默冲突与集成陷阱——两分支分别改 src/stats.js 的「实参类型」与「默认参数」，
#       git 文本层自动合并无冲突，但合并后 roundToOne 定义(toFixed 需数字) 与调用侧(传字符串) 语义矛盾，
#       自动化测试触发 TypeError，由 MR 评审清单拦截并修复。
# 运行后所有真实命令与输出写入 evidence/。不会改动课程仓库本身。
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$HERE/templates"
WORK="$HERE/work"
EV="$HERE/evidence"
DEMO="$WORK/demo-repo"

export GIT_CEILING_DIRECTORIES="$WORK"

rm -rf "$WORK"
mkdir -p "$WORK" "$EV"
rm -f "$EV"/*.log

log_header() {
  local log="$1" title="$2"
  {
    printf '# %s\n' "$title"
    printf '# 生成时间：%s\n' "$(date '+%Y-%m-%d %H:%M:%S %z')"
    printf '# 环境：%s；Node %s；%s\n' "$(uname -srm)" "$(node --version)" "$(git --version)"
    printf '\n'
  } >> "$log"
}

note() { printf '%s\n\n' "$2" >> "$1"; }

run() {
  local dir="$1" log="$2" cmd="$3"
  {
    printf '$ %s\n' "$cmd"
    ( cd "$dir" && bash -c "$cmd" ) 2>&1
    local rc=$?
    printf '[exit code: %s]\n\n' "$rc"
  } >> "$log"
}

# =====================================================================
# 01 基线：复制 focus-log-calc（含回归套件），确认全绿
# =====================================================================
LOG01="$EV/01-baseline-green.log"
log_header "$LOG01" "01 基线：focus-log-calc（含回归套件）全绿"

mkdir -p "$DEMO"
cp -R "$T/baseline/." "$DEMO/"
rm -rf "$DEMO/out" "$DEMO/scripts"

run "$DEMO" "$LOG01" "git init -b main"
run "$DEMO" "$LOG01" 'git config user.name "Merge Maintainer"'
run "$DEMO" "$LOG01" 'git config user.email "merge@example.local"'
run "$DEMO" "$LOG01" "git config core.quotepath false"
run "$DEMO" "$LOG01" "git config core.autocrlf false"

note "$LOG01" "# 基线全量单测（node --test）——真实全绿："
run "$DEMO" "$LOG01" "npm test"
note "$LOG01" "# 基线回归套件（npm run regression）——真实全绿："
run "$DEMO" "$LOG01" "npm run regression"

note "$LOG01" "# 提交基线："
run "$DEMO" "$LOG01" "git add ."
run "$DEMO" "$LOG01" 'git commit -m "chore: baseline focus-log-calc with regression suite"'
run "$DEMO" "$LOG01" 'git log -1 --format="%h %s"'

# =====================================================================
# 02 分支 feature/arg-type：改「实参类型」（调用侧传字符串）
# =====================================================================
LOG02="$EV/02-branch-arg-type.log"
log_header "$LOG02" "02 分支 feature/arg-type：把 roundToOne 实参类型从数字改为字符串（只改调用侧第 25 行）"

run "$DEMO" "$LOG02" "git switch -c feature/arg-type"
cp "$T/feature-a/src/stats.js" "$DEMO/src/stats.js"
run "$DEMO" "$LOG02" "git diff -- src/stats.js"
note "$LOG02" "# 该分支测试（node --test）——真实全绿（roundToOne 基线定义用 * 隐式转换，字符串仍算对）："
run "$DEMO" "$LOG02" "npm test"
run "$DEMO" "$LOG02" "git add src/stats.js"
run "$DEMO" "$LOG02" 'git commit -m "refactor(stats): pass string to roundToOne (arg-type change)"'
run "$DEMO" "$LOG02" 'git log -1 --format="%h %s"'

# =====================================================================
# 03 分支 feature/default-param：加「默认参数」digits（定义侧 toFixed）
# =====================================================================
LOG03="$EV/03-branch-default-param.log"
log_header "$LOG03" "03 分支 feature/default-param：给 roundToOne 加默认参数 digits，函数体改用 toFixed（改定义侧第 9-11 行）"

run "$DEMO" "$LOG03" "git switch main"
run "$DEMO" "$LOG03" "git switch -c feature/default-param"
cp "$T/feature-b/src/stats.js" "$DEMO/src/stats.js"
run "$DEMO" "$LOG03" "git diff -- src/stats.js"
note "$LOG03" "# 该分支测试（node --test）——真实全绿（toFixed 接收数字实参）："
run "$DEMO" "$LOG03" "npm test"
run "$DEMO" "$LOG03" "git add src/stats.js"
run "$DEMO" "$LOG03" 'git commit -m "feat(stats): make roundToOne precision configurable via default param"'
run "$DEMO" "$LOG03" 'git log -1 --format="%h %s"'

# =====================================================================
# 04 合并两分支：git 自动合并（文本层无冲突）
# =====================================================================
LOG04="$EV/04-merge-no-conflict.log"
log_header "$LOG04" "04 合并 feature/arg-type + feature/default-param：git 文本层无冲突自动合并"

run "$DEMO" "$LOG04" "git switch main"
note "$LOG04" "# 合并 feature/arg-type（--no-ff，保留合并提交）："
run "$DEMO" "$LOG04" "git merge --no-ff feature/arg-type -m \"merge: arg-type change (string arg)\""
note "$LOG04" "# 合并 feature/default-param（--no-ff）——预期文本层无冲突（两分支改不同行）："
run "$DEMO" "$LOG04" "git merge --no-ff feature/default-param -m \"merge: default-param change (toFixed)\""
note "$LOG04" "# 合并后 src/stats.js 现状（定义是 toFixed 版，调用侧是字符串版，语义矛盾）："
run "$DEMO" "$LOG04" "sed -n '9,12p;25p' src/stats.js"
run "$DEMO" "$LOG04" "git log --oneline --graph --decorate --all"

# =====================================================================
# 05 合并后测试：触发静默逻辑错误（TypeError）
# =====================================================================
LOG05="$EV/05-merge-silent-error.log"
log_header "$LOG05" "05 合并后自动化测试：触发静默逻辑错误（TypeError: value.toFixed is not a function）"

note "$LOG05" "# 合并后全量单测——真实失败（roundToOne 收到字符串，toFixed 不存在）："
run "$DEMO" "$LOG05" "npm test"
note "$LOG05" "# 合并后回归套件——真实失败："
run "$DEMO" "$LOG05" "npm run regression"

# =====================================================================
# 06 评审拦截：按 MR 评审清单修复，合并后全绿
# =====================================================================
LOG06="$EV/06-review-fix-green.log"
log_header "$LOG06" "06 评审拦截：按 MR 评审清单修复（回退字符串实参 + 保留默认参数），全量测试全绿"

note "$LOG06" "# 修复：回退调用侧字符串实参为数字，保留默认参数 digits 与 toFixed（fixed 版），并导出 roundToOne 供精度用例测试："
cp "$T/fixed/src/stats.js" "$DEMO/src/stats.js"
cp "$T/fixed/tests/stats.test.js" "$DEMO/tests/stats.test.js"
run "$DEMO" "$LOG06" "git diff -- src/stats.js tests/stats.test.js"

note "$LOG06" "# 修复后全量单测——真实全绿（含新增 roundToOne 精度用例 3 条）："
run "$DEMO" "$LOG06" "npm test"
note "$LOG06" "# 修复后回归套件——真实全绿："
run "$DEMO" "$LOG06" "npm run regression"

note "$LOG06" "# 把 MR 评审清单入库（docs/MR-REVIEW.md）并提交："
mkdir -p "$DEMO/docs"
cp "$T/review/MR-REVIEW.md" "$DEMO/docs/MR-REVIEW.md"
run "$DEMO" "$LOG06" "git add src/stats.js tests/stats.test.js docs/MR-REVIEW.md"
run "$DEMO" "$LOG06" 'git commit -m "fix(stats): restore numeric arg, keep default-param, add precision tests"'
run "$DEMO" "$LOG06" 'git log --oneline --graph --decorate --all'
run "$DEMO" "$LOG06" "git status --short --branch"

# 快照评审清单到 evidence/
cp "$DEMO/docs/MR-REVIEW.md" "$EV/07-MR-REVIEW.md"

echo "[week09] 实验完成，日志已写入 $EV"
