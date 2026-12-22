'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { loadEntries, renderSummary, run } = require('../src/report');
const { summarize } = require('../src/stats');

test('loadEntries：读取 10 条源数据', () => {
  assert.equal(loadEntries().length, 10);
});

test('renderSummary：输出包含有效条数、总分钟数、平均值', () => {
  const text = renderSummary(summarize(loadEntries()));
  assert.match(text, /有效记录 8 条/);
  assert.match(text, /总计 265 分钟/);
  assert.match(text, /平均 33\.1 分钟\/条/);
});

test('run：写出 summary.json 并返回契约字段', () => {
  const output = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'focus-log-')), 'summary.json');
  const summary = run({ output, log() {} });
  const written = JSON.parse(fs.readFileSync(output, 'utf8'));
  assert.deepEqual(written, summary);
  assert.equal(written.totalMinutes, 265);
});

test('renderSummary：第一行为标题「专注时长统计」', () => {
  const text = renderSummary(summarize(loadEntries()));
  assert.equal(text.split('\n')[0], '专注时长统计');
});

test('renderSummary：显示被剔除的条数', () => {
  const text = renderSummary(summarize(loadEntries()));
  assert.match(text, /有效记录 8 条（剔除 2 条）/);
});
