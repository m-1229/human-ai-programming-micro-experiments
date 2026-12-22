'use strict';

// 混乱保存 2/3：stats_最终版_v2.js
// 又「优化」了两处：阈值改成严格大于、平均值改成四舍五入取整
const config = require('./config');

function isValid(entry) {
  return Number.isFinite(entry.minutes) && entry.minutes > config.minMinutes;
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
    excludedSessions: entries.length - valid.length,
    totalMinutes,
    averageMinutes: valid.length === 0 ? 0 : Math.round(totalMinutes / valid.length),
    byTag,
  };
}

module.exports = { isValid, summarize };
