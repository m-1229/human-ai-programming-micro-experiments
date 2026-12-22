'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { aggregate, userKeyOf, dayOf } = require('../src/analytics/aggregator');

// 模块 B 的自测：夹具按模块 B 自己的假设构造（snake_case + Unix 秒）。
// 2026-12-20T01:15:00Z = 1797732900 秒
const SAMPLE_EVENTS = [
  { user_id: 'u_1042', occurred_at: 1797732900, action: 'focus', minutes: 25 },
  { user_id: 'u_1042', occurred_at: 1797735000, action: 'break', minutes: 5 },
  { user_id: 'u_2087', occurred_at: 1797735600, action: 'focus', minutes: 45 },
];

test('aggregator：userKeyOf 去掉 u_ 前缀', () => {
  assert.equal(userKeyOf({ user_id: 'u_1042' }), '1042');
});

test('aggregator：dayOf 把 Unix 秒换算为 UTC 日期', () => {
  assert.equal(dayOf({ occurred_at: 1797732900 }), '2026-12-20');
});

test('aggregator：同一用户同一天合并为一个桶', () => {
  const rows = aggregate(SAMPLE_EVENTS);
  assert.equal(rows.length, 2);
  assert.deepEqual(rows[0], {
    user_id: 'u_1042',
    day_utc: '2026-12-20',
    events: 2,
    minutes: 30,
    actions: { focus: 1, break: 1 },
  });
});

test('aggregator：结果按 user_id、day_utc 升序', () => {
  const rows = aggregate(SAMPLE_EVENTS);
  assert.equal(rows[0].user_id, 'u_1042');
  assert.equal(rows[1].user_id, 'u_2087');
  assert.equal(rows[1].minutes, 45);
});
