'use strict';

/**
 * 数据清洗 CLI 入口：输入 → 处理 → 输出 的最小端到端闭环。
 *
 * 用法：node src/report.js <输入文件> [输出文件]
 *   - 输入支持 CSV / JSON（按扩展名判断）
 *   - 默认输出到 out/<basename>.clean.<ext>
 *   - 输出前经 contract.assertCleanResult 校验，未验证不落盘
 */

const fs = require('fs');
const path = require('path');
const { clean } = require('./clean');
const { assertCleanResult } = require('./contract');

const ROOT = path.resolve(__dirname, '..');
const DEFAULT_OUT_DIR = path.join(ROOT, 'out');

/** 去掉 UTF-8 BOM */
function stripBom(text) {
  return text.charCodeAt(0) === 0xfeff ? text.slice(1) : text;
}

/** 极简 CSV 解析：支持双引号包裹（内含逗号/换行）、\r\n 与 \n */
function parseCsv(text) {
  const src = stripBom(text);
  const rows = [];
  let field = '';
  let row = [];
  let inQuotes = false;

  for (let i = 0; i < src.length; i++) {
    const ch = src[i];
    if (inQuotes) {
      if (ch === '"') {
        if (src[i + 1] === '"') {
          field += '"';
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field += ch;
      }
    } else if (ch === '"') {
      inQuotes = true;
    } else if (ch === ',') {
      row.push(field);
      field = '';
    } else if (ch === '\n') {
      row.push(field);
      rows.push(row);
      row = [];
      field = '';
    } else if (ch !== '\r') {
      field += ch;
    }
  }
  // 收尾
  if (field !== '' || row.length > 0) {
    row.push(field);
    rows.push(row);
  }

  if (rows.length === 0) return [];
  const header = rows[0];
  return rows.slice(1).map((cells) => {
    const obj = {};
    header.forEach((h, idx) => {
      obj[h] = cells[idx] === undefined ? '' : cells[idx];
    });
    return obj;
  });
}

/** 极简 CSV 序列化 */
function toCsv(rows) {
  if (rows.length === 0) return '';
  const header = Object.keys(rows[0]);
  const esc = (v) => {
    const s = v === null || v === undefined ? '' : String(v);
    return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
  };
  const lines = [header.join(',')];
  for (const row of rows) {
    lines.push(header.map((h) => esc(row[h])).join(','));
  }
  return lines.join('\n') + '\n';
}

/** 根据扩展名解析输入 */
function parseInput(filePath) {
  const text = fs.readFileSync(filePath, 'utf8');
  const ext = path.extname(filePath).toLowerCase();
  if (ext === '.json') {
    const data = JSON.parse(stripBom(text));
    if (!Array.isArray(data)) {
      throw new Error('JSON 顶层必须是对象数组');
    }
    return data;
  }
  return parseCsv(text);
}

/** 根据扩展名序列化输出 */
function serialize(rows, filePath) {
  const ext = path.extname(filePath).toLowerCase();
  if (ext === '.json') {
    return JSON.stringify(rows, null, 2) + '\n';
  }
  return toCsv(rows);
}

/** 主流程 */
function run(inputPath, outputPath, rules = {}) {
  const rows = parseInput(inputPath);
  const result = clean(rows, rules);

  // F7 验收契约校验：未验证不落盘
  assertCleanResult(result);

  const outPath =
    outputPath ||
    path.join(
      DEFAULT_OUT_DIR,
      `${path.basename(inputPath, path.extname(inputPath))}.clean${path.extname(inputPath)}`
    );
  fs.mkdirSync(path.dirname(outPath), { recursive: true });
  fs.writeFileSync(outPath, serialize(result.rows, outPath), 'utf8');

  const r = result.report;
  const summary = [
    `输入 ${r.inputCount} 行`,
    `剔除空行 ${r.removedEmpty}`,
    `去重 ${r.removedDuplicate}`,
    `规范化 ${r.normalized} 个字段`,
    `输出 ${r.outputCount} 行`,
  ].join('，');
  // eslint-disable-next-line no-console
  console.log(summary);
  // eslint-disable-next-line no-console
  console.log(`已写入 ${path.relative(ROOT, outPath)}`);
  return { rows: result.rows, report: r, outputPath: outPath };
}

module.exports = {
  run,
  parseInput,
  parseCsv,
  toCsv,
  serialize,
  stripBom,
  ROOT,
  DEFAULT_OUT_DIR,
};

// 直接执行（node src/report.js <input>）
if (require.main === module) {
  const [, , input] = process.argv;
  if (!input) {
    // eslint-disable-next-line no-console
    console.error('用法：node src/report.js <输入文件> [输出文件]');
    process.exit(1);
  }
  run(input, process.argv[3]);
}
