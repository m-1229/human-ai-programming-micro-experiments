'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { collect } = require('../src/ingest/collector');
const { aggregate } = require('../src/analytics/aggregator');

const pings = JSON.parse(fs.readFileSync(path.join(__dirname, '..', 'data', 'pings.json'), 'utf8'));

test('联调：采集端输出直接交给统计端，完整跑通并得到预期汇总', () => {
  const summary = aggregate(collect(pings));
  assert.deepEqual(summary, [
    { user_id: 'u_1042', day_utc: '2026-12-20', events: 4, minutes: 70, actions: { focus: 2, break: 1, review: 1 } },
    { user_id: 'u_2087', day_utc: '2026-12-20', events: 1, minutes: 45, actions: { focus: 1 } },
    { user_id: 'u_2087', day_utc: '2026-12-21', events: 1, minutes: 20, actions: { focus: 1 } },
  ]);
});

test('联调：按 UTC 日切分——本地 12-21 00:30+08:00 归入 UTC 12-20', () => {
  const summary = aggregate(collect(pings));
  const u1042 = summary.filter((row) => row.user_id === 'u_1042');
  assert.equal(u1042.length, 1);
  assert.equal(u1042[0].day_utc, '2026-12-20');
  assert.equal(u1042[0].events, 4);
});
