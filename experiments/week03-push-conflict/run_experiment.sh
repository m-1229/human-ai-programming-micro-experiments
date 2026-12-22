#!/usr/bin/env bash
# 第 3 周微实验一键复现脚本（Git Bash / Linux / macOS）
# 场景：Alice 与 Bob 各自克隆同一个共享裸仓库，同时向 main 推送不兼容修改；
#       Bob 的推送被真实拒绝（[rejected] non-fast-forward），随后按「三不原则」合并解决并普通推送。
# 运行后所有真实命令与输出写入 evidence/。不会改动课程仓库本身。
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$HERE/templates"
WORK="$HERE/work"
EV="$HERE/evidence"
SEED="$WORK/seed"
REMOTE="$WORK/shared.git"
ALICE="$WORK/alice"
BOB="$WORK/bob"

# 阻止 work/ 下未初始化 git 的目录向上发现课程仓库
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

# =====================================================================
# 01 准备：共享裸仓库 + 种子基线 + 两个独立克隆（Alice / Bob）
# =====================================================================
LOG01="$EV/01-setup-shared-remote.log"
log_header "$LOG01" "01 准备：本地裸仓库作共享远程，seed 建立基线，alice/bob 两个独立克隆扮演两人"

mkdir -p "$SEED/data" "$SEED/src" "$SEED/tests"
cp "$T/seed/.gitignore" "$T/seed/README.md" "$T/seed/package.json" "$SEED/"
cp "$T/seed/data/focus-log.json" "$SEED/data/"
cp "$T/seed/src/config.js" "$T/seed/src/stats.js" "$T/seed/src/report.js" "$SEED/src/"
cp "$T/seed/tests/stats.test.js" "$T/seed/tests/report.test.js" "$SEED/tests/"
note "$LOG01" "# 共享远程使用本地裸仓库 work/shared.git（课程规则允许本地裸仓库或 GitHub）；work/seed 放入演示项目 focus-log-calc 初始文件，README 已写入「协作三不原则」。"

run "$SEED" "$LOG01" "git init -b main"
run "$SEED" "$LOG01" 'git config user.name "Seed Maintainer"'
run "$SEED" "$LOG01" 'git config user.email "seed@example.local"'
run "$SEED" "$LOG01" "git config core.quotepath false"
run "$SEED" "$LOG01" "git config core.autocrlf false"
run "$SEED" "$LOG01" "git add -- .gitignore README.md package.json data/focus-log.json src/config.js src/stats.js src/report.js tests/stats.test.js tests/report.test.js"
run "$SEED" "$LOG01" "git diff --cached --stat"
run "$SEED" "$LOG01" "node --test --test-reporter=spec"
run "$SEED" "$LOG01" "node src/report.js"
run "$SEED" "$LOG01" 'git commit -m "chore: seed focus-log-calc baseline with collaboration rules"'
run "$SEED" "$LOG01" 'git log -1 --format="%h %an <%ae> %s"'
run "$SEED" "$LOG01" "git remote add origin ../shared.git"

run "$WORK" "$LOG01" "git init --bare -b main shared.git"
run "$SEED" "$LOG01" "git push -u origin main"
run "$WORK" "$LOG01" "git --git-dir=shared.git log --oneline --decorate main"

note "$LOG01" "# 两个独立克隆：work/alice（Alice）与 work/bob（Bob），身份分别配置为 Alice <alice@example.local>、Bob <bob@example.local>；克隆时关闭 autocrlf，保证工作区干净（避免 Windows 换行差异干扰证据）。"
run "$WORK" "$LOG01" "git clone -c core.autocrlf=false -c core.quotepath=false shared.git alice"
run "$WORK" "$LOG01" "git clone -c core.autocrlf=false -c core.quotepath=false shared.git bob"

run "$ALICE" "$LOG01" 'git config user.name "Alice"'
run "$ALICE" "$LOG01" 'git config user.email "alice@example.local"'
run "$BOB" "$LOG01" 'git config user.name "Bob"'
run "$BOB" "$LOG01" 'git config user.email "bob@example.local"'

