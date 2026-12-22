# 范围锁定清单：会话 A

- **会话 ID**：session-a
- **任务**：为汇总结果新增「最长一次专注」字段 `longestMinutes`，并在报告中展示
- **登记时间**：2026-12-22（串行重放阶段，写入权：active）
- **基线**：`main`（已合入串行审查规范）

## 需求与口径

- 字段名固定为 `longestMinutes`，不得使用其他别名；
- 只在**有效记录**（`minutes >= config.minMinutes`）中取最大值；没有有效记录时为 `0`；
- 报告在原有汇总行后追加 ` 最长一次 <longestMinutes> 分钟。`；
- 不改变既有字段 `sessions`、`excludedSessions`、`totalMinutes`、`averageMinutes`、`byTag` 的名字与取值。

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
- 其他会话的范围锁定清单

## 验收命令

- `npm test`
- `node src/report.js`
- `node scripts/check-scope.js docs/collaboration/scope-locks/session-a.md`
