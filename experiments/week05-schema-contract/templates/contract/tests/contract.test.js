'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const { collect } = require('../src/ingest/collector');
const { aggregate } = require('../src/analytics/aggregator');
const {
  SCHEMA_PATH,
  ContractViolationError,
  validateActivityEvent,
  assertActivityEvent,
} = require('../src/contracts/activity-event');

const pings = JSON.parse(fs.readFileSync(require('node:path').join(__dirname, '..', 'data', 'pings.json'), 'utf8'));

const VALID_EVENT = {
  user_id: 'u_1042',
  occurred_at: '2026-12-20T01:15:00Z',
  action: 'focus',
  minutes: 25,
};

test('契约：schema 为 draft 2020-12 且禁止未声明字段', () => {
  const schema = JSON.parse(fs.readFileSync(SCHEMA_PATH, 'utf8'));
  assert.equal(schema.$schema, 'https://json-schema.org/draft/2020-12/schema');
  assert.equal(schema.additionalProperties, false);
  assert.deepEqual([...schema.required].sort(), ['action', 'minutes', 'occurred_at', 'user_id']);
});

test('契约：采集端对样例数据的全部输出都通过 schema 校验', () => {
  const events = collect(pings);
  assert.equal(events.length, pings.length);
  for (const [index, event] of events.entries()) {
    const result = validateActivityEvent(event);
    assert.equal(result.ok, true, `第 ${index + 1} 条事件不符合契约: ${JSON.stringify(result.errors)}`);
  }
});

test('契约：旧的 camelCase 字段（userId / occurredAt）被拒绝', () => {
  const legacy = {
    userId: 'u_1042',
    occurredAt: '2026-12-20T09:15:00+08:00',
    action: 'focus',
    minutes: 25,
  };
  const result = validateActivityEvent(legacy);
  assert.equal(result.ok, false);
  const missing = result.errors.filter((e) => e.keyword === 'required').map((e) => e.params.missingProperty);
  assert.ok(missing.includes('user_id'));
  assert.ok(missing.includes('occurred_at'));
  const extra = result.errors
    .filter((e) => e.keyword === 'additionalProperties')
    .map((e) => e.params.additionalProperty);
  assert.ok(extra.includes('userId'));
  assert.ok(extra.includes('occurredAt'));
});

test('契约：Unix 秒数字时间戳被拒绝', () => {
  const numericTimestamp = { ...VALID_EVENT, occurred_at: 1797729300 };
  const result = validateActivityEvent(numericTimestamp);
  assert.equal(result.ok, false);
  assert.ok(result.errors.some((e) => e.instancePath === '/occurred_at' && e.keyword === 'type'));
});

test('契约：带 +08:00 偏移的本地时间戳被拒绝（必须是 UTC Z）', () => {
  const offsetTimestamp = { ...VALID_EVENT, occurred_at: '2026-12-20T09:15:00+08:00' };
  const result = validateActivityEvent(offsetTimestamp);
  assert.equal(result.ok, false);
  assert.ok(result.errors.some((e) => e.instancePath === '/occurred_at' && e.keyword === 'pattern'));
});

test('契约：多余字段被拒绝', () => {
  const withExtra = { ...VALID_EVENT, source: 'ai' };
  const result = validateActivityEvent(withExtra);
  assert.equal(result.ok, false);
  assert.ok(result.errors.some((e) => e.keyword === 'additionalProperties' && e.params.additionalProperty === 'source'));
});

test('契约：合法事件通过校验且原样返回', () => {
  assert.equal(validateActivityEvent(VALID_EVENT).ok, true);
  assert.equal(assertActivityEvent(VALID_EVENT, 'test'), VALID_EVENT);
});

test('契约：统计端收到旧结构时抛 ContractViolationError，而不是 TypeError', () => {
  const legacy = {
    userId: 'u_1042',
    occurredAt: '2026-12-20T09:15:00+08:00',
    action: 'focus',
    minutes: 25,
  };
  assert.throws(
    () => aggregate([legacy]),
    (error) => {
      assert.ok(error instanceof ContractViolationError, `期望 ContractViolationError，实际为 ${error.name}: ${error.message}`);
      assert.equal(error.name, 'ContractViolationError');
      assert.equal(error.source, 'aggregator');
      assert.match(error.message, /ActivityEvent 契约校验失败/);
      assert.match(error.message, /user_id/);
      return true;
    }
  );
});
