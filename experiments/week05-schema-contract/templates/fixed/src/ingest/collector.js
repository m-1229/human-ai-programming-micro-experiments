'use strict';

// 模块 A：采集端（已按 docs/contracts/activity-event.schema.json 修正）。
// 输出严格遵循 ActivityEvent 契约：snake_case 字段名，occurred_at 为 UTC 秒精度 ISO 8601（以 Z 结尾）。
// 每条事件在离开采集端之前都要通过契约校验。

const { assertActivityEvent } = require('../contracts/activity-event');

const ACTIONS = new Set(['focus', 'break', 'review']);

/**
 * 把带时区偏移的本地 ISO 8601 时间戳换算成 UTC 秒精度格式（YYYY-MM-DDTHH:mm:ssZ）。
 * @param {string} localIso 例如 2026-12-20T09:15:00+08:00
 */
function toUtcIso(localIso) {
  const ms = Date.parse(localIso);
  if (Number.isNaN(ms)) {
    throw new RangeError(`无法解析时间戳: ${localIso}`);
  }
  return new Date(ms).toISOString().replace(/\.\d{3}Z$/, 'Z');
}

/**
 * 把一条原始打卡记录转换成符合契约的活动事件。
 * @param {{uid: string, at: string, kind: string, durationMin: number}} ping
 */
function toActivityEvent(ping) {
  if (!ACTIONS.has(ping.kind)) {
    throw new RangeError(`未知活动类型: ${ping.kind}`);
  }
  const event = {
    user_id: String(ping.uid),
    occurred_at: toUtcIso(ping.at),
    action: ping.kind,
    minutes: ping.durationMin,
  };
  return assertActivityEvent(event, 'collector');
}

/**
 * 把一个批次里的原始打卡记录全部转成符合契约的活动事件。
 * @param {Array<object>} pings
 */
function collect(pings) {
  return pings.map(toActivityEvent);
}

module.exports = { collect, toActivityEvent, toUtcIso };
