#!/usr/bin/env bash
# 第 4 周微实验一键复现脚本（Git Bash / Linux / macOS）
# 场景：先提交需求与预注册评审标准到 main，再分别创建 feature/plan-a 与 feature/plan-b
#       实现同一 topTags 接口，按既定性能与清晰度指标真实测量、评审、合并胜出方案，
#       并把落选分支保留在远程并打上归档标签。
# 运行后所有真实命令与输出写入 evidence/。不会改动课程仓库本身。
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$HERE/templates"
WORK="$HERE/work"
EV="$HERE/evidence"
DEMO="$WORK/demo-repo"
REMOTE="$WORK/shared.git"
MEAS="$WORK/measurements"

# 阻止 work/ 下未初始化 git 的目录向上发现课程仓库
export GIT_CEILING_DIRECTORIES="$WORK"

rm -rf "$WORK"
mkdir -p "$WORK" "$EV" "$MEAS"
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
# 01 基线：先写需求与评审标准并提交，再初始化共享远程
# =====================================================================
LOG01="$EV/01-baseline-criteria-before-impl.log"
log_header "$LOG01" "01 基线：需求文档 + 预注册评审标准 + 共用基准/清晰度/评分脚本先提交到 main（尚无任何实现）"

mkdir -p "$DEMO"
cp -R "$T/baseline/." "$DEMO/"
note "$LOG01" "# 基线从模板复制：演示项目 focus-log-calc 已有统计与报告代码；本轮新增需求文档、预注册评审标准、共用基准/清晰度/评分脚本，以及先行的契约测试 tests/rank.contract.test.js；此时还没有 src/rank.js。"

run "$DEMO" "$LOG01" "git init -b main"
run "$DEMO" "$LOG01" 'git config user.name "Seed Maintainer"'
run "$DEMO" "$LOG01" 'git config user.email "seed@example.local"'
run "$DEMO" "$LOG01" "git config core.quotepath false"
run "$DEMO" "$LOG01" "git config core.autocrlf false"
run "$DEMO" "$LOG01" "git status --short"

note "$LOG01" "# 只运行既有功能的回归测试，确认基线功能正常（8/8 通过）。"
run "$DEMO" "$LOG01" "node --test --test-reporter=spec tests/stats.test.js tests/report.test.js"
note "$LOG01" "# 先行契约测试在基线上真实失败（缺少 src/rank.js），证明契约与标准先于实现存在（红基线）。"
run "$DEMO" "$LOG01" "node --test --test-reporter=spec tests/rank.contract.test.js"

note "$LOG01" "# 预注册评审标准关键内容（权重、性能协议、清晰度分档、落选处置）在提交前已写入文件："
run "$DEMO" "$LOG01" "sed -n '1,24p' docs/reviews/plan-review-criteria.md"

run "$DEMO" "$LOG01" "git add -- .gitignore README.md package.json data/focus-log.json src/config.js src/stats.js src/report.js tests/stats.test.js tests/report.test.js tests/rank.contract.test.js docs/requirements/top-tags.md docs/reviews/plan-review-criteria.md scripts/bench-rank.js scripts/clarity-metrics.js scripts/review-score.js"
run "$DEMO" "$LOG01" "git diff --cached --stat"
run "$DEMO" "$LOG01" 'git commit -m "chore: seed top-tags requirement and pre-registered review criteria"'
run "$DEMO" "$LOG01" 'git log -1 --format="%h %ad %an <%ae> %s" --date=iso'
run "$DEMO" "$LOG01" "git show --stat --oneline --format=short HEAD | head -n 25"
BASE_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

run "$WORK" "$LOG01" "git init --bare -b main shared.git"
run "$DEMO" "$LOG01" "git remote add origin ../shared.git"
run "$DEMO" "$LOG01" "git push -u origin main"
run "$WORK" "$LOG01" "git --git-dir=shared.git log --oneline --decorate main"
note "$LOG01" "# 基线提交 $BASE_SHORT 已推送；自此评审标准冻结，下面才创建两条实现分支。"

# =====================================================================
# 02 分支 feature/plan-a：清晰优先实现
# =====================================================================
LOG02="$EV/02-branch-plan-a.log"
log_header "$LOG02" "02 分支 feature/plan-a：清晰优先——Map 汇总全部标签 → 整体排序 → 截取前 limit 名"

