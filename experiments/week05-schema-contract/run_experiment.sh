#!/usr/bin/env bash
# 第 5 周微实验一键复现脚本（Git Bash / Linux / macOS）
# 场景：两个由 AI 独立生成的模块（采集端 A / 统计端 B）在字段命名与时间戳格式上
#       静默不一致，联调真实抛出 TypeError；再先定义严格的 JSON Schema 契约与
#       契约测试（红），然后修正两个模块并让两端在边界校验（绿），最后验证
#       旧结构会被明确拒绝并记录演示仓库的原子提交历史。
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
    printf '# 环境：%s；Node %s；npm %s；%s\n' "$(uname -srm)" "$(node --version)" "$(npm --version)" "$(git --version)"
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
# 01 基线：两个独立 AI 模块各自单元测试全绿，联调真实崩溃
# =====================================================================
LOG01="$EV/01-silent-inconsistency-crash.log"
log_header "$LOG01" "01 基线：两个独立 AI 生成的模块各自自测通过（静默），首次联调抛出真实 TypeError"

mkdir -p "$DEMO"
cp -R "$T/baseline/." "$DEMO/"
note "$LOG01" "# 演示仓库 focus-log-calc 新增两个由 AI 分别独立生成的模块：src/ingest/collector.js（模块 A，采集端，输出 userId / occurredAt 带 +08:00 偏移）与 src/analytics/aggregator.js（模块 B，统计端，假设输入 user_id / occurred_at Unix 秒）。两者各自带有与自身假设一致的单元测试夹具，此前从未在同一份数据上联调。"

run "$DEMO" "$LOG01" "git init -b main"
run "$DEMO" "$LOG01" 'git config user.name "Seed Maintainer"'
run "$DEMO" "$LOG01" 'git config user.email "seed@example.local"'
run "$DEMO" "$LOG01" "git config core.quotepath false"
run "$DEMO" "$LOG01" "git config core.autocrlf false"
run "$DEMO" "$LOG01" "git status --short"

run "$DEMO" "$LOG01" "git add -- .gitignore README.md package.json data/pings.json src/ingest/collector.js src/analytics/aggregator.js src/integrate.js tests/collector.test.js tests/aggregator.test.js"
run "$DEMO" "$LOG01" "git diff --cached --stat"
run "$DEMO" "$LOG01" 'git commit -m "chore: add independently AI-generated collector and aggregator modules"'
run "$DEMO" "$LOG01" 'git log -1 --format="%h %ad %an <%ae> %s" --date=iso'
BASE_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

note "$LOG01" "# 各模块自己的单元测试全部通过（8/8）——模块内自测无法发现跨模块的字段命名与时间戳假设不一致。"
run "$DEMO" "$LOG01" "npm test"

note "$LOG01" "# 查看模块 A 实际产出的第一条事件：字段是 userId / occurredAt（camelCase + 带 +08:00 偏移的字符串）。"
run "$DEMO" "$LOG01" "node -e \"const { collect } = require('./src/ingest/collector'); console.log(JSON.stringify(collect(require('./data/pings.json'))[0], null, 2))\""

note "$LOG01" "# 查看模块 B 的源码假设：期望 user_id（snake_case）与 occurred_at（Unix 秒数字）。"
run "$DEMO" "$LOG01" "sed -n '1,28p' src/analytics/aggregator.js"

note "$LOG01" "# 首次联调（采集端输出直接交给统计端）：真实崩溃。"
run "$DEMO" "$LOG01" "node src/integrate.js"

# =====================================================================
# 02 先定义严格 JSON Schema 契约与契约测试（此时模块未改，测试真实失败）
# =====================================================================
LOG02="$EV/02-schema-contract-first-red.log"
log_header "$LOG02" "02 先写契约：引入严格 JSON Schema（draft 2020-12，additionalProperties:false）与校验器、契约测试；模块未改，契约测试真实失败（红）"

mkdir -p "$DEMO/docs/contracts" "$DEMO/src/contracts" "$DEMO/scripts"
cp "$T/contract/docs/contracts/activity-event.schema.json" "$DEMO/docs/contracts/activity-event.schema.json"
cp "$T/contract/docs/contracts/README.md" "$DEMO/docs/contracts/README.md"
cp "$T/contract/src/contracts/activity-event.js" "$DEMO/src/contracts/activity-event.js"
cp "$T/contract/tests/contract.test.js" "$DEMO/tests/contract.test.js"
cp "$T/fixed/tests/integration.test.js" "$DEMO/tests/integration.test.js"
cp "$T/contract/scripts/check-legacy-payloads.js" "$DEMO/scripts/check-legacy-payloads.js"
cp "$T/contract/package.json" "$DEMO/package.json"

