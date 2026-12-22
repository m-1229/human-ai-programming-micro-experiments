'use strict';

const config = require('./config');
const { isValid } = require('./stats');

function normalizeLimit(limit) {
  if (!Number.isFinite(limit)) return 0;
  return Math.max(0, Math.floor(limit));
}

// 二分查找插入位置：保持 best 按分钟数降序、同分按标签码点升序。
function findInsertIndex(best, candidate) {
  let low = 0;
  let high = best.length;
  while (low < high) {
    const mid = (low + high) >> 1;
    const current = best[mid];
    const before = current.minutes > candidate.minutes
      || (current.minutes === candidate.minutes && current.tag < candidate.tag);
    if (before) low = mid + 1;
    else high = mid;
  }
  return low;
}

// 方案 B（性能优先）：汇总后用有界有序数组只保留前 limit 名，
// 当标签种类远多于 limit 时，避免对全部标签做 O(T log T) 排序。
// 不变量：best 始终按 compare 顺序排列且长度不超过 size。
function topTags(entries, limit = 3) {
  const size = normalizeLimit(limit);
  if (size === 0) return [];

  const totals = new Map();
  for (const entry of entries) {
    if (!isValid(entry)) continue;
    const tag = entry.tag || config.defaultTag;
    totals.set(tag, (totals.get(tag) || 0) + entry.minutes);
  }

  const best = [];
  for (const [tag, minutes] of totals) {
    if (best.length === size) {
      const last = best[best.length - 1];
      if (minutes < last.minutes) continue;
      if (minutes === last.minutes && tag >= last.tag) continue;
    }
    const index = findInsertIndex(best, { tag, minutes });
    best.splice(index, 0, { tag, minutes });
    if (best.length > size) best.pop();
  }
  return best;
}

module.exports = { topTags };