run "$DEMO" "$LOG02" "git switch -c feature/plan-a"
cp "$T/plan-a/src/rank.js" "$DEMO/src/rank.js"
run "$DEMO" "$LOG02" "git status --short"
run "$DEMO" "$LOG02" "node --test --test-reporter=spec"
run "$DEMO" "$LOG02" "node scripts/clarity-metrics.js src/rank.js"
run "$DEMO" "$LOG02" "node -e \"const { topTags } = require('./src/rank'); console.log(JSON.stringify(topTags(require('./data/focus-log.json'))))\""
run "$DEMO" "$LOG02" "git add -- src/rank.js"
run "$DEMO" "$LOG02" "git diff --cached --stat"
run "$DEMO" "$LOG02" 'git commit -m "feat(rank): implement topTags with aggregate-then-sort (plan-a)"'
run "$DEMO" "$LOG02" 'git log -1 --format="%h %an <%ae> %s"'
run "$DEMO" "$LOG02" "git push -u origin feature/plan-a"
run "$DEMO" "$LOG02" "git status --short --branch"

# =====================================================================
# 03 分支 feature/plan-b：性能优先实现
# =====================================================================
LOG03="$EV/03-branch-plan-b.log"
log_header "$LOG03" "03 分支 feature/plan-b：性能优先——Map 汇总后只用有界有序数组维护前 limit 名，避免全量排序"

run "$DEMO" "$LOG03" "git switch main"
run "$DEMO" "$LOG03" "git switch -c feature/plan-b"
cp "$T/plan-b/src/rank.js" "$DEMO/src/rank.js"
run "$DEMO" "$LOG03" "git status --short"
run "$DEMO" "$LOG03" "node --test --test-reporter=spec"
run "$DEMO" "$LOG03" "node scripts/clarity-metrics.js src/rank.js"
run "$DEMO" "$LOG03" "node -e \"const { topTags } = require('./src/rank'); console.log(JSON.stringify(topTags(require('./data/focus-log.json'))))\""
run "$DEMO" "$LOG03" "git add -- src/rank.js"
run "$DEMO" "$LOG03" "git diff --cached --stat"
run "$DEMO" "$LOG03" 'git commit -m "perf(rank): implement topTags with bounded top-k insertion (plan-b)"'
run "$DEMO" "$LOG03" 'git log -1 --format="%h %an <%ae> %s"'
run "$DEMO" "$LOG03" "git push -u origin feature/plan-b"
run "$DEMO" "$LOG03" "git status --short --branch"
run "$DEMO" "$LOG03" "git log --oneline --graph --decorate --all"

# =====================================================================
# 04 真实测量 plan-a（清晰度指标 + 性能基准）
# =====================================================================
LOG04="$EV/04-measure-plan-a.log"
log_header "$LOG04" "04 测量 feature/plan-a：清晰度指标（词法统计）+ 性能基准（stress 主评分 / typical 参考）"

run "$DEMO" "$LOG04" "git switch feature/plan-a"
run "$DEMO" "$LOG04" "git rev-parse HEAD"
run "$DEMO" "$LOG04" "node --test --test-reporter=spec"
note "$LOG04" "# 清晰度指标（仅统计 src/rank.js，结果写入 JSON 供 review-score.js 计算）："
run "$DEMO" "$LOG04" "node scripts/clarity-metrics.js src/rank.js --out ../measurements/plan-a-clarity.json"
note "$LOG04" "# 主评分负载 stress：200,000 条记录 / 60,000 个标签 / limit=5，预热 3 次，计时 15 次，共 3 轮。"
run "$DEMO" "$LOG04" "node scripts/bench-rank.js --profile stress --label plan-a --out ../measurements/plan-a-bench.json"
note "$LOG04" "# 参考负载 typical：仓库样例 data/focus-log.json（10 条）/ limit=3，仅作参考不计分。"
run "$DEMO" "$LOG04" "node scripts/bench-rank.js --profile typical --label plan-a --out ../measurements/plan-a-typical.json"

# =====================================================================
# 05 真实测量 plan-b
# =====================================================================
LOG05="$EV/05-measure-plan-b.log"
log_header "$LOG05" "05 测量 feature/plan-b：同一脚本、同一机器顺序测量"

run "$DEMO" "$LOG05" "git switch feature/plan-b"
run "$DEMO" "$LOG05" "git rev-parse HEAD"
run "$DEMO" "$LOG05" "node --test --test-reporter=spec"
run "$DEMO" "$LOG05" "node scripts/clarity-metrics.js src/rank.js --out ../measurements/plan-b-clarity.json"
note "$LOG05" "# 主评分负载 stress（与 plan-a 完全相同的种子、规模、轮次与脚本）："
run "$DEMO" "$LOG05" "node scripts/bench-rank.js --profile stress --label plan-b --out ../measurements/plan-b-bench.json"
note "$LOG05" "# 参考负载 typical（仅作参考不计分）："
run "$DEMO" "$LOG05" "node scripts/bench-rank.js --profile typical --label plan-b --out ../measurements/plan-b-typical.json"

