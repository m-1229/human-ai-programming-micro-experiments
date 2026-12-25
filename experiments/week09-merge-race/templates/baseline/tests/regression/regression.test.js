'use strict';

// 回归测试套件（零第三方依赖，node:test）——A5 补强。
// 覆盖三类核心用例：正常输入、空值、非法边界。
// 通过 package.json 的 `npm run regression` 一条命令跑全量：
//   node --test --test-reporter=spec tests/regression/

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const { isValid, summarize } = require('../../src/stats');
const { loadEntries, renderSummary, run } = require('../../src/report');

// ---------- 1) 正常：完整 10 条源数据的端到端汇总与输出 ----------
test('回归-正常：完整数据集的汇总字段与标签分布符合契约', () => {
  const summary = summarize(loadEntries());
  assert.equal(summary.sessions, 8);
  assert.equal(summary.excludedSessions, 2);
  assert.equal(summary.totalMinutes, 265);
  assert.equal(summary.averageMinutes, 33.1);
  assert.deepEqual(summary.byTag, { 编程: 200, 英语: 55, 阅读: 10 });
});

// ---------- 2) 空值：空数组不除零、返回全零契约 ----------
test('回归-空值：空输入不除零且返回全零契约对象', () => {
  assert.deepEqual(summarize([]), {
    sessions: 0,
    excludedSessions: 0,
    totalMinutes: 0,
    averageMinutes: 0,
    byTag: {},
  });
});

// ---------- 3) 非法边界：缺 tag 归入默认「未分类」，阈值边界 5 计入 ----------
test('回归-非法边界：缺 tag 归入默认标签、minutes 边界 5 计入', () => {
  const mixed = [
    { minutes: 5 },              // 边界：>=5 计入，无 tag → 未分类
    { minutes: 4 },              // 边界：<5 剔除
    { minutes: 20, tag: '编程' },
  ];
  assert.equal(isValid({ minutes: 5 }), true);
  assert.equal(isValid({ minutes: 4 }), false);
  const summary = summarize(mixed);
  assert.equal(summary.sessions, 2);
  assert.equal(summary.totalMinutes, 25);
  assert.deepEqual(summary.byTag, { 未分类: 5, 编程: 20 });
});

// ---------- 4) 非法边界：非数值 minutes 视为无效，不污染汇总 ----------
test('回归-非法边界：NaN/字符串/负数 minutes 均视为无效记录', () => {
  const bad = [
    { minutes: NaN },
    { minutes: '30' },          // 字符串数字，Number.isFinite('30') 为 false
    { minutes: -1 },
    { minutes: 30, tag: '阅读' },
  ];
  assert.equal(isValid({ minutes: NaN }), false);
  assert.equal(isValid({ minutes: '30' }), false);
  assert.equal(isValid({ minutes: -1 }), false);
  const summary = summarize(bad);
  assert.equal(summary.sessions, 1);
  assert.equal(summary.totalMinutes, 30);
  assert.equal(summary.averageMinutes, 30);
});

// ---------- 5) 非法边界：run() 对非法输入仍输出合法 JSON 且不抛错 ----------
test('回归-非法边界：run() 写出合法 JSON，摘要包含平均字段', () => {
  const output = path.join(fs.mkdtempSync(path.join(os.tmpdir(), 'regression-')), 'summary.json');
  const logs = [];
  const summary = run({ input: path.join(__dirname, '..', '..', 'data', 'focus-log.json'), output, log: (m) => logs.push(m) });
  const written = JSON.parse(fs.readFileSync(output, 'utf8'));
  assert.deepEqual(written, summary);
  assert.equal(written.totalMinutes, 265);
  assert.match(logs[0], /有效记录 8 条/);
  assert.match(logs[0], /平均 33\.1 分钟\/条/);
});
