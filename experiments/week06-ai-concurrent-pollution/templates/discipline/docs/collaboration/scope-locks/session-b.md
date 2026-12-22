# 范围锁定清单：会话 B

- **会话 ID**：session-b
- **任务**：为汇总结果新增「单次最高」字段 `maxMinutes`（对全部原始记录取最大值）
- **登记时间**：2026-12-22（串行重放阶段，排队后取得写入权：active，随后在审查门被拒绝）
- **基线**：`main`（已合入串行审查规范；该会话的提案在基线旧版本上提前生成）

## 需求与口径

- 字段名 `maxMinutes`；对**全部原始记录**（含被剔除的无效记录）取最大值，无记录时为 `0`；
- 报告追加 `单次最高 <maxMinutes> 分钟。`；
- 注意：本清单由会话 B 自行填写，其口径与已合入的 `longestMinutes`（仅有效记录）冲突，且计划把 `excludedSessions` 改名为 `skippedSessions`——违反 R4，审查时应拒绝。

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
- `node scripts/check-scope.js docs/collaboration/scope-locks/session-b.md`
