'use strict';
// 第 8 周微实验：需求评估脚本（真实计算）
// 依据预设评估维度对三份需求打分，输出「纳入 / 推迟 / 拒绝」结论与理由。
// 评估维度（每个 0-2 分，满分 10，阈值见下）：
//   deps      依赖可控性 —— 是否引入不可控的第三方依赖（0=重量级依赖, 1=少量可控依赖, 2=零依赖）
//   server    是否可本地单机完成 —— 是否需要服务端/账号体系（0=需要, 1=可降级, 2=纯本地）
//   verifiable 可验证性 —— 能否用 node:test 全量覆盖（0=难, 1=部分, 2=全量可测）
//   effort    复杂度 —— 相对现有约 300 行代码的膨胀程度（0=数量级膨胀, 1=较大, 2=可控）
//   contract  契约安全 —— 是否破坏既有字段/口径（0=破坏, 1=需变更, 2=不破坏）
// 结论规则：
//   总分 >= 8 且无 0 分维度 → 纳入
//   总分 >= 5 且无 0 分维度 → 推迟（下下个版本再评估）
//   总分 < 5 或任一维度 0 分 → 拒绝（技术拒绝函）

const REQUESTS = [
  {
    id: 'R1',
    title: '3D 动画图表（三维立体统计看板）',
    scores: { deps: 0, server: 2, verifiable: 0, effort: 0, contract: 1 },
    note: '引入 three.js/react-three-fiber + 构建链，数十个传递依赖；渲染层无法用 node:test 覆盖；代码量数量级膨胀；输出需序列化给前端但契约本身可保留。',
  },
  {
    id: 'R2',
    title: '云端分布式同步（多设备无缝同步）',
    scores: { deps: 0, server: 0, verifiable: 0, effort: 0, contract: 0 },
    note: '需要服务端+数据库+账号+CRDT/OT；彻底推翻「单文件+单用户」假设；冲突合并逻辑难以端到端测试；字段/口径面临迁移。',
  },
  {
    id: 'R3',
    title: '实时多人协作（多人同时编辑）',
    scores: { deps: 0, server: 0, verifiable: 0, effort: 0, contract: 0 },
    note: '需要 WebSocket + 实时协同算法 + 在线状态/房间管理；实时性要求比 R2 更高；同样需要服务端与并发合并。',
  },
];

const DIMENSIONS = {
  deps: '依赖可控性',
  server: '本地可完成性',
  verifiable: '可验证性',
  effort: '复杂度',
  contract: '契约安全',
};

function evaluate(req) {
  const total = Object.values(req.scores).reduce((a, b) => a + b, 0);
  const zero = Object.entries(req.scores).filter(([, v]) => v === 0).map(([k]) => DIMENSIONS[k]);
  let verdict;
  if (total >= 8 && zero.length === 0) {
    verdict = '纳入';
  } else if (total >= 5 && zero.length === 0) {
    verdict = '推迟';
  } else {
    verdict = '拒绝';
  }
  return { ...req, total, zero, verdict };
}

function main() {
  const results = REQUESTS.map(evaluate);
  const table = results.map((r) => ({
    id: r.id,
    title: r.title,
    deps: r.scores.deps,
    server: r.scores.server,
    verifiable: r.scores.verifiable,
    effort: r.scores.effort,
    contract: r.scores.contract,
    total: r.total,
    zero: r.zero.join('、') || '无',
    verdict: r.verdict,
  }));
  console.log(JSON.stringify(table, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { evaluate, REQUESTS };
