#!/usr/bin/env node
'use strict';

// 性能基准：只对 topTags(entries, limit) 调用计时，数据集生成与结果校验不计入。
// 协议见 docs/reviews/plan-review-criteria.md。

const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const { performance } = require('node:perf_hooks');

const PROFILES = {
  stress: { entries: 200000, tags: 60000, limit: 5, warmup: 3, iterations: 15, rounds: 3, seed: 20261222 },
  typical: { entries: 0, tags: 0, limit: 3, warmup: 50, iterations: 200, rounds: 3, seed: 20261222 },
};

function parseArgs(argv) {
  const options = { profile: 'stress', label: 'plan', out: null };
  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    if (token === '--profile') options.profile = argv[++index];
    else if (token === '--label') options.label = argv[++index];
    else if (token === '--out') options.out = argv[++index];
    else if (token === '--limit') options.limit = Number(argv[++index]);
    else if (token === '--help' || token === '-h') options.help = true;
    else throw new Error(`未知参数: ${token}`);
  }
  return options;
}

function createRng(seed) {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) | 0;
    let value = Math.imul(state ^ (state >>> 15), 1 | state);
    value = (value + Math.imul(value ^ (value >>> 7), 61 | value)) ^ value;
    return ((value ^ (value >>> 14)) >>> 0) / 4294967296;
  };
}

function makeStressEntries(entryCount, tagCount, seed) {
  const rng = createRng(seed);
  const tags = Array.from({ length: tagCount }, (_, index) => `tag-${String(index).padStart(5, '0')}`);
  const entries = new Array(entryCount);
  for (let index = 0; index < entryCount; index += 1) {
    const pick = Math.floor(Math.pow(rng(), 1.35) * tagCount);
    const minutes = 1 + Math.floor(rng() * 90);
    entries[index] = { date: '2026-12-22', minutes, tag: tags[pick] };
  }
  return entries;
}

function median(values) {
  const sorted = [...values].sort((left, right) => left - right);
  const mid = Math.floor(sorted.length / 2);
  return sorted.length % 2 === 0 ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid];
}

function percentile(values, ratio) {
  const sorted = [...values].sort((left, right) => left - right);
  const index = Math.min(sorted.length - 1, Math.ceil(ratio * sorted.length) - 1);
  return sorted[index];
}

function round(value, digits) {
  const factor = 10 ** digits;
  return Math.round(value * factor) / factor;
}

function run() {
  const options = parseArgs(process.argv.slice(2));
  if (options.help) {
    console.log('用法: node scripts/bench-rank.js [--profile stress|typical] [--label plan-a] [--limit 5] [--out file.json]');
    return;
  }
  const profile = PROFILES[options.profile];
  if (!profile) throw new Error(`未知 profile: ${options.profile}`);
  const limit = options.limit ?? profile.limit;
  const repoRoot = path.resolve(__dirname, '..');
  const { topTags } = require(path.join(repoRoot, 'src', 'rank.js'));

  let entries;
  let tagDescription;
  if (options.profile === 'typical') {
    entries = JSON.parse(fs.readFileSync(path.join(repoRoot, 'data', 'focus-log.json'), 'utf8'));
    tagDescription = 'sample-data';
  } else {
    entries = makeStressEntries(profile.entries, profile.tags, profile.seed);
    tagDescription = `synthetic-seed-${profile.seed}`;
  }

  let checksum = '';
  let lastResult = null;
  const rounds = [];
  for (let roundIndex = 1; roundIndex <= profile.rounds; roundIndex += 1) {
    for (let count = 0; count < profile.warmup; count += 1) topTags(entries, limit);
    const samples = [];
    for (let count = 0; count < profile.iterations; count += 1) {
      const start = performance.now();
      lastResult = topTags(entries, limit);
      samples.push(performance.now() - start);
    }
    if (!checksum) {
      checksum = crypto.createHash('sha256').update(JSON.stringify(lastResult)).digest('hex');
    }
    rounds.push({
      round: roundIndex,
      medianMs: round(median(samples), 4),
      p95Ms: round(percentile(samples, 0.95), 4),
      minMs: round(Math.min(...samples), 4),
      maxMs: round(Math.max(...samples), 4),
    });
  }

  const medianMs = round(median(rounds.map((item) => item.medianMs)), 4);
  const p95Ms = round(median(rounds.map((item) => item.p95Ms)), 4);
  const summary = {
    label: options.label,
    profile: options.profile,
    entries: entries.length,
    tags: options.profile === 'typical' ? 'sample' : profile.tags,
    dataset: tagDescription,
    limit,
    warmup: profile.warmup,
    iterations: profile.iterations,
    rounds: profile.rounds,
    checksum,
    roundResults: rounds,
    medianMs,
    p95Ms,
    throughputOpsPerSec: round(1000 / medianMs, 2),
  };

  console.log(`# profile=${summary.profile} label=${summary.label} entries=${summary.entries} tags=${summary.tags} limit=${summary.limit} warmup=${summary.warmup} iterations=${summary.iterations} rounds=${summary.rounds}`);
  console.log(`# checksum=${summary.checksum}`);
  for (const item of rounds) {
    console.log(`round ${item.round}: median=${item.medianMs.toFixed(4)} ms  p95=${item.p95Ms.toFixed(4)} ms  min=${item.minMs.toFixed(4)} ms  max=${item.maxMs.toFixed(4)} ms`);
  }
  console.log(`summary: median-of-round-medians=${summary.medianMs.toFixed(4)} ms  p95(median of rounds)=${summary.p95Ms.toFixed(4)} ms  throughput=${summary.throughputOpsPerSec} ops/s`);

  if (options.out) {
    fs.mkdirSync(path.dirname(path.resolve(options.out)), { recursive: true });
    fs.writeFileSync(options.out, `${JSON.stringify(summary, null, 2)}\n`, 'utf8');
    console.log(`已写入 ${options.out}`);
  }
}

if (require.main === module) run();

module.exports = { createRng, makeStressEntries, median, percentile };