# =====================================================================
# 06 按预注册规则评审、合并胜出方案、归档落选分支并推送
# =====================================================================
LOG06="$EV/06-review-merge-archive.log"
log_header "$LOG06" "06 评审与取舍：按预注册公式计分 → --no-ff 合并胜出方案 → 落选分支归档保留 → 推送并核验"

run "$DEMO" "$LOG06" "git switch main"
note "$LOG06" "# 人工可读性核对（3 项清单）：plan-a 与 plan-b 均满足 3 项——导出函数与关键不变量有注释；命名达意且无重复/死代码；控制流程自上而下可读——各得 2 分。"
run "$DEMO" "$LOG06" "node scripts/review-score.js --a-bench ../measurements/plan-a-bench.json --b-bench ../measurements/plan-b-bench.json --a-clarity ../measurements/plan-a-clarity.json --b-clarity ../measurements/plan-b-clarity.json --a-readable 2 --b-readable 2 --out ../measurements/review-score.json"

WINNER="$(node -e "console.log(require(process.argv[1]).winner)" "$MEAS/review-score.json")"
LOSER="$(node -e "console.log(require(process.argv[1]).loser)" "$MEAS/review-score.json")"
note "$LOG06" "# 解析评审结果：胜出方案 = $WINNER，落选方案 = $LOSER。"

run "$DEMO" "$LOG06" "git merge --no-ff feature/$WINNER -m \"merge: adopt $WINNER for topTags after pre-registered review\""
run "$DEMO" "$LOG06" 'git log -1 --format="%h %an <%ae> %s"'
MERGE_FULL="$(git -C "$DEMO" rev-parse HEAD)"
MERGE_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"
LOSER_FULL="$(git -C "$DEMO" rev-parse "feature/$LOSER")"
LOSER_SHORT="$(git -C "$DEMO" rev-parse --short "feature/$LOSER")"
note "$LOG06" "# 合并提交 $MERGE_SHORT；落选分支 feature/$LOSER 提交 $LOSER_SHORT 原样保留，打归档标签固定指向。"

run "$DEMO" "$LOG06" "git tag -a \"archive/$LOSER-rejected\" \"$LOSER_FULL\" -m \"Archived losing plan $LOSER: kept for reference, not merged into main\""

note "$LOG06" "# 生成并提交决策记录 docs/reviews/top-tags-decision.md（写入真实测量值、胜出/落选处置与复活条件）。"
node "$T/decision/render_decision.js" --measure-dir "$MEAS" --winner "$WINNER" --loser "$LOSER" --merge-short "$MERGE_SHORT" --merge-full "$MERGE_FULL" --loser-short "$LOSER_SHORT" --loser-full "$LOSER_FULL" --criteria-short "$BASE_SHORT" --date "$(date '+%Y-%m-%d')" --out "$DEMO/docs/reviews/top-tags-decision.md" >> "$LOG06" 2>&1
cp "$DEMO/docs/reviews/top-tags-decision.md" "$EV/07-top-tags-decision.md"
run "$DEMO" "$LOG06" "git add -- docs/reviews/top-tags-decision.md"
run "$DEMO" "$LOG06" 'git commit -m "docs(review): record top-tags plan review decision"'

note "$LOG06" "# 合并后核验：全部测试通过、CLI 回归正常、分支/标签/历史状态清晰。"
run "$DEMO" "$LOG06" "node --test --test-reporter=spec"
run "$DEMO" "$LOG06" "node -e \"const { topTags } = require('./src/rank'); console.log(JSON.stringify(topTags(require('./data/focus-log.json'))))\""
run "$DEMO" "$LOG06" "node src/report.js"
run "$DEMO" "$LOG06" "git log --oneline --graph --decorate --all"
run "$DEMO" "$LOG06" "git branch -v"
run "$DEMO" "$LOG06" "git branch --merged main"
run "$DEMO" "$LOG06" "git branch --no-merged main"
run "$DEMO" "$LOG06" "git tag -n"
run "$DEMO" "$LOG06" "git status --short --branch"

note "$LOG06" "# 普通推送 main 与落选归档标签（不使用任何强制推送），并核验远程引用：两条 feature 分支与归档标签都保留在共享远程。"
run "$DEMO" "$LOG06" "git push origin main"
run "$DEMO" "$LOG06" "git push origin \"archive/$LOSER-rejected\""
run "$DEMO" "$LOG06" "git ls-remote origin"
run "$DEMO" "$LOG06" "git status --short --branch"

echo "[week04] 实验完成，日志已写入 $EV（winner=$WINNER, loser=$LOSER）"
