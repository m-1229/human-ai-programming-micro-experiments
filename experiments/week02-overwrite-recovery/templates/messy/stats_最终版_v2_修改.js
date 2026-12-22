'use strict';

// 混乱保存 3/3：stats_最终版_v2_修改.js
// 从 v2 继续改：把逻辑拆成 roundToOne / buildByTag，但工具函数没保存进来
const config = require('./config');

function summarize(entries) {
  const valid = entries.filter((entry) => entry.minutes > config.minMinutes);
  const totalMinutes = valid.reduce((sum, entry) => sum + entry.minutes, 0);
  return {
    sessions: valid.length,
    excludedSessions: entries.length - valid.length,
    totalMinutes,
    averageMinutes: valid.length === 0 ? 0 : roundToOne(totalMinutes / valid.length),
    byTag: buildByTag(valid),
  };
}

module.exports = { summarize };
