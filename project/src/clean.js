'use strict';

/**
 * 数据清洗核心（零第三方依赖）
 *
 * 输入「脏」数据行数组，按规则做：剔空 → 去重 → 类型规范化 → 字段修剪。
 * 返回固定契约结构 { rows, report }，契约见 project/PRD.md §6。
 */

const DEFAULT_RULES = Object.freeze({
  numericFields: [], // 需要规范化为数字的字段名列表
  keys: null,        // 去重键（字段名数组）；null 表示用整行做键
});

/** 判定一个值是否「为空」：字段缺失 / null / 空串 / 纯空白串 */
function isEmpty(value) {
  if (value === null || value === undefined) return true;
  if (typeof value === 'string' && value.trim() === '') return true;
  return false;
}

/** 判定一行是否全为空 */
function isBlankRow(row) {
  if (row === null || row === undefined) return true;
  if (typeof row !== 'object') return false;
  return Object.values(row).every(isEmpty);
}

/** 规范化单个字段值 */
function normalizeValue(value, field, numericFields) {
  if (typeof value === 'string') {
    value = value.trim();
  }
  if (numericFields.includes(field) && !isEmpty(value)) {
    const n = Number(value);
    if (!Number.isNaN(n)) {
      return n;
    }
  }
  return value;
}

/** 生成去重键 */
function rowKey(row, keys) {
  if (keys && keys.length > 0) {
    return JSON.stringify(keys.map((k) => row[k]));
  }
  return JSON.stringify(row);
}

/**
 * 清洗数据行。
 * @param {Array<Object>} rows 输入行数组
 * @param {{ numericFields?: string[], keys?: string[] }} [rules] 清洗规则
 * @returns {{ rows: Array<Object>, report: object }} 见契约
 */
function clean(rows, rules = {}) {
  const input = Array.isArray(rows) ? rows : [];
  const cfg = { ...DEFAULT_RULES, ...rules };
  const numericFields = cfg.numericFields || [];

  const report = {
    inputCount: input.length,
    removedEmpty: 0,
    removedDuplicate: 0,
    normalized: 0,
    outputCount: 0,
  };

  // F2 剔空
  const nonEmpty = [];
  for (const row of input) {
    if (isBlankRow(row)) {
      report.removedEmpty += 1;
    } else {
      nonEmpty.push(row);
    }
  }

  // F4 类型规范化 + F5 字段修剪
  const seen = new Set();
  const result = [];
  for (const row of nonEmpty) {
    const cleaned = {};
    for (const [k, v] of Object.entries(row)) {
      const before = v;
      const after = normalizeValue(v, k, numericFields);
      if (before !== after) {
        report.normalized += 1;
      }
      cleaned[k] = after;
    }

    // F3 去重
    const key = rowKey(cleaned, cfg.keys);
    if (seen.has(key)) {
      report.removedDuplicate += 1;
    } else {
      seen.add(key);
      result.push(cleaned);
    }
  }

  report.outputCount = result.length;
  return { rows: result, report };
}

module.exports = { clean, isEmpty, isBlankRow, normalizeValue, rowKey, DEFAULT_RULES };
