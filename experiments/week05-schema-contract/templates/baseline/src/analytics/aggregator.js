'use strict';

// 模块 B：统计端（由 AI 独立生成，作者只提供了「按用户、按天汇总活动事件」的需求）。
// 注意：该模块自行假设输入是 snake_case 字段 user_id，
// 并把 occurred_at 当作 Unix 秒（数字）来换算日期。

/**
 * 从事件中取出用户标识，去掉前缀 u_。
 * @param {{user_id: string}} event
 */
function userKeyOf(event) {
  const rawId = event.user_id.trim();
  return rawId.slice(2);
}

/**
 * 把 Unix 秒时间戳换算为 UTC 日期字符串 YYYY-MM-DD。
 * @param {{occurred_at: number}} event
 */
function dayOf(event) {
  return new Date(event.occurred_at * 1000).toISOString().slice(0, 10);
}

/**
 * 按「用户 + UTC 日期」汇总活动事件。
 * @param {Array<{user_id: string, occurred_at: number, action: string, minutes: number}>} events
 */
function aggregate(events) {
  const buckets = new Map();
  for (const event of events) {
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