run "$ALICE" "$LOG01" "git log --oneline --decorate -1"
run "$BOB" "$LOG01" "git log --oneline --decorate -1"
run "$ALICE" "$LOG01" "git remote -v"
run "$ALICE" "$LOG01" "git status --short --branch"
run "$BOB" "$LOG01" "git status --short --branch"
note "$LOG01" "# 基线状态：两个克隆起点相同，均指向 seed 的初始提交。"

# =====================================================================
# 02 Alice 先完成修改并推送成功
# =====================================================================
LOG02="$EV/02-alice-push.log"
log_header "$LOG02" "02 Alice：修改 src/report.js 增加标题行，测试通过后提交并推送成功"

cp "$T/alice/README.md" "$ALICE/README.md"
cp "$T/alice/src/report.js" "$ALICE/src/report.js"
cp "$T/alice/tests/report.test.js" "$ALICE/tests/report.test.js"
note "$LOG02" "# Alice 的修改：终端汇总第一行增加标题「专注时长统计」，并同步更新测试与 README 预期输出。"
run "$ALICE" "$LOG02" "git status --short"
run "$ALICE" "$LOG02" "git diff --stat"
run "$ALICE" "$LOG02" "git diff -- src/report.js"
run "$ALICE" "$LOG02" "node --test --test-reporter=spec"
run "$ALICE" "$LOG02" "node src/report.js"
run "$ALICE" "$LOG02" "git add -- README.md src/report.js tests/report.test.js"
run "$ALICE" "$LOG02" "git diff --cached --stat"
run "$ALICE" "$LOG02" 'git commit -m "feat(report): add heading line to CLI summary"'
run "$ALICE" "$LOG02" 'git log -1 --format="%h %an <%ae> %s"'
run "$ALICE" "$LOG02" "git push origin main"
run "$ALICE" "$LOG02" "git log --oneline --decorate -3"
run "$ALICE" "$LOG02" "git status --short --branch"
note "$LOG02" "# Alice 推送成功：共享 main 已前进到 Alice 的提交；Bob 的克隆尚未同步。"

# =====================================================================
# 03 Bob 独立完成不兼容修改，推送被拒（真实报错）
# =====================================================================
LOG03="$EV/03-bob-push-rejected.log"
log_header "$LOG03" "03 Bob：在同一文件同一行做不兼容修改，推送被真实拒绝（[rejected] non-fast-forward）"

cp "$T/bob/README.md" "$BOB/README.md"
cp "$T/bob/src/report.js" "$BOB/src/report.js"
cp "$T/bob/tests/report.test.js" "$BOB/tests/report.test.js"
note "$LOG03" "# Bob 的修改：把 src/report.js 的汇总行改成「显示剔除条数」，并同步更新测试与 README 预期输出；与 Alice 的标题行改动不兼容。"
run "$BOB" "$LOG03" "git status --short"
run "$BOB" "$LOG03" "git diff --stat"
run "$BOB" "$LOG03" "git diff -- src/report.js"
run "$BOB" "$LOG03" "node --test --test-reporter=spec"
run "$BOB" "$LOG03" "node src/report.js"
run "$BOB" "$LOG03" "git add -- README.md src/report.js tests/report.test.js"
run "$BOB" "$LOG03" "git diff --cached --stat"
run "$BOB" "$LOG03" 'git commit -m "feat(report): show excluded count in CLI summary"'
run "$BOB" "$LOG03" 'git log -1 --format="%h %an <%ae> %s"'
run "$BOB" "$LOG03" "git log --oneline --decorate -3"

note "$LOG03" "# Bob 在尚未 fetch 的情况下直接推送（模拟「同时推送」）。"
run "$BOB" "$LOG03" "git push origin main"

note "$LOG03" "# Bob 执行 git fetch 看到远程新提交后，再次尝试直接推送，触发 non-fast-forward。"
run "$BOB" "$LOG03" "git fetch origin"
run "$BOB" "$LOG03" "git log --oneline --graph --decorate --all"
run "$BOB" "$LOG03" "git push origin main"
note "$LOG03" "# 真实报错：! [rejected] main -> main (non-fast-forward)。按三不原则：不 --force、不覆盖 Alice 的提交、不推送未验证内容，转入普通合并解决。"

# =====================================================================
# 04 Bob 普通合并远程 main，触发真实冲突
# =====================================================================
LOG04="$EV/04-bob-merge-conflict.log"
log_header "$LOG04" "04 Bob：git merge origin/main 触发真实文件冲突（README.md、src/report.js、tests/report.test.js）"