note "$LOG02" "# 契约文件（唯一事实来源）关键内容：字段名统一 snake_case、occurred_at 必须是 UTC 秒精度以 Z 结尾、禁止任何未声明字段。"
run "$DEMO" "$LOG02" "sed -n '1,28p' docs/contracts/activity-event.schema.json"

note "$LOG02" "# 安装契约校验所需的两个库（版本在 package.json 中精确锁定，并提交 package-lock.json）。"
run "$DEMO" "$LOG02" "npm install --no-audit --no-fund"
run "$DEMO" "$LOG02" "node -e \"console.log('ajv=' + require('ajv/package.json').version + ' ajv-formats=' + require('ajv-formats/package.json').version)\""

note "$LOG02" "# 契约测试与联调测试先于修复存在：此时两个模块还是旧实现，18 条测试中有 4 条真实失败（2 条契约测试 + 2 条联调测试），其余 14 条通过（含 8 条原有单元测试），红基线成立。"
run "$DEMO" "$LOG02" "npm test"

run "$DEMO" "$LOG02" "git status --short"
run "$DEMO" "$LOG02" "git add -- docs/contracts/README.md docs/contracts/activity-event.schema.json src/contracts/activity-event.js tests/contract.test.js tests/integration.test.js scripts/check-legacy-payloads.js package.json package-lock.json"
run "$DEMO" "$LOG02" "git diff --cached --stat"
run "$DEMO" "$LOG02" 'git commit -m "feat(contract): define strict ActivityEvent JSON Schema and validator"'
run "$DEMO" "$LOG02" 'git log -1 --format="%h %ad %an <%ae> %s" --date=iso'
CONTRACT_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

# =====================================================================
# 03 按契约修正两个模块并让两端边界校验，测试转绿，联调跑通
# =====================================================================
LOG03="$EV/03-conform-modules-green.log"
log_header "$LOG03" "03 按契约修正两个模块：采集端输出 UTC Z + snake_case 并在出口校验；统计端入口校验后按 UTC 日汇总；测试全绿、联调跑通"

cp "$T/fixed/src/ingest/collector.js" "$DEMO/src/ingest/collector.js"
cp "$T/fixed/src/analytics/aggregator.js" "$DEMO/src/analytics/aggregator.js"
cp "$T/fixed/tests/collector.test.js" "$DEMO/tests/collector.test.js"
cp "$T/fixed/tests/aggregator.test.js" "$DEMO/tests/aggregator.test.js"
cp "$T/fixed/README.md" "$DEMO/README.md"

run "$DEMO" "$LOG03" "git status --short"
note "$LOG03" "# 修复后的完整测试套件：单元测试 + 契约测试 + 联调测试全部通过。"
run "$DEMO" "$LOG03" "npm test"

note "$LOG03" "# 联调重新执行：采集端输出直接交给统计端，成功输出按用户与 UTC 日期汇总的结果。"
run "$DEMO" "$LOG03" "node src/integrate.js"
run "$DEMO" "$LOG03" "cat out/activity-summary.json"

note "$LOG03" "# 核对采集端实际产出的第一条事件已符合契约（user_id / occurred_at 为 UTC Z）。"
run "$DEMO" "$LOG03" "node -e \"const { collect } = require('./src/ingest/collector'); console.log(JSON.stringify(collect(require('./data/pings.json'))[0]))\""

run "$DEMO" "$LOG03" "git add -- README.md src/ingest/collector.js src/analytics/aggregator.js tests/collector.test.js tests/aggregator.test.js"
run "$DEMO" "$LOG03" "git diff --cached --stat"
run "$DEMO" "$LOG03" 'git commit -m "fix(ingest,analytics): conform both modules to ActivityEvent contract"'
run "$DEMO" "$LOG03" 'git log -1 --format="%h %ad %an <%ae> %s" --date=iso'
FIX_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

# =====================================================================
# 04 反向验证旧结构被明确拒绝，并记录演示仓库原子提交历史
# =====================================================================
LOG04="$EV/04-negative-guard-and-history.log"
log_header "$LOG04" "04 反向验证与提交历史：旧 camelCase / Unix 秒 / +08:00 偏移 / 多余字段全部被契约明确拒绝；复核原子提交"

note "$LOG04" "# 用契约校验器逐条检查 5 类旧结构/非法结构，全部应被拒绝，并打印具体字段级错误。"
run "$DEMO" "$LOG04" "npm run contract:probe"

note "$LOG04" "# 完整测试套件最终复核。"
run "$DEMO" "$LOG04" "npm test"

run "$DEMO" "$LOG04" "git log --oneline --decorate"
run "$DEMO" "$LOG04" "git log --stat --oneline -3"
run "$DEMO" "$LOG04" "git status --short --branch"

echo "[week05] 实验完成，日志已写入 $EV（baseline=$BASE_SHORT, contract=$CONTRACT_SHORT, fix=$FIX_SHORT）"
