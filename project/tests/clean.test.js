'use strict';

const { test } = require('node:test');
const assert = require('node:assert/strict');

const {
  clean,
  isEmpty,
  isBlankRow,
  normalizeValue,
  rowKey,
} = require('../src/clean');
const { assertCleanResult, ContractViolationError } = require('../src/contract');
const { parseCsv, toCsv, parseInput, serialize, stripBom } = require('../src/report');

// 用例 1：空值判定四类（缺失/null/空串/空白串）
test('isEmpty 覆盖四类空值', () => {
  assert.equal(isEmpty(null), true);
  assert.equal(isEmpty(undefined), true);
  assert.equal(isEmpty(''), true);
  assert.equal(isEmpty('   '), true);
  assert.equal(isEmpty('x'), false);
  assert.equal(isEmpty(0), false);
});

// 用例 2：整行全空被剔除
test('clean 剔除全空行', () => {
  const rows = [
    { a: '1', b: '2' },
    { a: '', b: '  ' },
    { a: '3', b: '4' },
  ];
  const { rows: out, report } = clean(rows);
  assert.equal(out.length, 2);
  assert.equal(report.removedEmpty, 1);
});

// 用例 3：去重（整行键）保留首次出现
test('clean 按整行去重保留首次出现', () => {
  const rows = [
    { name: 'Alice', minutes: 40 },
    { name: 'Alice', minutes: 40 },
    { name: 'Bob', minutes: 25 },
  ];
  const { rows: out, report } = clean(rows);
  assert.equal(out.length, 2);
  assert.equal(report.removedDuplicate, 1);
});

// 用例 4：数字规范化 + 字段修剪
test('clean 数字规范化并修剪字符串', () => {
  const rows = [{ name: '  Alice  ', minutes: '40' }];
  const { rows: out, report } = clean(rows, { numericFields: ['minutes'] });
  assert.equal(out[0].name, 'Alice');
  assert.equal(out[0].minutes, 40);
  assert.equal(typeof out[0].minutes, 'number');
  assert.equal(report.normalized, 2);
});

// 用例 5：计数不变量 + 空输入不崩溃
test('clean 空输入返回空结果且不抛异常', () => {
  const { rows, report } = clean([]);
  assert.deepEqual(rows, []);
  assert.equal(report.inputCount, 0);
  assert.equal(report.outputCount, 0);
});

// 用例 6：契约校验守恒，违规抛错
test('assertCleanResult 校验计数守恒', () => {
  const result = clean([{ a: '1' }, { a: '' }]);
  assert.equal(assertCleanResult(result), true);
  const bad = { rows: [], report: { inputCount: 5, removedEmpty: 0, removedDuplicate: 0, outputCount: 0 } };
  assert.throws(() => assertCleanResult(bad), ContractViolationError);
});

// 用例 7：CSV 解析兼容 BOM/引号内逗号/CRLF
test('parseCsv 处理 BOM、引号内逗号与 CRLF', () => {
  const csv = '\ufeffname,note\r\n"Alice","a,b"\r\nBob,plain';
  const rows = parseCsv(csv);
  assert.equal(rows.length, 2);
  assert.equal(rows[0].note, 'a,b');
  assert.equal(rows[0].name, 'Alice');
});

// 用例 8：CSV 往返序列化
test('toCsv 序列化可还原字段', () => {
  const rows = [{ name: 'Alice', note: 'a,b' }];
  const csv = toCsv(rows);
  const back = parseCsv(csv);
  assert.deepEqual(back, rows);
});

// 用例 9：端到端 —— 真实脏 CSV → 干净输出（含报告计数）
test('端到端：脏 CSV 清洗后计数正确', () => {
  const input = require('path').join(__dirname, '..', 'data', 'raw-sample.csv');
  const rows = parseInput(input);
  const { rows: out, report } = clean(rows, { numericFields: ['minutes'] });
  assert.equal(report.inputCount, 7);
  assert.equal(report.removedEmpty, 1); // "  " 全空行
  assert.equal(out.length, report.outputCount);
  assert.equal(out.length, 7 - 1 - report.removedDuplicate);
  // 去重后应存在 Alice 去重（第一行 "  Alice  " 与第三行 Alice 规范化后相同）
  assert.equal(report.removedDuplicate, 1);
});
