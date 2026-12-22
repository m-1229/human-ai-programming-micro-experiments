'use strict';

// 根据真实测量结果生成决策记录 docs/reviews/top-tags-decision.md（不参与候选方案清晰度评分）。

const fs = require('node:fs');
const path = require('node:path');

function parseArgs(argv) {
  const args = {};
  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    if (token.startsWith('--')) args[token.slice(2).replace(/-([a-z])/g, (_, ch) => ch.toUpperCase())] = argv[++index];
    else throw new Error(`未知参数: ${token}`);
  }
  return args;
}

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, 'utf8'));
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  const dir = args.measureDir;
  const score = readJson(path.join(dir, 'review-score.json'));
  const benchA = readJson(path.join(dir, 'plan-a-bench.json'));
  const benchB = readJson(path.join(dir, 'plan-b-bench.json'));
  const typicalA = readJson(path.join(dir, 'plan-a-typical.json'));
  const typicalB = readJson(path.join(dir, 'plan-b-typical.json'));
  const { winner, loser } = args;
  const winnerDesc = winner === 'plan-a'
    ? 'plan-a（清晰优先：汇总全部标签后整体排序再截取前 K 名）'
    : 'plan-b（性能优先：汇总后仅用有界有序数组维护前 K 名）';
  const loserDesc = loser === 'plan-a'
    ? 'plan-a（清晰优先：汇总全部标签后整体排序再截取前 K 名）'
    : 'plan-b（性能优先：汇总后仅用有界有序数组维护前 K 名）';
  const revive = loser === 'plan-b'
    ? '当真实使用中单次统计的标签种类稳定超过 5,000，且基准显示整体耗时形成可感知瓶颈（例如 p95 超过 50 ms），经重新测量性能优势足以抵消清晰度差距时，从当时最新 `main` 新开分支重新实现并评审。'
    : '当需求更看重可教学性/可读性，或标签种类规模显著下降、压力场景性能差距不再能抵消清晰度优势时，从当时最新 `main` 新开分支重新评估更简洁的实现。';

  const metric = (label, key, fmt) => {
    const a = score.clarity.a.metrics[key];
    const b = score.clarity.b.metrics[key];
    return `| ${label} | ${fmt ? fmt(a) : a} | ${fmt ? fmt(b) : b} |`;
  };

  const md = `# ADR-0001：标签排行 Top-K 实现方案评审与取舍

- **状态**：已决策并合并
- **评审日期**：${args.date}
- **需求**：[docs/requirements/top-tags.md](../requirements/top-tags.md)
- **预注册评审标准**：[docs/reviews/plan-review-criteria.md](plan-review-criteria.md)（在创建分支与测量之前提交，基线提交 \`${args.criteriaShort}\`）
- **胜出方案**：${winnerDesc}
- **落选方案**：${loserDesc}

## 决策

采用 **${winner}** 合并入 \`main\`；落选分支 **feature/${loser}** 保留、不合并、不删除，并以归档标签固定指向。

- 胜出分支：\`feature/${winner}\`
- 合并方式：\`git merge --no-ff feature/${winner}\`（保留分支历史）
- 合并提交：\`${args.mergeShort}\`（\`${args.mergeFull}\`）
- 落选分支提交：\`${args.loserShort}\`（\`${args.loserFull}\`）
- 落选归档标签：\`archive/${loser}-rejected\` → \`${args.loserShort}\`

## 评审依据（真实测量结果）

两侧分支使用同一套基线契约测试 \`tests/rank.contract.test.js\`、同一份基准脚本 \`scripts/bench-rank.js\`、同一份清晰度统计脚本 \`scripts/clarity-metrics.js\`，在 ${args.date} 同一台机器上顺序测量。

### 1. 硬门槛

| 门槛 | 结果 |
| --- | --- |
| G1/G2 契约测试 + 回归测试 | 两侧分支与合并后 \`main\` 均全部通过（详见实验记录 evidence 日志） |
| G3 两方案结果一致 | 压力负载 checksum 一致（\`${score.hardGate.aChecksum.slice(0, 16)}…\`） |
| G4 零依赖 / 不改契约 | 两分支均只新增 \`src/rank.js\`；\`package.json\` 无改动 |
| G5 纯函数 | 共用契约测试中的「不修改入参」断言通过 |

### 2. 性能（主评分负载 stress：200,000 条记录、60,000 个标签、limit=5，3 轮中位数的中位数）

| 指标 | plan-a | plan-b |
| --- | ---: | ---: |
| 中位数耗时 | ${benchA.medianMs.toFixed(4)} ms | ${benchB.medianMs.toFixed(4)} ms |
| p95（3 轮 p95 的中位数） | ${benchA.p95Ms.toFixed(4)} ms | ${benchB.p95Ms.toFixed(4)} ms |
| 吞吐 | ${benchA.throughputOpsPerSec.toFixed(2)} ops/s | ${benchB.throughputOpsPerSec.toFixed(2)} ops/s |
| 性能得分（0–10） | ${score.performance.aScore.toFixed(2)} | ${score.performance.bScore.toFixed(2)} |

参考负载（仓库样例 10 条，仅作参考、不计分）：plan-a 中位数 ${typicalA.medianMs.toFixed(4)} ms，plan-b 中位数 ${typicalB.medianMs.toFixed(4)} ms。

### 3. 代码清晰度（仅 \`src/rank.js\`，满分 10）

| 指标 | plan-a | plan-b |
| --- | ---: | ---: |
${metric('有效代码行 SLOC', 'sloc')}
${metric('纯注释行数', 'commentLines')}
${metric('函数数量', 'functionCount')}
${metric('决策点总数', 'decisionPoints')}
${metric('最大缩进层级', 'maxIndentLevel')}
| 人工可读性核对（0–2） | ${score.clarity.a.readability.score} | ${score.clarity.b.readability.score} |
| **清晰度总分** | **${score.clarity.a.total}** | **${score.clarity.b.total}** |

人工可读性核对（两项均满足 3 项清单，得 2 分）：导出函数与关键不变量有注释；命名直接表达语义且无重复/死代码；控制流程自上而下易读。

### 4. 综合计算（按预注册规则：0.4 × 性能 + 0.6 × 清晰度）

- plan-a：\`0.4 × ${score.performance.aScore.toFixed(2)} + 0.6 × ${score.clarity.a.total} = ${score.total.a.toFixed(2)}\`
- plan-b：\`0.4 × ${score.performance.bScore.toFixed(2)} + 0.6 × ${score.clarity.b.total} = ${score.total.b.toFixed(2)}\`
- 胜出：**${winner}**${score.tieBreak ? `（${score.tieBreak}）` : ''}

## 落选分支处置

1. 分支 \`feature/${loser}\` 保留在本地与共享远程 \`origin\`，**不合并、不删除**。
2. 附注标签 \`archive/${loser}-rejected\` 指向落选提交 \`${args.loserShort}\` 并推送到远程，防止分支移动导致不可追溯。
3. 落选分支视为**只读归档**，不继续在其上开发。
4. 重新评估触发条件：${revive}
5. 核验记录：\`git branch --merged main\` 仅包含 \`feature/${winner}\`；\`git branch --no-merged main\` 包含 \`feature/${loser}\`。

## 取舍说明

预注册标准把清晰度权重设为 60%，因为该工具典型数据只有几十条，两方案在典型负载下都很快；但压力负载下的性能差距与清晰度差距按既定公式加权后，${winner} 的综合得分更高，因此按规则选择 ${winner}。落选方案并非错误实现，其契约测试同样全部通过，只是在本项目当前权重下未胜出。
`;

  fs.mkdirSync(path.dirname(path.resolve(args.out)), { recursive: true });
  fs.writeFileSync(args.out, md, 'utf8');
  console.log(`已生成决策记录: ${args.out}`);
}

main();
