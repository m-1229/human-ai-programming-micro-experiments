'use strict';

// 模块 B：统计端（已按 docs/contracts/activity-event.schema.json 修正）。
// 输入先经契约校验，再按 user_id 与 occurred_at 的 UTC 日期汇总。
// 任何不符合契约的输入都会抛出 ContractViolationError，而不是继续执行到 TypeError。

const { assertActivityEvent } = require('../contracts/activity-event');

/**
 * 取出用于聚合键的用户标识（契约已保证 user_id 形如 u_1234）。
 * @param {{user_id: string}} event
 */
function userKeyOf(event) {
  return event.user_id.slice(2);
}

/**
 * 从契约保证的 UTC 时间戳（YYYY-MM-DDTHH:mm:ssZ）中取出 UTC 日期。
 * @param {{occurred_at: string}} event
 */
function dayOf(event) {
  return event.occurred_at.slice(0, 10);
}

/**
 * 按「用户 + UTC 日期」汇总符合契约的活动事件。
 * @param {Array<{user_id: string, occurred_at: string, action: string, minutes: number}>} events
 */
function aggregate(events) {
  const buckets = new Map();
  for (const input of events) {
    const event = assertActivityEvent(input, 'aggregator');
    const userId = userKeyOf(event);
    const day = dayOf(event);
    const key = `${userId}|${day}`;
    let bucket = buckets.get(key);
    if (!bucket) {
      bucket = { user_id: event.user_id, day_utc: day, events: 0, minutes: 0, actions: {} };
      buckets.set(key, bucket);
    }
    bucket.events += 1;
    bucket.minutes += event.minutes;
    bucket.actions[event.action] = (bucket.actions[event.action] || 0) + 1;
  }
  return [...buckets.values()].sort((a, b) => {
    if (a.user_id !== b.user_id) return a.user_id < b.user_id ? -1 : 1;
    return a.day_utc < b.day_utc ? -1 : a.day_utc > b.day_utc ? 1 : 0;
  });
}

module.exports = { aggregate, userKeyOf, dayOf };
