'use strict';

// 联调入口：采集端产出事件 → 统计端按用户/UTC 日期汇总 → 打印并写出汇总文件。
// 两个模块由 AI 分别独立生成，此前从未在同一份数据上联调过。

const fs = require('node:fs');
const path = require('node:path');
const { collect } = require('./ingest/collector');
const { aggregate } = require('./analytics/aggregator');

const pingsPath = path.join(__dirname, '..', 'data', 'pings.json');
const pings = JSON.parse(fs.readFileSync(pingsPath, 'utf8'));

const events = collect(pings);
const summary = aggregate(events);

const outDir = path.join(__dirname, '..', 'out');
fs.mkdirSync(outDir, { recursive: true });
fs.writeFileSync(path.join(outDir, 'activity-summary.json'), JSON.stringify(summary, null, 2) + '\n', 'utf8');

console.log('用户 | UTC 日期 | 事件数 | 分钟 | 活动分布');
for (const row of summary) {
  const actions = Object.entries(row.actions)
    .sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0))
    .map(([name, count]) => `${name}:${count}`)
    .join(',');
  console.log(`${row.user_id} | ${row.day_utc} | ${row.events} | ${row.minutes} | ${actions}`);
}
