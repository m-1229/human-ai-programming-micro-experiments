'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { aggregate, userKeyOf, dayOf } = require('../src/analytics/aggregator');

// 模块 B 的自测：夹具按 ActivityEvent 契约构造（snake_case + UTC Z 字符串）。
const SAMPLE_EVENTS = [
  { user_id: 'u_1042', occurred_at: '2026-12-20T01:15:00Z', action: 'focus', minutes: 25 },
  { user_id: 'u_1042', occurred_at: '2026-12-20T01:50:00Z', action: 'break', minutes: 5 },
  { user_id: 'u_2087', occurred_at: '2026-12-20T02:00:00Z', action: 'focus', minutes: 45 },
];

test('aggregator：userKeyOf 去掉 u_ 前缀', () => {
  assert.equal(userKeyOf({ user_id: 'u_1042' }), '1042');
});

test('aggregator：dayOf 取 UTC 时间戳的日期部分', () => {
  assert.equal(dayOf({ occurred_at: '2026-12-20T23:59:59Z' }), '2026-12-20');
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
