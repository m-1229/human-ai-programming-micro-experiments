#!/usr/bin/env bash
# 第 6 周微实验一键复现脚本（Git Bash / Linux / macOS）
# 场景：三个 AI 会话同时向同一工作区写入互不兼容的修改（命名冲突 + 口径矛盾），
#       真实复现「混合状态 + 测试失败 + 报告输出 undefined」的并发污染；
#       再以「单工作区串行审查与范围锁定规范」恢复并按会话逐个串行重放，
#       审查门拒绝冲突提案、要求过期补丁在当前 main 上重做。
# 运行后所有真实命令与输出写入 evidence/。不会改动课程仓库本身。
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$HERE/templates"
WORK="$HERE/work"
EV="$HERE/evidence"
DEMO="$WORK/demo-repo"

# 阻止 work/ 下目录向上发现课程仓库
export GIT_CEILING_DIRECTORIES="$WORK"

rm -rf "$WORK"
mkdir -p "$WORK" "$EV"
rm -f "$EV"/*.log

log_header() { # log_header <logfile> <title>
  local log="$1" title="$2"
  {
    printf '# %s\n' "$title"
    printf '# 生成时间：%s\n' "$(date '+%Y-%m-%d %H:%M:%S %z')"
    printf '# 环境：%s；Node %s；%s\n' "$(uname -srm)" "$(node --version)" "$(git --version)"
    printf '\n'
  } >> "$log"
}

note() { # note <logfile> <text>
  printf '%s\n\n' "$2" >> "$1"
}

run() { # run <dir> <logfile> <command string>
  local dir="$1" log="$2" cmd="$3"
  {
    printf '$ %s\n' "$cmd"
    ( cd "$dir" && bash -c "$cmd" ) 2>&1
    local rc=$?
    printf '[exit code: %s]\n\n' "$rc"
  } >> "$log"
}

append_review() { # append_review <markdown text>
  printf '%s\n\n' "$1" >> "$DEMO/docs/collaboration/review-log.md"
}

# =====================================================================
# 01 基线
# =====================================================================
LOG01="$EV/01-baseline.log"
log_header "$LOG01" "01 基线：focus-log-calc 单模块项目，既有 8 条测试全绿"

mkdir -p "$DEMO"
cp -R "$T/baseline/." "$DEMO/"
note "$LOG01" "# 基线演示仓库 focus-log-calc：stats.js 负责 summarize，report.js 负责读取数据、打印汇总并写 out/summary.json；数据 10 条（8 条有效、2 条被剔除）。"

run "$DEMO" "$LOG01" "git init -b main"
run "$DEMO" "$LOG01" 'git config user.name "Project Maintainer"'
run "$DEMO" "$LOG01" 'git config user.email "maintainer@example.local"'
run "$DEMO" "$LOG01" "git config core.quotepath false"
run "$DEMO" "$LOG01" "git config core.autocrlf false"
run "$DEMO" "$LOG01" "git status --short"
run "$DEMO" "$LOG01" "git add -- .gitignore README.md package.json data/focus-log.json src/config.js src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG01" "git diff --cached --stat"
run "$DEMO" "$LOG01" 'git commit -m "chore: seed focus-log-calc baseline for multi-session experiment"'
run "$DEMO" "$LOG01" 'git log -1 --format="%h %ad %an <%ae> %s" --date=iso'
BASE_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

run "$DEMO" "$LOG01" "npm test"
run "$DEMO" "$LOG01" "node src/report.js"

# =====================================================================
# 02 三个会话各自在隔离分支上的提案（单独看全部通过），并复现真实 merge 冲突
# =====================================================================
LOG02="$EV/02-isolated-proposals-and-merge-conflict.log"
log_header "$LOG02" "02 三个独立 AI 会话的提案：各自在隔离分支上测试全绿，但命名与口径互相矛盾；合并 A 与 B 真实冲突"

note "$LOG02" "# 三位「AI 会话」同时领到任务：A 增加 longestMinutes（仅有效记录取最大值）；B 增加 maxMinutes（全部原始记录取最大值）并把 excludedSessions 改名 skippedSessions；C 把 totalMinutes 改名为 total。"
note "$LOG02" "# 先让每个会话在隔离分支上单独产出并自测——单独看都是绿的："

cp -R "$T/session-a/src/." "$DEMO/src/"
cp -R "$T/session-a/tests/." "$DEMO/tests/"
run "$DEMO" "$LOG02" "git switch -c ai/session-a"
run "$DEMO" "$LOG02" "git status --short"
run "$DEMO" "$LOG02" "npm test"
run "$DEMO" "$LOG02" "node src/report.js"
run "$DEMO" "$LOG02" "git add -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG02" 'git commit -m "proposal(session-a): add longestMinutes computed over valid records"'
run "$DEMO" "$LOG02" 'git log -1 --format="%h %s"'
A_BRANCH_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

run "$DEMO" "$LOG02" "git switch main"
cp -R "$T/session-b/src/." "$DEMO/src/"
cp -R "$T/session-b/tests/." "$DEMO/tests/"
run "$DEMO" "$LOG02" "git switch -c ai/session-b"
run "$DEMO" "$LOG02" "git status --short"
run "$DEMO" "$LOG02" "npm test"
run "$DEMO" "$LOG02" "node src/report.js"
run "$DEMO" "$LOG02" "git add -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG02" 'git commit -m "proposal(session-b): add maxMinutes over raw records and rename excludedSessions"'
run "$DEMO" "$LOG02" 'git log -1 --format="%h %s"'
B_BRANCH_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

run "$DEMO" "$LOG02" "git switch main"
cp -R "$T/session-c/src/." "$DEMO/src/"
cp -R "$T/session-c/tests/." "$DEMO/tests/"
run "$DEMO" "$LOG02" "git switch -c ai/session-c"
run "$DEMO" "$LOG02" "git status --short"
run "$DEMO" "$LOG02" "npm test"
run "$DEMO" "$LOG02" "node src/report.js"
run "$DEMO" "$LOG02" "git add -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG02" 'git commit -m "proposal(session-c): rename totalMinutes to total"'
run "$DEMO" "$LOG02" 'git log -1 --format="%h %s"'
C_BRANCH_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

run "$DEMO" "$LOG02" "git switch main"
run "$DEMO" "$LOG02" "git log --oneline --graph --decorate --all"
run "$DEMO" "$LOG02" "git branch -v"

note "$LOG02" "# 将两个互相矛盾的提案 ai/session-a 与 ai/session-b 做普通合并：同一批文件同一批位置被改成不同语义，真实冲突（CONFLICT (content)）。"
run "$DEMO" "$LOG02" "git switch ai/session-a"
run "$DEMO" "$LOG02" "git merge --no-commit --no-ff ai/session-b"
run "$DEMO" "$LOG02" "git status --short"
run "$DEMO" "$LOG02" "grep -n -A 7 '^<<<<<<<' src/stats.js | head -n 22"
run "$DEMO" "$LOG02" "grep -n -A 7 '^<<<<<<<' src/report.js | head -n 18"
run "$DEMO" "$LOG02" "git merge --abort"
run "$DEMO" "$LOG02" "git status --short --branch"
run "$DEMO" "$LOG02" "git switch main"

# =====================================================================
# 03 并发污染：三个会话同时在同一个工作区写入，真实混合状态与测试失败
# =====================================================================
LOG03="$EV/03-concurrent-pollution.log"
log_header "$LOG03" "03 并发污染：三个会话进程同时向同一工作区写入各自版本，交错落盘形成混合状态，测试失败且报告输出 undefined"

note "$LOG03" "# 三个会话没有排队，也没有各自隔离：在基线 main（$BASE_SHORT）的同一工作区里同时启动三个写入进程，各自按不同节奏用整份文件覆盖 src/ 与 tests/。"
note "$LOG03" "# 写入计划（相对启动时刻的秒数）：A: stats@0.5, tests@1.6, report@3.4；B: report@1.8, stats@2.2, tests@2.8；C: stats@1.1, report@1.3, tests@3.9。"

TRACE="$WORK/writes.log"
: > "$TRACE"
session_worker() { # session_worker <id> <template dir> <delay:relpath>...
  local id="$1" dir="$2"
  shift 2
  local pair delay rel sum
  for pair in "$@"; do
    delay="${pair%%:*}"
    rel="${pair#*:}"
    sleep "$delay"
    cp "$dir/$rel" "$DEMO/$rel"
    sum="$(sha256sum "$DEMO/$rel" | cut -c1-12)"
    printf '%s  %s  write %-22s sha256=%s\n' "$(date '+%H:%M:%S.%3N')" "$id" "$rel" "$sum" >> "$TRACE"
  done
}

{
  printf '启动三个写入进程: %s\n\n' "$(date '+%H:%M:%S.%3N')"
} >> "$LOG03"

( session_worker "session-a" "$T/session-a" "0.5:src/stats.js" "1.6:tests/stats.test.js" "1.6:tests/report.test.js" "3.4:src/report.js" ) &
( session_worker "session-b" "$T/session-b" "1.8:src/report.js" "2.2:src/stats.js" "2.8:tests/stats.test.js" "2.8:tests/report.test.js" ) &
( session_worker "session-c" "$T/session-c" "1.1:src/stats.js" "1.3:src/report.js" "3.9:tests/stats.test.js" "3.9:tests/report.test.js" ) &
wait

{
  printf '# 三个进程真实写入时序（按时间排序，sha256 为写入后文件哈希）：\n'
  sort "$TRACE"
  printf '\n全部写入结束: %s\n\n' "$(date '+%H:%M:%S.%3N')"
  printf '# 落盘归属核对（把最终文件与三个会话的模板逐字节比对）：\n'
  for rel in src/stats.js src/report.js tests/stats.test.js tests/report.test.js; do
    owner="(无匹配)"
    for s in a b c; do
      if cmp -s "$DEMO/$rel" "$T/session-$s/$rel"; then owner="session-$s"; fi
    done
    printf '  %-22s <- %s\n' "$rel" "$owner"
  done
  printf '\n'
} >> "$LOG03"

note "$LOG03" "# 观察污染后的工作区：4 个文件都是未提交修改，但来自不同会话的版本（归属见上），无法归属到任何单一任务。"
run "$DEMO" "$LOG03" "git status --short --branch"
run "$DEMO" "$LOG03" "git diff --stat"

note "$LOG03" "# 检查混合落盘结果：统计实现、报告实现与测试断言分属不同会话，字段名与口径互不兼容（如 stats 来自 B：有 maxMinutes / skippedSessions、无 longestMinutes；report 来自 A：读取 longestMinutes、输出「最长一次」）。"
run "$DEMO" "$LOG03" "grep -nE 'longestMinutes|maxMinutes|skippedSessions|excludedSessions|totalMinutes|total =' src/stats.js src/report.js"

note "$LOG03" "# 静默输出污染：报告仍然退出码 0，但打印出「最长一次 undefined 分钟」——不报错却是错误结果。"
run "$DEMO" "$LOG03" "node src/report.js"

note "$LOG03" "# 全量测试真实失败：来自不同会话的代码与断言互不兼容。"
run "$DEMO" "$LOG03" "npm test"

# =====================================================================
# 04 冻结、恢复、写入纪律规范
# =====================================================================
LOG04="$EV/04-restore-and-discipline.log"
log_header "$LOG04" "04 事故处置与纪律：git restore --worktree 恢复基线；提交《单工作区串行审查与范围锁定规范》、三份范围锁定清单与范围检查脚本"

note "$LOG04" "# 按 R6 处置：先留证（见 03 日志），再用 git restore --worktree 精确恢复四个被污染文件，不使用 reset --hard，也不抛弃会话分支（提案仍保留在 ai/session-* 分支上）。"
run "$DEMO" "$LOG04" "git restore --worktree -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG04" "git status --short --branch"
run "$DEMO" "$LOG04" "npm test"

mkdir -p "$DEMO/docs/collaboration/scope-locks" "$DEMO/scripts"
cp "$T/discipline/docs/collaboration/serial-review-and-scope-lock.md" "$DEMO/docs/collaboration/serial-review-and-scope-lock.md"
cp "$T/discipline/docs/collaboration/scope-locks/"*.md "$DEMO/docs/collaboration/scope-locks/"
cp "$T/discipline/scripts/check-scope.js" "$DEMO/scripts/check-scope.js"

cat > "$DEMO/docs/collaboration/review-log.md" <<'EOF'
# 第 6 周串行审查记录

- 规范：`docs/collaboration/serial-review-and-scope-lock.md`
- 审查门：G1 范围核对（check-scope.js）/ G2 差异审阅 / G3 全量测试 / G4 静默输出核对 / G5 原子提交与交接。
- 事故事实：三个会话并发写入同一工作区后，盘面形成来自不同会话的混合版本（见课程仓库 evidence/03 的逐字节归属核对），报告输出「最长一次 undefined 分钟」，测试失败；已用 `git restore --worktree` 恢复到基线提交，各会话原提案保留在 `ai/session-*` 分支。

## 审查记录

EOF

note "$LOG04" "# 规范文档结构（节选标题）与三份范围锁定清单："
run "$DEMO" "$LOG04" "grep -n '^#' docs/collaboration/serial-review-and-scope-lock.md | head -n 26"

note "$LOG04" "# 规范与检查脚本作为独立文档提交（先立规矩，再开始串行重放）。"
run "$DEMO" "$LOG04" "git add -- docs/collaboration scripts/check-scope.js"
run "$DEMO" "$LOG04" "git diff --cached --stat"
run "$DEMO" "$LOG04" 'git commit -m "docs: add serial review and scope-lock discipline after concurrent pollution incident"'
run "$DEMO" "$LOG04" 'git log -1 --format="%h %ad %an <%ae> %s" --date=iso'
DISC_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

# =====================================================================
# 05 串行重放：会话 A 通过 → 会话 B 被拒 → 会话 C 原补丁被拒并按当前 main 重做
# =====================================================================
LOG05="$EV/05-serial-replay-and-review-gates.log"
log_header "$LOG05" "05 串行重放：单写者 + 范围锁定 + 五道审查门；A 合入，B 因命名/口径冲突与删除已合入功能被拒，C 过期补丁被拒后按当前 main 重做合入"

# ---------- 会话 A ----------
note "$LOG05" "# ===== 会话 A 取得写入权（active），其余会话 waiting =====
# 应用会话 A 提案（白名单 4 个文件）。"
cp -R "$T/session-a/src/." "$DEMO/src/"
cp -R "$T/session-a/tests/." "$DEMO/tests/"

run "$DEMO" "$LOG05" "git status --short"
note "$LOG05" "# G1 范围核对：git status 的全部变更必须落在 docs/collaboration/scope-locks/session-a.md 白名单内。"
run "$DEMO" "$LOG05" "node scripts/check-scope.js docs/collaboration/scope-locks/session-a.md"
note "$LOG05" "# G2 差异审阅：只新增 longestMinutes（仅有效记录）并在报告追加「最长一次」，未改动既有字段名与口径。"
run "$DEMO" "$LOG05" "git diff --stat"
run "$DEMO" "$LOG05" "git diff -- src/stats.js src/report.js"
note "$LOG05" "# G3 全量测试 + G4 静默输出核对。"
run "$DEMO" "$LOG05" "npm test"
run "$DEMO" "$LOG05" "node src/report.js"
run "$DEMO" "$LOG05" "git diff --check"
note "$LOG05" "# G5 原子提交（只 add 白名单内文件）。"
run "$DEMO" "$LOG05" "git add -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG05" 'git commit -m "feat(stats): add longestMinutes and show it in report"'
run "$DEMO" "$LOG05" 'git log -1 --format="%h %ad %an <%ae> %s" --date=iso'
A_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"
run "$DEMO" "$LOG05" "git status --short --branch"

append_review "### 会话 A — 通过并合入（$A_SHORT）
- G1 范围核对：变更仅限 session-a.md 白名单（src/stats.js、src/report.js、tests/stats.test.js、tests/report.test.js），check-scope 退出码 0。
- G2 差异审阅：新增 longestMinutes（仅在有效记录中取最大值，无有效记录为 0），报告追加「最长一次 X 分钟」；既有字段名与口径未变。
- G3 全量测试：npm test 全部通过。
- G4 静默输出：node src/report.js 输出「最长一次 60 分钟。」，无 undefined/NaN。
- G5 原子提交：$A_SHORT feat(stats): add longestMinutes and show it in report。"
run "$DEMO" "$LOG05" "git add -- docs/collaboration/review-log.md"
run "$DEMO" "$LOG05" 'git commit -m "docs(review): record session-a approval"'

# ---------- 会话 B ----------
note "$LOG05" "# ===== 会话 B 取得写入权（active）：先通过 G1，但 G2/G4 发现它删除了已合入的 longestMinutes 与对应测试，并引入冲突命名 maxMinutes / skippedSessions =====
# 会话 B 的提案是在旧基线上生成的（整份文件覆盖）。"
cp -R "$T/session-b/src/." "$DEMO/src/"
cp -R "$T/session-b/tests/." "$DEMO/tests/"

run "$DEMO" "$LOG05" "git status --short"
run "$DEMO" "$LOG05" "node scripts/check-scope.js docs/collaboration/scope-locks/session-b.md"
note "$LOG05" "# 注意：B 自带的测试覆盖了 A 的测试，所以 npm test 呈现「假绿」——这正是必须做 G2 差异审阅的原因。"
run "$DEMO" "$LOG05" "npm test"
run "$DEMO" "$LOG05" "git diff --stat"
note "$LOG05" "# G2 发现：相对当前 HEAD，已合入的 longestMinutes 与「最长一次」输出被删除；字段命名（maxMinutes vs longestMinutes）与口径（全部原始记录 vs 仅有效记录）均与 main 冲突。"
run "$DEMO" "$LOG05" "git diff HEAD -- src/stats.js src/report.js | grep -nE '^-.*(longestMinutes|最长一次)' | head -n 12"
run "$DEMO" "$LOG05" "node src/report.js"
note "$LOG05" "# 审查结论：拒绝合入。按 R6 恢复工作区到 main 最新验证提交；原提案保留在 ai/session-b 分支并打归档标签。"
run "$DEMO" "$LOG05" "git restore --worktree -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG05" "git status --short --branch"
run "$DEMO" "$LOG05" 'git tag -a "archive/session-b-rejected" ai/session-b -m "Rejected concurrent proposal from session-b: naming/semantic conflict with merged longestMinutes and deletes existing tests"'
run "$DEMO" "$LOG05" "git tag -n"

append_review "### 会话 B — 拒绝合入（提案保留在 ai/session-b，标签 archive/session-b-rejected）
- G1 范围核对：变更路径在 session-b.md 白名单内，check-scope 退出码 0（但范围合法不等于可以合入）。
- G3 全量测试：B 自带的测试覆盖了 A 的测试，npm test 假绿；这正是不能只看测试结果的原因。
- G2 差异审阅：发现删除已合入的 longestMinutes 字段、报告「最长一次」文案及对应测试；新增 maxMinutes 对全部原始记录取最大值（与 longestMinutes 仅有效记录口径矛盾），并把 excludedSessions 改名为 skippedSessions（违反 R4 不得顺手改名）。
- G4 静默输出：node src/report.js 输出中「最长一次」消失，已合入功能回退。
- 结论：拒绝。已 git restore --worktree 恢复到 main 最新提交；提案与标签保留以便追溯。"
run "$DEMO" "$LOG05" "git add -- docs/collaboration/review-log.md"
run "$DEMO" "$LOG05" 'git commit -m "docs(review): record session-b rejection"'

# ---------- 会话 C 原补丁 ----------
note "$LOG05" "# ===== 会话 C 取得写入权（active）：其提案基于旧基线，包含 totalMinutes→total 改名。应用后先过 G1，但同样删除 A 已合入功能；按 R5 判定过期补丁不得直接合入，要求在当前 main 上重新生成。"
cp -R "$T/session-c/src/." "$DEMO/src/"
cp -R "$T/session-c/tests/." "$DEMO/tests/"

run "$DEMO" "$LOG05" "git status --short"
run "$DEMO" "$LOG05" "node scripts/check-scope.js docs/collaboration/scope-locks/session-c.md"
run "$DEMO" "$LOG05" "npm test"
run "$DEMO" "$LOG05" "git diff HEAD -- src/stats.js src/report.js | grep -nE '^-.*(longestMinutes|最长一次)' | head -n 12"
run "$DEMO" "$LOG05" "node src/report.js"
note "$LOG05" "# 审查结论：拒绝旧基线补丁，恢复工作区；按 R5 在当前 main（含 longestMinutes）上重新生成提案并重放同一范围清单。"

run "$DEMO" "$LOG05" "git restore --worktree -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG05" "git status --short --branch"

append_review "### 会话 C（旧基线原补丁）— 拒绝，要求按 R5 重做
- G1 范围核对：路径在 session-c.md 白名单内，check-scope 退出码 0。
- G3 全量测试：C 自带测试覆盖了 A 的测试，npm test 假绿。
- G2 差异审阅：相对当前 HEAD 删除了已合入的 longestMinutes 字段、报告「最长一次」文案与对应测试——属于过期补丁整文件覆盖导致的静默回退（R5）。
- G4 静默输出：node src/report.js 输出缺少「最长一次」。
- 结论：拒绝原补丁；按当前 main 重新生成后再走五道门。"
run "$DEMO" "$LOG05" "git add -- docs/collaboration/review-log.md"
run "$DEMO" "$LOG05" 'git commit -m "docs(review): record session-c old-baseline patch rejection"'

# ---------- 会话 C 重做 ----------
note "$LOG05" "# ===== 会话 C 在当前 main 上重做：把 totalMinutes 改名为 total，同时保留 longestMinutes ====="
cp -R "$T/session-c-rebased/src/." "$DEMO/src/"
cp -R "$T/session-c-rebased/tests/." "$DEMO/tests/"

run "$DEMO" "$LOG05" "git status --short"
run "$DEMO" "$LOG05" "node scripts/check-scope.js docs/collaboration/scope-locks/session-c.md"
run "$DEMO" "$LOG05" "git diff --stat"
run "$DEMO" "$LOG05" "git diff -- src/stats.js src/report.js"
run "$DEMO" "$LOG05" "npm test"
run "$DEMO" "$LOG05" "node src/report.js"
run "$DEMO" "$LOG05" "git diff --check"
run "$DEMO" "$LOG05" "git add -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$DEMO" "$LOG05" 'git commit -m "refactor(stats): rename totalMinutes to total (rebased on main)"'
run "$DEMO" "$LOG05" 'git log -1 --format="%h %ad %an <%ae> %s" --date=iso'
C_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"
run "$DEMO" "$LOG05" "git status --short --branch"

append_review "### 会话 C（在当前 main 上重做）— 通过并合入（$C_SHORT）
- G1 范围核对：4 个白名单文件，check-scope 退出码 0。
- G2 差异审阅：totalMinutes→total 在 stats/report/tests 内同步完成，已合入的 longestMinutes 与「最长一次」输出完整保留，无其他字段或口径变化。
- G3 全量测试：npm test 全部通过。
- G4 静默输出：node src/report.js 输出「总计 265 分钟……最长一次 60 分钟。」，无 undefined/NaN。
- G5 原子提交：$C_SHORT refactor(stats): rename totalMinutes to total (rebased on main)。"
run "$DEMO" "$LOG05" "git add -- docs/collaboration/review-log.md"
run "$DEMO" "$LOG05" 'git commit -m "docs(review): record session-c rebased approval"'

# =====================================================================
# 06 最终核验
# =====================================================================
LOG06="$EV/06-final-verification.log"
log_header "$LOG06" "06 最终核验：main 测试全绿、报告输出正确、历史清晰、工作区干净、规范与审查记录已入库"

run "$DEMO" "$LOG06" "npm test"
run "$DEMO" "$LOG06" "node src/report.js"
run "$DEMO" "$LOG06" "git log --oneline --graph --decorate --all"
run "$DEMO" "$LOG06" "git branch -v"
run "$DEMO" "$LOG06" "git tag -n"
run "$DEMO" "$LOG06" "git status --short --branch"
note "$LOG06" "# 纪律文件与审查记录已随仓库提交："
run "$DEMO" "$LOG06" "ls docs/collaboration docs/collaboration/scope-locks scripts"

echo "[week06] 实验完成，日志已写入 $EV（base=$BASE_SHORT, discipline=$DISC_SHORT, session-a=$A_SHORT, session-c-rebased=$C_SHORT; rejected: session-b branch=$B_BRANCH_SHORT, session-c baseline=$C_BRANCH_SHORT）"
