'use strict';

// 混乱保存 1/3：直接在正式文件上试改后另存为「最终版」
// 想给 byTag 增加 topTag 字段，改到这里先存了一份
const config = require('./config');

function isValid(entry) {
  return Number.isFinite(entry.minutes) && entry.minutes >= config.minMinutes;
}

function roundToOne(value) {
  return Math.round(value * 10) / 10;
}

function summarize(entries) {
  const valid = entries.filter(isValid);
  const totalMinutes = valid.reduce((sum, entry) => sum + entry.minutes, 0);
  const byTag = {};
  for (const entry of valid) {
    const tag = entry.tag || config.defaultTag;
    byTag[tag] = (byTag[tag] || 0) + entry.minutes;
  }
  const topTag = Object.keys(byTag).sort((a, b) => byTag[b] - byTag[a])[0] || null;
  return {
    sessions: valid.length,
    excludedSessions: entries.length - valid.length,
    totalMinutes,
    averageMinutes: valid.length === 0 ? 0 : roundToOne(totalMinutes / valid.length),
    byTag,
    topTag,
  };
}

module.exports = { isValid, summarize };
