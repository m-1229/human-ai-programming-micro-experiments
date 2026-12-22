'use strict';

// 范围锁定检查器（零第三方依赖）：
//   node scripts/check-scope.js docs/collaboration/scope-locks/session-a.md
// 读取清单中「## 允许修改」小节里的 `路径` 列表，与 `git status --porcelain`
// 的全部变更路径比对；出现任何白名单之外的路径即列出并退出码 1。

const fs = require('node:fs');
const { execFileSync } = require('node:child_process');

const manifestPath = process.argv[2];
if (!manifestPath) {
  console.error('用法: node scripts/check-scope.js <scope-lock-manifest.md>');
  process.exit(2);
}

const lines = fs.readFileSync(manifestPath, 'utf8').split(/\r?\n/);
const allowed = [];
let inAllowSection = false;
for (const line of lines) {
  if (/^##\s+允许修改/.test(line)) {
    inAllowSection = true;
    continue;
  }
  if (/^##\s+/.test(line)) {
    inAllowSection = false;
    continue;
  }
  if (inAllowSection && /^\s*-\s+/.test(line)) {
    const match = line.match(/`([^`]+)`/);
    if (match) allowed.push(match[1]);
  }
}

if (allowed.length === 0) {
  console.error(`[scope] 清单 ${manifestPath} 中没有解析到任何允许修改的路径`);
  process.exit(2);
}

const status = execFileSync('git', ['status', '--porcelain'], { encoding: 'utf8' });
const changed = status
  .split(/\r?\n/)
  .filter((line) => line.trim().length > 0)
  .map((line) => {
    let p = line.slice(3).trim();
    if (p.includes(' -> ')) p = p.split(' -> ').pop();
    if (p.startsWith('"') && p.endsWith('"')) p = p.slice(1, -1);
    return p;
  });

const allowedSet = new Set(allowed);
const violations = changed.filter((p) => !allowedSet.has(p));

console.log(`[scope] 清单: ${manifestPath}`);
console.log(`[scope] 允许修改: ${allowed.join(', ')}`);
console.log(`[scope] 当前变更: ${changed.length === 0 ? '(无)' : changed.join(', ')}`);
if (violations.length > 0) {
  console.error(`[scope] 越界路径（${violations.length}）: ${violations.join(', ')}`);
  console.error('[scope] 结果: 拒绝——存在白名单之外的变更');
  process.exit(1);
}
console.log(`[scope] 结果: 通过——全部 ${changed.length} 个变更均在白名单内`);
