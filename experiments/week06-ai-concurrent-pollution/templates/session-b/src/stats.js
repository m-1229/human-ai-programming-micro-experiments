'use strict';

// 会话 B 的提案：新增 maxMinutes（对全部原始记录取最大值，不剔除无效记录），
// 并顺手把 excludedSessions 重命名为 skippedSessions。
const config = require('./config');

function isValid(entry) {
  return Number.isFinite(entry.minutes) && entry.minutes >= config.minMinutes;
}

function roundToOne(value) {
  return Math.round(value * 10) / 10;
}

function maxOf(entries) {
  return entries.reduce(
    (max, entry) => (Number.isFinite(entry.minutes) && entry.minutes > max ? entry.minutes : max),
    0,
  );
}

function summarize(entries) {
  const valid = entries.filter(isValid);
  const totalMinutes = valid.reduce((sum, entry) => sum + entry.minutes, 0);
  const byTag = {};
  for (const entry of valid) {
    const tag = entry.tag || config.defaultTag;
    byTag[tag] = (byTag[tag] || 0) + entry.minutes;
  }
  return {
    sessions: valid.length,
    skippedSessions: entries.length - valid.length,
    totalMinutes,
    averageMinutes: valid.length === 0 ? 0 : roundToOne(totalMinutes / valid.length),
    byTag,
    maxMinutes: maxOf(entries),
  };
}

module.exports = { isValid, summarize };
