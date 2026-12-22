'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { collect, toActivityEvent, toUtcIso } = require('../src/ingest/collector');

// 模块 A 的自测：夹具按 ActivityEvent 契约构造（snake_case + UTC Z）。
test('collector：单条 ping 转为契约事件（user_id / occurred_at）', () => {
  const event = toActivityEvent({
    uid: 'u_1042',
    at: '2026-12-20T09:15:00+08:00',
    kind: 'focus',
    durationMin: 25,
  });
  assert.deepEqual(event, {
    user_id: 'u_1042',
    occurred_at: '2026-12-20T01:15:00Z',
    action: 'focus',
    minutes: 25,
  });
});

test('collector：本地时间带 +08:00 偏移时折算为 UTC', () => {
  assert.equal(toUtcIso('2026-12-21T00:30:00+08:00'), '2026-12-20T16:30:00Z');
});

test('collector：批量收集保持顺序', () => {
  const events = collect([
    { uid: 'u_1042', at: '2026-12-20T09:15:00+08:00', kind: 'focus', durationMin: 25 },
    { uid: 'u_2087', at: '2026-12-20T10:00:00+08:00', kind: 'focus', durationMin: 45 },
  ]);
  assert.equal(events.length, 2);
  assert.equal(events[0].user_id, 'u_1042');
  assert.equal(events[1].minutes, 45);
});

test('collector：未知活动类型抛出 RangeError', () => {
  assert.throws(
    () => toActivityEvent({ uid: 'u_1042', at: '2026-12-20T09:15:00+08:00', kind: 'meeting', durationMin: 10 }),
    /未知活动类型: meeting/
  );
});

test('collector：无法解析的时间戳抛出 RangeError', () => {
  assert.throws(() => toUtcIso('not-a-timestamp'), /无法解析时间戳/);
});
