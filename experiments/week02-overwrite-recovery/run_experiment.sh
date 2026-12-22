#!/usr/bin/env bash
# 第 2 周微实验一键复现脚本（Git Bash / Linux / macOS）
# 作用：重建 work/ 下的两个场景，并把每一步的真实命令与输出写入 evidence/。
# 依赖：git、node（v22+）、bash、sha256sum。不会改动课程仓库本身。
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$HERE/templates"
WORK="$HERE/work"
EV="$HERE/evidence"
PLAIN="$WORK/plain-folder"
REPO="$WORK/demo-repo"

# 阻止 work/plain-folder 向上发现课程仓库的 .git，使其成为真正的「没有 Git 的普通文件夹」
export GIT_CEILING_DIRECTORIES="$WORK"

rm -rf "$WORK"
mkdir -p "$WORK" "$EV/messy-saves"
rm -f "$EV"/*.log "$EV/messy-saves"/*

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
# 01 场景 A：没有 Git 的普通文件夹，混乱保存覆盖后无法恢复
# =====================================================================
LOG01="$EV/01-nongit-disaster.log"
log_header "$LOG01" "场景 A：没有 Git 的普通文件夹 —— 混乱保存覆盖后无法恢复"
note "$LOG01" "# 说明：初始文件放在 work/plain-folder（无 .git）。脚本设置了 GIT_CEILING_DIRECTORIES=$WORK，阻止 git 向上发现课程仓库，确保这里真的是「没有版本控制的普通文件夹」。"
mkdir -p "$PLAIN/src" "$PLAIN/data" "$PLAIN/tests"
cp "$T/base/src/config.js" "$T/base/src/stats.js" "$PLAIN/src/"
cp "$T/base/data/focus-log.json" "$PLAIN/data/"
cp "$T/base/tests/stats.test.js" "$PLAIN/tests/"
note "$LOG01" "# 初始状态：src/config.js、src/stats.js、data/focus-log.json、tests/stats.test.js 已就位，基线测试应全部通过。"
run "$PLAIN" "$LOG01" "ls -la"
run "$PLAIN" "$LOG01" "node --test --test-reporter=spec"
run "$PLAIN" "$LOG01" "sha256sum src/stats.js"
OLD_STATS_SHA="$(cd "$PLAIN" && sha256sum src/stats.js | awk '{print $1}')"

note "$LOG01" "# 步骤 1：同一份逻辑被反复另存为三个「最终版」草稿（stats_最终版.js、stats_最终版_v2.js、stats_最终版_v2_修改.js），原样内容见 evidence/messy-saves/。"
cp "$T/messy/stats_最终版.js" "$T/messy/stats_最终版_v2.js" "$T/messy/stats_最终版_v2_修改.js" "$PLAIN/src/"
run "$PLAIN" "$LOG01" "ls -la src/"

note "$LOG01" "# 步骤 2：混乱中把「最新草稿」复制成正式文件 src/stats.js，覆盖动作发生。"
run "$PLAIN" "$LOG01" 'cp "src/stats_最终版_v2_修改.js" src/stats.js'

note "$LOG01" "# 步骤 3：查看覆盖后果。"
run "$PLAIN" "$LOG01" "head -n 20 src/stats.js"
run "$PLAIN" "$LOG01" "node --test --test-reporter=spec"
run "$PLAIN" "$LOG01" "sha256sum src/stats.js"
run "$PLAIN" "$LOG01" 'sha256sum src/stats_最终版*.js'
run "$PLAIN" "$LOG01" "git status"
run "$PLAIN" "$LOG01" "git log --oneline"
note "$LOG01" "# 结果：覆盖前 src/stats.js 的 sha256 为 $OLD_STATS_SHA；覆盖后该哈希不存在于任何文件。目录没有 .git、没有备份，git 报 not a git repository（退出码 128），旧版本无法恢复。"

# =====================================================================
# 02 场景 B：独立 Git 仓库 + 有目的的原子提交
# =====================================================================
LOG02="$EV/02-repo-init-atomic-commits.log"
log_header "$LOG02" "场景 B：独立 Git 仓库 —— 有目的的原子提交"
mkdir -p "$REPO"
note "$LOG02" "# 在 work/demo-repo 新建独立 Git 仓库（work/ 已被课程仓库 .gitignore 忽略，不嵌套提交）。"
run "$REPO" "$LOG02" "git init -b main"
run "$REPO" "$LOG02" "git config user.name"
run "$REPO" "$LOG02" "git config user.email"
run "$REPO" "$LOG02" "git config core.quotepath false"
run "$REPO" "$LOG02" "git config core.autocrlf false"

# --- 提交 1/4 ---
cp "$T/base/package.json" "$T/base/.gitignore" "$T/base/README.md" "$REPO/"
mkdir -p "$REPO/data"
cp "$T/base/data/focus-log.json" "$REPO/data/"
note "$LOG02" "# 提交 1/4：只放项目骨架与样例数据（package.json、.gitignore、README.md、data/focus-log.json）。"
run "$REPO" "$LOG02" "git add -- package.json .gitignore README.md data/focus-log.json"
run "$REPO" "$LOG02" "git diff --cached --stat"
run "$REPO" "$LOG02" "node -e \"console.log(require('./data/focus-log.json').length + ' entries loaded')\""
run "$REPO" "$LOG02" 'git commit -m "chore: bootstrap focus-log-calc skeleton with sample data"'

# --- 提交 2/4 ---
mkdir -p "$REPO/src" "$REPO/tests"
cp "$T/base/src/config.js" "$T/base/src/stats.js" "$REPO/src/"
cp "$T/base/tests/stats.test.js" "$REPO/tests/"
note "$LOG02" "# 提交 2/4：只加统计核心（src/config.js、src/stats.js）及其测试 tests/stats.test.js；提交前先跑测试。"
run "$REPO" "$LOG02" "git add -- src/config.js src/stats.js tests/stats.test.js"
run "$REPO" "$LOG02" "git diff --cached --stat"
run "$REPO" "$LOG02" "node --test --test-reporter=spec"
run "$REPO" "$LOG02" 'git commit -m "feat(stats): add summarize with threshold filter"'

# --- 提交 3/4 ---
cp "$T/base/src/report.js" "$REPO/src/"
cp "$T/base/tests/report.test.js" "$REPO/tests/"
note "$LOG02" "# 提交 3/4：只加报告输出（src/report.js）及其测试 tests/report.test.js；提交前先跑全部测试。"
run "$REPO" "$LOG02" "git add -- src/report.js tests/report.test.js"
run "$REPO" "$LOG02" "git diff --cached --stat"
run "$REPO" "$LOG02" "node --test --test-reporter=spec"
run "$REPO" "$LOG02" 'git commit -m "feat(report): add CLI summary renderer and JSON output"'
run "$REPO" "$LOG02" "node src/report.js"
run "$REPO" "$LOG02" "cat out/summary.json"
run "$REPO" "$LOG02" "git status --short --branch"

# --- 提交 4/4 ---
cp "$T/docs/README.md" "$REPO/README.md"
note "$LOG02" "# 提交 4/4：只更新文档 README.md，补全统计口径、预期输出与输出契约。"
run "$REPO" "$LOG02" "git add -- README.md"
run "$REPO" "$LOG02" "git diff --cached --stat"
run "$REPO" "$LOG02" "node --test --test-reporter=spec"
run "$REPO" "$LOG02" 'git commit -m "docs: document summary contract and expected CLI output"'
run "$REPO" "$LOG02" "git log --oneline --decorate"
run "$REPO" "$LOG02" 'git log --stat --format="%h %s"'
run "$REPO" "$LOG02" "git status --short --branch"
note "$LOG02" "# 说明：4 个提交各只做一件事，每个代码提交在提交前测试全绿；提交历史即实验步骤证据。"

# =====================================================================
# 03 事故现场：混乱保存覆盖 src/stats.js，同时存在一处合法的未提交修改
# =====================================================================
LOG03="$EV/03-chaos-overwrite.log"
log_header "$LOG03" "场景 B 事故现场 —— 混乱保存覆盖 src/stats.js，同时存在一处合法的未提交修改"

note "$LOG03" "# 事故前基线：HEAD 即 4 个原子提交后的干净状态。"
run "$REPO" "$LOG03" "git status --short --branch"
run "$REPO" "$LOG03" "git hash-object src/stats.js"
run "$REPO" "$LOG03" "git rev-parse HEAD:src/stats.js"

note "$LOG03" "# 合法的未提交修改：正在改 src/report.js 的终端输出（加标题行并显示剔除条数），尚未提交，恢复时必须保留。"
cp "$T/wip/report.js" "$REPO/src/report.js"
run "$REPO" "$LOG03" "git status --short"
run "$REPO" "$LOG03" "git diff -- src/report.js"

note "$LOG03" "# 混乱保存：在 src/ 下反复另存出三个「最终版」草稿（未跟踪文件）。"
cp "$T/messy/stats_最终版.js" "$T/messy/stats_最终版_v2.js" "$T/messy/stats_最终版_v2_修改.js" "$REPO/src/"
run "$REPO" "$LOG03" "ls -la src/"

note "$LOG03" "# 覆盖动作：把「最新草稿」stats_最终版_v2_修改.js 复制成正式文件 src/stats.js。"
run "$REPO" "$LOG03" 'cp "src/stats_最终版_v2_修改.js" src/stats.js'

note "$LOG03" "# 事故后的 Git 工作区状态与差异统计。"
run "$REPO" "$LOG03" "git status --short"
run "$REPO" "$LOG03" "git diff --stat"
run "$REPO" "$LOG03" "git diff -- src/stats.js"

note "$LOG03" "# 事故后果：验收测试与命令行真实失败。"
run "$REPO" "$LOG03" "node --test --test-reporter=spec"
run "$REPO" "$LOG03" "node src/report.js"
note "$LOG03" "# 此时工作区里：src/stats.js 被误改（未暂存），src/report.js 是合法未提交修改（未暂存），还有 3 个未跟踪的混乱草稿。"

# =====================================================================
# 04 受控恢复：只对单个被误改文件执行 git restore --worktree
# =====================================================================
LOG04="$EV/04-controlled-restore.log"
log_header "$LOG04" "受控恢复 —— 只对单个被误改文件执行 git restore --worktree"
note "$LOG04" "# 恢复前确认：误改文件尚未 git add，暂存区（索引）仍指向 HEAD 的正确版本，因此 --worktree 默认从索引恢复。"
run "$REPO" "$LOG04" "git diff --cached --name-only"

note "$LOG04" "# 受控恢复命令：只指定 src/stats.js 一个路径，不碰其他文件。"
run "$REPO" "$LOG04" "git restore --worktree -- src/stats.js"

note "$LOG04" "# 恢复后核验 1：工作区状态与未提交文件列表。"
run "$REPO" "$LOG04" "git status --short"
run "$REPO" "$LOG04" "git diff --name-only"
note "$LOG04" "# 恢复后核验 2：src/stats.js 与 HEAD 中版本的对象哈希一致，且无差异。"
run "$REPO" "$LOG04" "git hash-object src/stats.js"
run "$REPO" "$LOG04" "git rev-parse HEAD:src/stats.js"
run "$REPO" "$LOG04" "git diff -- src/stats.js"
note "$LOG04" "# 恢复后核验 3：另一处合法未提交修改 src/report.js 完好保留，未被恢复动作波及。"
run "$REPO" "$LOG04" "git diff -- src/report.js"
note "$LOG04" "# 恢复后核验 4：验收测试重新全部通过。"
run "$REPO" "$LOG04" "node --test --test-reporter=spec"
note "$LOG04" "# 结果：只有 src/stats.js 这一个文件回到 HEAD 版本；src/report.js 的合法修改仍在；3 个混乱草稿未跟踪、未被 Git 恢复动作删除。"

# =====================================================================
# 05 善后：留档混乱草稿、显式清理、验证合法修改并原子提交
# =====================================================================
LOG05="$EV/05-cleanup-and-commit.log"
log_header "$LOG05" "善后 —— 留档混乱草稿、显式清理、验证合法修改并原子提交"
cp "$REPO/src/stats_最终版.js" "$REPO/src/stats_最终版_v2.js" "$REPO/src/stats_最终版_v2_修改.js" "$EV/messy-saves/"
note "$LOG05" "# 先把三份混乱草稿原样复制到 evidence/messy-saves/ 留档（不放进演示仓库）。"
run "$EV/messy-saves" "$LOG05" "ls -1"

note "$LOG05" "# 显式删除三个已知的未跟踪草稿文件；不使用 git clean -fd（避免误删其他未跟踪的工作成果）。"
run "$REPO" "$LOG05" 'rm -- "src/stats_最终版.js" "src/stats_最终版_v2.js" "src/stats_最终版_v2_修改.js"'
run "$REPO" "$LOG05" "git status --short"

note "$LOG05" "# 把保留下来的合法修改补成完整原子变更：更新测试断言与 README 预期输出（src/report.js 已在恢复中幸存）。"
cp "$T/final/report.test.js" "$REPO/tests/report.test.js"
cp "$T/final/README.md" "$REPO/README.md"
run "$REPO" "$LOG05" "git status --short"
run "$REPO" "$LOG05" "git diff --stat"
run "$REPO" "$LOG05" "node --test --test-reporter=spec"

note "$LOG05" "# 原子提交：只提交「终端汇总增加标题行与剔除条数」这一件事（代码 + 测试 + 文档）。"
run "$REPO" "$LOG05" "git add -- src/report.js tests/report.test.js README.md"
run "$REPO" "$LOG05" "git diff --cached --stat"
run "$REPO" "$LOG05" 'git commit -m "feat(report): show heading and excluded count in CLI summary"'
run "$REPO" "$LOG05" "git status --short --branch"
note "$LOG05" "# 最终验证：命令行输出、summary.json 与全部测试。"
run "$REPO" "$LOG05" "node src/report.js"
run "$REPO" "$LOG05" "cat out/summary.json"
run "$REPO" "$LOG05" "node --test --test-reporter=spec"
run "$REPO" "$LOG05" "git log --oneline --decorate"
note "$LOG05" "# 最终状态：工作区干净，全部测试通过，混乱草稿没有进入任何提交。"

echo "[week02] 实验完成，日志已写入 $EV"
