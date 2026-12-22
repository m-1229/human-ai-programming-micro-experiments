#!/usr/bin/env node
'use strict';

// 按预注册标准 docs/reviews/plan-review-criteria.md 计算两方案得分并给出胜出方案。
// 标准在测量前已冻结，本脚本只负责执行既定公式，不包含任何可调参数。

const fs = require('node:fs');
const path = require('node:path');

const WEIGHT_PERF = 0.4;
const WEIGHT_CLARITY = 0.6;

function parseArgs(argv) {
  const args = {};
  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    if (token === '--help' || token === '-h') args.help = true;
    else if (token.startsWith('--')) args[token.slice(2).replace(/-([a-z])/g, (_, ch) => ch.toUpperCase())] = argv[++index];
    else throw new Error(`未知参数: ${token}`);
  }
  return args;
}

function readJson(filePath) {
  return JSON.parse(fs.readFileSync(filePath, 'utf8'));
}

function round2(value) {
  return Math.round(value * 100) / 100;
}

function scoreClarity(clarity, readable) {
  const readableScore = Number(readable);
  if (![0, 1, 2].includes(readableScore)) throw new Error('人工可读性得分必须为 0、1 或 2');
  const indentScore = clarity.maxIndentLevel <= 3 ? 3 : clarity.maxIndentLevel === 4 ? 2 : clarity.maxIndentLevel === 5 ? 1 : 0;
  const decisionScore = clarity.decisionPoints <= 8 ? 3 : clarity.decisionPoints <= 12 ? 2 : clarity.decisionPoints <= 18 ? 1 : 0;
  const slocScore = clarity.sloc <= 35 ? 2 : clarity.sloc <= 55 ? 1 : 0;
  return {
    indent: { value: clarity.maxIndentLevel, score: indentScore, max: 3 },
    decisions: { value: clarity.decisionPoints, score: decisionScore, max: 3 },
    sloc: { value: clarity.sloc, score: slocScore, max: 2 },
    readability: { value: readableScore, score: readableScore, max: 2 },
    total: indentScore + decisionScore + slocScore + readableScore,
  };
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.help) {
    console.log('用法: node scripts/review-score.js --a-bench <json> --b-bench <json> --a-clarity <json> --b-clarity <json> --a-readable <0|1|2> --b-readable <0|1|2> [--out <json>]');
    return;
  }
  const required = ['aBench', 'bBench', 'aClarity', 'bClarity', 'aReadable', 'bReadable'];
  for (const key of required) {
    if (args[key] === undefined) throw new Error(`缺少参数: --${key.replace(/[A-Z]/g, (ch) => `-${ch.toLowerCase()}`)}`);
  }
  const aBench = readJson(args.aBench);
  const bBench = readJson(args.bBench);
  const aClarityRaw = readJson(args.aClarity);
  const bClarityRaw = readJson(args.bClarity);
  if (aBench.profile !== 'stress' || bBench.profile !== 'stress') throw new Error('评分只接受 stress 负载结果');

  const checksumMatch = aBench.checksum === bBench.checksum;
  const aMs = aBench.medianMs;
  const bMs = bBench.medianMs;
  const fasterMs = Math.min(aMs, bMs);
  const perfA = round2(10 * fasterMs / aMs);
  const perfB = round2(10 * fasterMs / bMs);
  const clarityA = scoreClarity(aClarityRaw, args.aReadable);
  const clarityB = scoreClarity(bClarityRaw, args.bReadable);
  const totalA = round2(WEIGHT_PERF * perfA + WEIGHT_CLARITY * clarityA.total);
  const totalB = round2(WEIGHT_PERF * perfB + WEIGHT_CLARITY * clarityB.total);

  let winner = null;
  let tieBreak = '';
  if (totalA !== totalB) winner = totalA > totalB ? 'plan-a' : 'plan-b';
  else if (clarityA.total !== clarityB.total) {
    winner = clarityA.total > clarityB.total ? 'plan-a' : 'plan-b';
    tieBreak = '综合得分相同，按清晰度得分决出';
  } else if (aBench.p95Ms !== bBench.p95Ms) {
    winner = aBench.p95Ms < bBench.p95Ms ? 'plan-a' : 'plan-b';
    tieBreak = '综合与清晰度相同，按 p95 更低者决出';
  } else {
    winner = 'plan-a';
    tieBreak = '仍相同，按规则保留清晰优先方案 plan-a';
  }
  if (!checksumMatch) {
    throw new Error(`硬门槛 G3 未通过：两方案结果校验和不一致（A=${aBench.checksum} B=${bBench.checksum}）`);
  }

  const result = {
    criteria: 'docs/reviews/plan-review-criteria.md',
    weights: { performance: WEIGHT_PERF, clarity: WEIGHT_CLARITY },
    hardGate: { checksumMatch, aChecksum: aBench.checksum, bChecksum: bBench.checksum },
    performance: {
      aMedianMs: aMs, bMedianMs: bMs,
      aP95Ms: aBench.p95Ms, bP95Ms: bBench.p95Ms,
      aScore: perfA, bScore: perfB,
    },
    clarity: {
      a: { ...clarityA, metrics: aClarityRaw },
      b: { ...clarityB, metrics: bClarityRaw },
    },
    total: { a: totalA, b: totalB },
    winner,
    loser: winner === 'plan-a' ? 'plan-b' : 'plan-a',
    tieBreak,
  };

  console.log('# 按预注册标准计算方案得分（标准见 docs/reviews/plan-review-criteria.md）');
  console.log(`硬门槛 G3 checksum 一致: ${checksumMatch ? '是' : '否'}（A=${aBench.checksum.slice(0, 16)}… B=${bBench.checksum.slice(0, 16)}…）`);
  console.log('');
  console.log(`性能（stress 中位数）: plan-a=${aMs.toFixed(4)} ms (p95 ${aBench.p95Ms.toFixed(4)} ms)  plan-b=${bMs.toFixed(4)} ms (p95 ${bBench.p95Ms.toFixed(4)} ms)`);
  console.log(`性能得分（满分 10，占 40%）: plan-a=${perfA.toFixed(2)}  plan-b=${perfB.toFixed(2)}`);
  console.log('');
  console.log('清晰度（仅 src/rank.js）:');
  const row = (label, aVal, bVal) => console.log(`  ${label.padEnd(22)} plan-a=${String(aVal).padStart(8)}  plan-b=${String(bVal).padStart(8)}`);
  row('maxIndentLevel', clarityA.indent.value, clarityB.indent.value);
  row('  -> 得分', `${clarityA.indent.score}/3`, `${clarityB.indent.score}/3`);
  row('decisionPoints', clarityA.decisions.value, clarityB.decisions.value);
  row('  -> 得分', `${clarityA.decisions.score}/3`, `${clarityB.decisions.score}/3`);
  row('sloc', clarityA.sloc.value, clarityB.sloc.value);
  row('  -> 得分', `${clarityA.sloc.score}/2`, `${clarityB.sloc.score}/2`);
  row('readability（人工）', `${clarityA.readability.score}/2`, `${clarityB.readability.score}/2`);
  row('清晰度总分（占 60%）', clarityA.total, clarityB.total);
  console.log('');
  console.log(`综合得分 = 0.4 × 性能 + 0.6 × 清晰度:`);
  console.log(`  plan-a = 0.4 × ${perfA.toFixed(2)} + 0.6 × ${clarityA.total} = ${totalA.toFixed(2)}`);
  console.log(`  plan-b = 0.4 × ${perfB.toFixed(2)} + 0.6 × ${clarityB.total} = ${totalB.toFixed(2)}`);
  console.log(`胜出方案: ${winner}${tieBreak ? `（${tieBreak}）` : ''}`);
  console.log(`落选方案: ${result.loser}`);

  if (args.out) {
    fs.mkdirSync(path.dirname(path.resolve(args.out)), { recursive: true });
    fs.writeFileSync(args.out, `${JSON.stringify(result, null, 2)}\n`, 'utf8');
    console.log(`已写入 ${args.out}`);
  }
}

if (require.main === module) main();

module.exports = { scoreClarity };
