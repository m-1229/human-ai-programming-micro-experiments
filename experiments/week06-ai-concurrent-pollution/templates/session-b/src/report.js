'use strict';

// 会话 B 的提案：报告使用 skippedSessions 并追加「单次最高 X 分钟」。
const fs = require('node:fs');
const path = require('node:path');
const { summarize } = require('./stats');

const ROOT = path.resolve(__dirname, '..');
const DEFAULT_INPUT = path.join(ROOT, 'data', 'focus-log.json');
const DEFAULT_OUTPUT = path.join(ROOT, 'out', 'summary.json');

function loadEntries(filePath = DEFAULT_INPUT) {
  return JSON.parse(fs.readFileSync(filePath, 'utf8'));
}

function renderSummary(summary) {
  return `有效记录 ${summary.sessions} 条，剔除 ${summary.skippedSessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条，单次最高 ${summary.maxMinutes} 分钟。`;
}

function run({ input = DEFAULT_INPUT, output = DEFAULT_OUTPUT, log = console.log } = {}) {
  const summary = summarize(loadEntries(input));
  fs.mkdirSync(path.dirname(output), { recursive: true });
  fs.writeFileSync(output, `${JSON.stringify(summary, null, 2)}\n`, 'utf8');
  log(renderSummary(summary));
  log(`已写入 ${path.relative(ROOT, output)}`);
  return summary;
}

if (require.main === module) {
  run();
}

module.exports = { loadEntries, renderSummary, run, DEFAULT_INPUT, DEFAULT_OUTPUT };
