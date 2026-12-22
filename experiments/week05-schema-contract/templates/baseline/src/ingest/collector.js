'use strict';

// 模块 A：采集端（由 AI 独立生成，作者只提供了「把原始 pings 转成活动事件」的需求）。
// 注意：该模块自行选择了 camelCase 字段名 userId / occurredAt，
// 并把时间戳保持为原始记录的带时区偏移 ISO 8601 字符串（+08:00）。

const ACTIONS = new Set(['focus', 'break', 'review']);

/**
 * 把一条原始打卡记录转换成活动事件。
 * @param {{uid: string, at: string, kind: string, durationMin: number}} ping
 */
function toActivityEvent(ping) {
  if (!ACTIONS.has(ping.kind)) {
    throw new RangeError(`未知活动类型: ${ping.kind}`);
  }
  return {
    userId: String(ping.uid),
    occurredAt: ping.at,
    action: ping.kind,
    minutes: ping.durationMin,
  };
}

/**
 * 把一个批次里的原始打卡记录全部转成活动事件。
 * @param {Array<object>} pings
 */
function collect(pings) {
  return pings.map(toActivityEvent);
}

module.exports = { collect, toActivityEvent };
