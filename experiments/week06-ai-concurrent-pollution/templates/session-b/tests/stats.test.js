'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { isValid, summarize } = require('../src/stats');

const entries = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'data', 'focus-log.json'), 'utf8'),
);

test('isValid：分钟数 >= 5 为有效记录（边界 5 计入）', () => {
  assert.equal(isValid({ minutes: 5 }), true);
  assert.equal(isValid({ minutes: 4 }), false);
  assert.equal(isValid({ minutes: 0 }), false);
});

test('summarize：阈值过滤后得到 8 条有效记录、skippedSessions 为 2', () => {
  const summary = summarize(entries);
  assert.equal(summary.sessions, 8);
  assert.equal(summary.skippedSessions, 2);
});

test('summarize：总分钟数 265，平均 33.1', () => {
  const summary = summarize(entries);
  assert.equal(summary.totalMinutes, 265);
  assert.equal(summary.averageMinutes, 33.1);
});

test('summarize：按标签汇总 编程 200 / 英语 55 / 阅读 10', () => {
  const summary = summarize(entries);
  assert.deepEqual(summary.byTag, { 编程: 200, 英语: 55, 阅读: 10 });
});

test('summarize：maxMinutes 对全部原始记录取最大值（含无效记录）', () => {
  assert.equal(summarize(entries).maxMinutes, 60);
  assert.equal(summarize([{ minutes: 4 }]).maxMinutes, 4);
});

test('summarize：空输入不除零', () => {
  assert.deepEqual(summarize([]), {
    sessions: 0,
    skippedSessions: 0,
    totalMinutes: 0,
    averageMinutes: 0,
    byTag: {},
    maxMinutes: 0,
  });
});
