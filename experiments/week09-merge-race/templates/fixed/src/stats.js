'use strict';

const config = require('./config');

function isValid(entry) {
  return Number.isFinite(entry.minutes) && entry.minutes >= config.minMinutes;
}

function roundToOne(value, digits = 1) {
  return Number(value.toFixed(digits));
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

module.exports = { isValid, summarize, roundToOne };
