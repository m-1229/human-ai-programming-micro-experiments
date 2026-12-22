# 范围锁定清单：会话 C

- **会话 ID**：session-c
- **任务**：将 `totalMinutes` 重命名为 `total`，同步报告与测试
- **登记时间**：2026-12-22（串行重放阶段，排队后取得写入权：active）
- **基线**：`main`（已合入串行审查规范与会话 A 的 `longestMinutes`）

## 需求与口径

- 统计字段 `totalMinutes` 改名为 `total`，报告文案由 `总计 ${summary.totalMinutes} 分钟` 改为 `总计 ${summary.total} 分钟`；
- **必须保留**已合入的 `longestMinutes` 字段与报告中的「最长一次」输出；
- 因为字段改名属于跨模块变更，由本会话在当前 `main` 上同时改 `src/stats.js`、`src/report.js` 与对应测试，作为单个原子提交合入。

## 允许修改（白名单）

- `src/stats.js`
- `src/report.js`
- `tests/stats.test.js`
- `tests/report.test.js`

## 禁止修改

- `src/config.js`
- `data/**`
- `package.json`
- `docs/**`
- `scripts/**`

## 验收命令

- `npm test`
- `node src/report.js`
- `node scripts/check-scope.js docs/collaboration/scope-locks/session-c.md`
