'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const config = require('../src/config');
const { topTags } = require('../src/rank');

const entries = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'data', 'focus-log.json'), 'utf8'),
);

// 独立参考实现：按需求文档逐字实现，用于校验随机数据下两方案结果一致。
function referenceTopTags(input, limit = 3) {
  const totals = new Map();
  for (const entry of input) {
    const valid = Number.isFinite(entry.minutes) && entry.minutes >= config.minMinutes;
    if (!valid) continue;
    const tag = entry.tag || config.defaultTag;
    totals.set(tag, (totals.get(tag) || 0) + entry.minutes);
  }
  return Array.from(totals, ([tag, minutes]) => ({ tag, minutes }))
    .sort((left, right) => {
      if (left.minutes !== right.minutes) return right.minutes - left.minutes;
      if (left.tag < right.tag) return -1;
      if (left.tag > right.tag) return 1;
      return 0;
    })
    .slice(0, limit);
}

test('契约：样例数据默认返回前 3 名', () => {
  assert.deepEqual(topTags(entries), [
    { tag: '编程', minutes: 200 },
    { tag: '英语', minutes: 55 },
    { tag: '阅读', minutes: 10 },
  ]);
});

test('契约：limit 截断，小数向下取整，超过种类数返回全部', () => {
  assert.deepEqual(topTags(entries, 2), [
    { tag: '编程', minutes: 200 },
    { tag: '英语', minutes: 55 },
  ]);
  assert.deepEqual(topTags(entries, 2.9), topTags(entries, 2));
  assert.equal(topTags(entries, 10).length, 3);
});

test('契约：limit 非正数或非有限数返回空数组', () => {
  for (const limit of [0, -1, -2.5, Number.NaN, Infinity, -Infinity]) {
    assert.deepEqual(topTags(entries, limit), []);
  }
});

test('契约：无效记录被剔除，缺省标签归入未分类', () => {
  const input = [
    { minutes: 3, tag: '忽略' },
    { minutes: 5 },
    { minutes: 7, tag: '' },
    { minutes: 8, tag: 'A' },
    { minutes: Number.NaN, tag: 'A' },
  ];
  assert.deepEqual(topTags(input, 5), [
    { tag: config.defaultTag, minutes: 12 },
    { tag: 'A', minutes: 8 },
  ]);
});

test('契约：同分按标签码点升序，limit 变化时顺序稳定', () => {
  const input = [
    { minutes: 10, tag: 'B' },
    { minutes: 10, tag: 'A' },
    { minutes: 10, tag: 'C' },
    { minutes: 20, tag: 'D' },
  ];
  assert.deepEqual(topTags(input, 3), [
    { tag: 'D', minutes: 20 },
    { tag: 'A', minutes: 10 },
    { tag: 'B', minutes: 10 },
  ]);
  assert.deepEqual(topTags(input, 2), [
    { tag: 'D', minutes: 20 },
    { tag: 'A', minutes: 10 },
  ]);
});

test('契约：不修改入参，返回项只含 tag 与 minutes', () => {
  const input = [
    { date: '2026-12-15', minutes: 40, tag: '编程' },
    { date: '2026-12-16', minutes: 30, tag: '英语' },
  ];
  const snapshot = JSON.parse(JSON.stringify(input));
  const result = topTags(input, 2);
  assert.deepEqual(input, snapshot);
  assert.notEqual(result, input);
  for (const item of result) {
    assert.deepEqual(Object.keys(item).sort(), ['minutes', 'tag']);
  }
});

test('契约：空输入返回空数组', () => {
  assert.deepEqual(topTags([], 3), []);
});

test('契约：确定性随机数据上与参考实现完全一致', () => {
  let state = 20261222 >>> 0;
  const rng = () => {
    state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
    return state / 4294967296;
  };
  const pool = Array.from({ length: 40 }, (_, index) => `标签-${index}`);
  const input = Array.from({ length: 500 }, (_, index) => ({
    minutes: 1 + Math.floor(rng() * 60),
    tag: index % 11 === 0 ? '' : pool[Math.floor(rng() * pool.length)],
  }));
  for (const limit of [1, 3, 5, 10, 50]) {
    assert.deepEqual(topTags(input, limit), referenceTopTags(input, limit));
  }
});
