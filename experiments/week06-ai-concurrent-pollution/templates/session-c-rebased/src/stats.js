'use strict';

// 会话 C 在当前 main（已合入会话 A 的 longestMinutes）上重新生成的提案：
// 把 totalMinutes 重命名为 total，同时保留已合入的 longestMinutes。
const config = require('./config');

function isValid(entry) {
  return Number.isFinite(entry.minutes) && entry.minutes >= config.minMinutes;
}

function roundToOne(value) {
  return Math.round(value * 10) / 10;
}

function summarize(entries) {
  const valid = entries.filter(isValid);
  const total = valid.reduce((sum, entry) => sum + entry.minutes, 0);
  const byTag = {};
  for (const entry of valid) {
    const tag = entry.tag || config.defaultTag;
    byTag[tag] = (byTag[tag] || 0) + entry.minutes;
  }
  const longestMinutes = valid.reduce((max, entry) => Math.max(max, entry.minutes), 0);
  return {
    sessions: valid.length,
    excludedSessions: entries.length - valid.length,
    total,
    averageMinutes: valid.length === 0 ? 0 : roundToOne(total / valid.length),
    byTag,
    longestMinutes,
  };
}

module.exports = { isValid, summarize };
