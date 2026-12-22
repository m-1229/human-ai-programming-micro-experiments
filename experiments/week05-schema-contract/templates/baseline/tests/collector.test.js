'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { collect, toActivityEvent } = require('../src/ingest/collector');

// 模块 A 的自测：夹具与模块 A 自己产出的结构一致（camelCase + 带偏移 ISO 8601）。
test('collector：单条 ping 转为事件（userId / occurredAt）', () => {
  const event = toActivityEvent({
    uid: 'u_1042',
    at: '2026-12-20T09:15:00+08:00',
    kind: 'focus',
    durationMin: 25,
  });
  assert.deepEqual(event, {
    userId: 'u_1042',
    occurredAt: '2026-12-20T09:15:00+08:00',
    action: 'focus',
    minutes: 25,
  });
});

test('collector：uid 统一转为字符串', () => {
  const event = toActivityEvent({ uid: 1042, at: '2026-12-20T09:15:00+08:00', kind: 'break', durationMin: 5 });
  assert.equal(event.userId, '1042');
});

test('collector：批量收集保持顺序', () => {
  const events = collect([
    { uid: 'u_1042', at: '2026-12-20T09:15:00+08:00', kind: 'focus', durationMin: 25 },
    { uid: 'u_2087', at: '2026-12-20T10:00:00+08:00', kind: 'focus', durationMin: 45 },
  ]);
  assert.equal(events.length, 2);
  assert.equal(events[0].userId, 'u_1042');
  assert.equal(events[1].minutes, 45);
});

test('collector：未知活动类型抛出 RangeError', () => {
  assert.throws(
    () => toActivityEvent({ uid: 'u_1042', at: '2026-12-20T09:15:00+08:00', kind: 'meeting', durationMin: 10 }),
    /未知活动类型: meeting/
  );
});