note "$LOG04" "# 不使用 rebase、不使用 force，只用普通合并把 Alice 的提交纳入本地历史。"
run "$BOB" "$LOG04" "git merge origin/main"
run "$BOB" "$LOG04" "git status --short"
note "$LOG04" "# 冲突标记已真实写入工作区文件（此时绝不能推送，对应三不原则第 3 条）。"
run "$BOB" "$LOG04" "grep -nE '^(<<<<<<<|=======|>>>>>>>)' README.md src/report.js tests/report.test.js"
run "$BOB" "$LOG04" "grep -n -A 8 '^<<<<<<<' src/report.js"
note "$LOG04" "# 两处修改意图都合理：Alice 要在首行加标题，Bob 要显示剔除条数；需要人工合并而不是二选一覆盖。"

# =====================================================================
# 05 Bob 手工合并、验证后提交合并提交并普通推送
# =====================================================================
LOG05="$EV/05-bob-resolve-and-push.log"
log_header "$LOG05" "05 Bob：手工合并双方意图 → 清除冲突标记 → 测试通过 → 合并提交 → 普通推送成功"

cp "$T/resolved/README.md" "$BOB/README.md"
cp "$T/resolved/src/report.js" "$BOB/src/report.js"
cp "$T/resolved/tests/report.test.js" "$BOB/tests/report.test.js"
note "$LOG05" "# 合并方案：保留 Alice 的标题行，同时保留 Bob 的「剔除 N 条」；测试与 README 取双方改动的并集，未丢弃任何一方提交。"
run "$BOB" "$LOG05" "grep -nE '^(<<<<<<<|=======|>>>>>>>)' README.md src/report.js tests/report.test.js"
run "$BOB" "$LOG05" "node --test --test-reporter=spec"
run "$BOB" "$LOG05" "node src/report.js"
run "$BOB" "$LOG05" "git add -- README.md src/report.js tests/report.test.js"
run "$BOB" "$LOG05" "git status --short"
run "$BOB" "$LOG05" "git diff --cached --stat"
run "$BOB" "$LOG05" "git diff --name-only --diff-filter=U"
run "$BOB" "$LOG05" "git commit --no-edit"
run "$BOB" "$LOG05" 'git log -1 --format="%h %an <%ae> %s"'
run "$BOB" "$LOG05" "git log --oneline --graph --decorate --all"
note "$LOG05" "# 普通 git push（未加 --force / --force-with-lease）：远程 main 接受合并提交。"
run "$BOB" "$LOG05" "git push origin main"
run "$BOB" "$LOG05" "git status --short --branch"
run "$BOB" "$LOG05" "git rev-parse HEAD"
note "$LOG05" "# 结果：远程 main 同时包含 Alice 与 Bob 的提交及合并提交；历史未被改写。"

# =====================================================================
# 06 Alice 同步并做最终核验
# =====================================================================
LOG06="$EV/06-alice-sync-final.log"
log_header "$LOG06" "06 Alice：fast-forward 同步远程 main，复跑测试，核对两个克隆与远程一致"
run "$ALICE" "$LOG06" "git status --short --branch"
run "$ALICE" "$LOG06" "git pull --ff-only origin main"
run "$ALICE" "$LOG06" "git log --oneline --graph --decorate -8"
run "$ALICE" "$LOG06" "node --test --test-reporter=spec"
run "$ALICE" "$LOG06" "node src/report.js"
run "$ALICE" "$LOG06" "git status --short --branch"
note "$LOG06" "# 最终核对：Alice 克隆 HEAD、Bob 克隆 HEAD 与远程 main 指向同一个合并提交。"
run "$ALICE" "$LOG06" "git rev-parse HEAD"
run "$ALICE" "$LOG06" "git ls-remote origin refs/heads/main"
run "$BOB" "$LOG06" "git rev-parse HEAD"
run "$WORK" "$LOG06" "git --git-dir=shared.git log --oneline --graph --decorate main"
note "$LOG06" "# 全程只使用普通 push / pull --ff-only / merge，未使用任何强制推送，符合「协作三不原则」。"

echo "[week03] 实验完成，日志已写入 $EV"
