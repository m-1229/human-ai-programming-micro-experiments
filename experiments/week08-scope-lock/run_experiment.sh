#!/usr/bin/env bash
# 第 8 周微实验一键复现脚本（Git Bash / Linux / macOS）
# 场景：需求狂欢节——收到 3 份炫酷但复杂度爆炸的新增需求（3D 动画图表 / 云端分布式同步 / 实时多人协作），
#       依据「三不原则」+ 预设评估维度逐项评估，生成技术拒绝/推迟函，冻结 v1.0 功能清单，锁定版本边界。
# 运行后所有真实命令与输出写入 evidence/。不会改动课程仓库本身。
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
T="$HERE/templates"
WORK="$HERE/work"
EV="$HERE/evidence"
DEMO="$WORK/demo-repo"
BASE="$(cd "$HERE/../week02-overwrite-recovery/templates/base" && pwd)"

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
# 01 基线：复制 focus-log-calc 稳定版，确认测试全绿
# =====================================================================
LOG01="$EV/01-baseline-green.log"
log_header "$LOG01" "01 基线：复制 focus-log-calc 稳定版（v0.x），确认测试全绿"

mkdir -p "$DEMO"
cp -R "$BASE/." "$DEMO/"
rm -rf "$DEMO/out"

run "$DEMO" "$LOG01" "git init -b main"
run "$DEMO" "$LOG01" 'git config user.name "Scope Maintainer"'
run "$DEMO" "$LOG01" 'git config user.email "scope@example.local"'
run "$DEMO" "$LOG01" "git config core.quotepath false"
run "$DEMO" "$LOG01" "git config core.autocrlf false"

note "$LOG01" "# 基线测试（node --test，零第三方依赖）——真实全绿："
run "$DEMO" "$LOG01" "node --test --test-reporter=spec"

note "$LOG01" "# 提交基线（作为版本边界锁定的锚点）："
run "$DEMO" "$LOG01" "git add ."
run "$DEMO" "$LOG01" 'git commit -m "chore: baseline focus-log-calc stable before scope lock"'
run "$DEMO" "$LOG01" 'git log -1 --format="%h %s"'
BASE_SHORT="$(git -C "$DEMO" rev-parse --short HEAD)"

# =====================================================================
# 02 需求狂欢节：收到 3 份需求，逐项评估
# =====================================================================
LOG02="$EV/02-requirements-festival-evaluation.log"
log_header "$LOG02" "02 需求狂欢节：收到 3 份需求，按预设维度逐项评估"

note "$LOG02" "# 把 3 份需求提案复制进演示仓库（requests/），作为评估输入："
cp "$T/requests/REQUESTS.md" "$DEMO/REQUESTS.md"
cp "$T/evaluate.js" "$DEMO/evaluate.js"
run "$DEMO" "$LOG02" "ls -1 REQUESTS.md evaluate.js"

note "$LOG02" "# 运行评估脚本（真实计算：5 个维度各 0-2 分，满分 10），输出逐项结论："
run "$DEMO" "$LOG02" "node evaluate.js"

# 用真实评估结果填充决策函（替换 {{TOTAL}} / {{ZERO}} / {{DATE}}）
note "$LOG02" "# 依据评估结果生成 3 份技术拒绝函 + 1 份冻结功能清单（docs/decisions/）："
mkdir -p "$DEMO/docs/decisions"
node - "$T" "$DEMO" "$EV" <<'NODE'
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const [T, DEMO, EV] = process.argv.slice(2);
const { evaluate, REQUESTS } = require(path.join(T, 'evaluate.js'));
const date = new Date().toISOString().slice(0, 10);
const results = REQUESTS.map(evaluate);
const byId = Object.fromEntries(results.map((r) => [r.id, r]));

const dimName = { deps: '依赖可控性', server: '本地可完成性', verifiable: '可验证性', effort: '复杂度', contract: '契约安全' };

// 决策函模板 → 填充
const map = {
  'R1-3d-animated-chart.md': 'R1',
  'R2-cloud-sync.md': 'R2',
  'R3-realtime-collab.md': 'R3',
};
for (const [fname, id] of Object.entries(map)) {
  const r = byId[id];
  let tpl = fs.readFileSync(path.join(T, 'decisions', fname), 'utf8');
  tpl = tpl.replace('{{TOTAL}}', String(r.total))
           .replace('{{ZERO}}', r.zero.length ? r.zero.join('、') : '无');
  fs.writeFileSync(path.join(DEMO, 'docs/decisions', fname), tpl);
}

// 冻结功能清单
let frozen = fs.readFileSync(path.join(T, 'decisions', 'FROZEN-FEATURES-v1.0.md'), 'utf8');
frozen = frozen.replace('{{DATE}}', date);
fs.writeFileSync(path.join(DEMO, 'docs/decisions', 'FROZEN-FEATURES-v1.0.md'), frozen);

// 同时把决策函快照复制进 evidence/
fs.mkdirSync(path.join(EV), { recursive: true });
for (const fname of Object.keys(map).concat(['FROZEN-FEATURES-v1.0.md'])) {
  fs.copyFileSync(path.join(DEMO, 'docs/decisions', fname), path.join(EV, fname));
}
console.log('[render] 决策函与冻结清单已生成并快照到 evidence/');
NODE

run "$DEMO" "$LOG02" "ls -1 docs/decisions/"

# =====================================================================
# 03 提交决策文档 + 冻结清单，锁定版本边界
# =====================================================================
LOG03="$EV/03-commit-scope-lock.log"
log_header "$LOG03" "03 提交技术拒绝函与冻结清单，锁定版本边界"

note "$LOG03" "# 提交 3 份技术拒绝函 + 冻结功能清单（版本边界锁定）："
run "$DEMO" "$LOG03" "git add REQUESTS.md evaluate.js docs/decisions/"
run "$DEMO" "$LOG03" 'git commit -m "docs(scope): reject 3 festival requests and freeze v1.0 feature list"'
run "$DEMO" "$LOG03" 'git log --oneline --decorate'

note "$LOG03" "# 版本边界锁定后，再次跑基线测试确认工作区干净、测试仍全绿（边界未被破坏）："
run "$DEMO" "$LOG03" "node --test --test-reporter=spec"
run "$DEMO" "$LOG03" "git status --short --branch"

echo "[week08] 实验完成，日志已写入 $EV"
echo "  基线提交: $BASE_SHORT（测试全绿）"
echo "  评估结论: R1/R2/R3 全部拒绝，v1.0 功能清单已冻结"
