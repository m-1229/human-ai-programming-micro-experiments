#!/usr/bin/env node
'use strict';

// 清晰度指标统计：仅做词法级近似（去除注释与字符串后统计），用于同一风格两份实现的横向对比。
// 指标定义见 docs/reviews/plan-review-criteria.md。

const fs = require('node:fs');
const path = require('node:path');

function parseArgs(argv) {
  const args = { file: null, out: null };
  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    if (token === '--out') args.out = argv[++index];
    else if (token === '--help' || token === '-h') args.help = true;
    else if (!token.startsWith('--') && !args.file) args.file = token;
  }
  return args;
}

function stripNoise(source) {
  let out = '';
  let index = 0;
  let state = 'code';
  while (index < source.length) {
    const ch = source[index];
    const next = source[index + 1];
    if (state === 'code') {
      if (ch === '/' && next === '/') { state = 'line'; out += '  '; index += 2; continue; }
      if (ch === '/' && next === '*') { state = 'block'; out += '  '; index += 2; continue; }
      if (ch === "'") { state = 'single'; out += ' '; index += 1; continue; }
      if (ch === '"') { state = 'double'; out += ' '; index += 1; continue; }
      if (ch === '`') { state = 'template'; out += ' '; index += 1; continue; }
      out += ch;
      index += 1;
      continue;
    }
    if (state === 'line') {
      if (ch === '\n') { state = 'code'; out += '\n'; } else { out += ' '; }
      index += 1;
      continue;
    }
    if (state === 'block') {
      if (ch === '*' && next === '/') { state = 'code'; out += '  '; index += 2; continue; }
      out += ch === '\n' ? '\n' : ' ';
      index += 1;
      continue;
    }
    if (ch === '\\') { out += '  '; index += 2; continue; }
    const closing = state === 'single' ? "'" : state === 'double' ? '"' : '`';
    if (ch === closing) { state = 'code'; out += ' '; index += 1; continue; }
    out += ch === '\n' ? '\n' : ' ';
    index += 1;
  }
  return out;
}

function countLines(source) {
  const lines = source.replace(/\r\n/g, '\n').split('\n');
  if (lines.length > 0 && lines[lines.length - 1] === '') lines.pop();
  let blankLines = 0;
  let commentLines = 0;
  let sloc = 0;
  let inBlock = false;
  let maxIndentLevel = 0;

  for (const raw of lines) {
    const trimmed = raw.trim();
    if (trimmed === '') { blankLines += 1; continue; }
    if (inBlock) {
      commentLines += 1;
      if (trimmed.includes('*/')) inBlock = false;
      continue;
    }
    if (trimmed.startsWith('//')) { commentLines += 1; continue; }
    if (trimmed.startsWith('/*')) {
      commentLines += 1;
      if (!trimmed.includes('*/')) inBlock = true;
      continue;
    }
    sloc += 1;
    const leading = raw.match(/^[ \t]*/)[0].replace(/\t/g, '  ').length;
    maxIndentLevel = Math.max(maxIndentLevel, Math.floor(leading / 2));
  }
  return { totalLines: lines.length, sloc, commentLines, blankLines, maxIndentLevel };
}

function analyze(filePath) {
  const source = fs.readFileSync(filePath, 'utf8').replace(/\r\n/g, '\n');
  const code = stripNoise(source);
  const lineStats = countLines(source);
  const functionNames = Array.from(
    code.matchAll(/\bfunction\s+([A-Za-z_$][\w$]*)\s*\(/g),
    (match) => match[1],
  );
  const exportsMatch = code.match(/module\.exports\s*=\s*\{([^}]*)\}/);
  const exportedNames = exportsMatch
    ? exportsMatch[1].split(',').map((item) => item.trim()).filter(Boolean)
    : [];
  const decisionMatches = code.match(/\b(?:if|for|while|case|catch)\b|&&|\|\||\?\?|\?(?![.?])/g) || [];
  return {
    file: path.basename(filePath),
    ...lineStats,
    functionCount: functionNames.length,
    functionNames,
    exportedNames,
    decisionPoints: decisionMatches.length,
  };
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.help || !args.file) {
    console.log('用法: node scripts/clarity-metrics.js <文件> [--out <json路径>]');
    process.exit(args.help ? 0 : 1);
  }
  const metrics = analyze(args.file);
  console.log(`file: ${metrics.file}`);
  console.log(`totalLines: ${metrics.totalLines}`);
  console.log(`sloc: ${metrics.sloc}`);
  console.log(`commentLines: ${metrics.commentLines}`);
  console.log(`blankLines: ${metrics.blankLines}`);
  console.log(`functionCount: ${metrics.functionCount} (${metrics.functionNames.join(', ') || '无'})`);
  console.log(`exportedNames: ${metrics.exportedNames.join(', ') || '无'}`);
  console.log(`decisionPoints: ${metrics.decisionPoints}`);
  console.log(`maxIndentLevel: ${metrics.maxIndentLevel}`);
  if (args.out) {
    fs.mkdirSync(path.dirname(path.resolve(args.out)), { recursive: true });
    fs.writeFileSync(args.out, `${JSON.stringify(metrics, null, 2)}\n`, 'utf8');
    console.log(`已写入 ${args.out}`);
  }
}

if (require.main === module) main();

module.exports = { analyze, stripNoise, countLines };
