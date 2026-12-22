'use strict';

const config = require('./config');
const { isValid } = require('./stats');

// 排行规则：分钟数降序；同分按标签码点升序，保证结果稳定。
function compareRank(left, right) {
  if (left.minutes !== right.minutes) return right.minutes - left.minutes;
  if (left.tag < right.tag) return -1;
  if (left.tag > right.tag) return 1;
  return 0;
}

function normalizeLimit(limit) {
  if (!Number.isFinite(limit)) return 0;
  return Math.max(0, Math.floor(limit));
}

// 方案 A（清晰优先）：先用 Map 汇总所有标签，再整体排序后截取前 limit 名。
function topTags(entries, limit = 3) {
  const size = normalizeLimit(limit);
  const totals = new Map();
  for (const entry of entries) {
    if (!isValid(entry)) continue;
    const tag = entry.tag || config.defaultTag;
    totals.set(tag, (totals.get(tag) || 0) + entry.minutes);
  }
  const ranked = Array.from(totals, ([tag, minutes]) => ({ tag, minutes }));
  ranked.sort(compareRank);
  return ranked.slice(0, size);
}

module.exports = { topTags };
