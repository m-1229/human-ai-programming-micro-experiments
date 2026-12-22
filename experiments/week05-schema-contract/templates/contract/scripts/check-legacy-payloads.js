'use strict';

// 用契约校验器逐条检查历史上引发联调崩溃的旧结构，确认它们都被明确拒绝。
// 任何一个被接受都会以退出码 1 结束。

const { validateActivityEvent, assertActivityEvent } = require('../src/contracts/activity-event');

const LEGACY_CASES = [
  {
    name: '模块 A 旧输出：camelCase + 带 +08:00 偏移的 ISO 8601',
    payload: { userId: 'u_1042', occurredAt: '2026-12-20T09:15:00+08:00', action: 'focus', minutes: 25 },
  },
  {
    name: '模块 B 旧假设：snake_case + Unix 秒（number）',
    payload: { user_id: 'u_1042', occurred_at: 1797729300, action: 'focus', minutes: 25 },
  },
  {
    name: '字段名正确但时间戳带 +08:00 偏移（未折算为 UTC）',
    payload: { user_id: 'u_1042', occurred_at: '2026-12-20T09:15:00+08:00', action: 'focus', minutes: 25 },
  },
  {
    name: '合法事件附带未声明字段',
    payload: { user_id: 'u_1042', occurred_at: '2026-12-20T01:15:00Z', action: 'focus', minutes: 25, source: 'ai' },
  },
  {
    name: 'action 不在枚举内 / minutes 越界',
    payload: { user_id: 'u_1042', occurred_at: '2026-12-20T01:15:00Z', action: 'meeting', minutes: 0 },
  },
];

let accepted = 0;
for (const item of LEGACY_CASES) {
  const result = validateActivityEvent(item.payload);
  console.log(`\n[用例] ${item.name}`);
  console.log(`  输入: ${JSON.stringify(item.payload)}`);
  if (result.ok) {
    accepted += 1;
    console.log('  结果: 未被拒绝（不符合预期）');
    continue;
  }
  console.log(`  结果: 已拒绝（${result.errors.length} 条错误）`);
  for (const error of result.errors) {
    const extra = error.params && error.params.additionalProperty ? ` -> ${error.params.additionalProperty}` : '';
    console.log(`    - ${error.instancePath || '/'} ${error.keyword}: ${error.message}${extra}`);
  }
}

console.log('\n[异常路径] 统计端直接收到模块 A 旧输出时抛出的错误：');
try {
  assertActivityEvent(
    { userId: 'u_1042', occurredAt: '2026-12-20T09:15:00+08:00', action: 'focus', minutes: 25 },
    'aggregator'
  );
  accepted += 1;
  console.log('  未被拒绝（不符合预期）');
} catch (error) {
  console.log(`  ${error.name}: ${error.message}`);
}

console.log(`\n[汇总] 旧结构被接受的数量: ${accepted}（期望 0）`);
process.exit(accepted === 0 ? 0 : 1);
