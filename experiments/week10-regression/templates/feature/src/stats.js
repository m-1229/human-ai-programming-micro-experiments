'use strict';

const config = require('./config');

// 注意：此版本为 MR 待评审版本，有意改动了 isValid 的判空逻辑，
// 用于触发回归套件的非法边界用例失败（详见 MR 评审记录）。
function isValid(entry) {
  // BUG：把 Number.isFinite 放宽为 !isNaN，导致字符串 '30' 被当作有效分钟数
  return !Number.isNaN(entry.minutes) && entry.minutes >= config.minMinutes;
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
  return {
    sessions: valid.length,
    excludedSessions: entries.length - valid.length,
    totalMinutes,
    averageMinutes: valid.length === 0 ? 0 : roundToOne(totalMinutes / valid.length),
    byTag,
  };
}

module.exports = { isValid, summarize };
