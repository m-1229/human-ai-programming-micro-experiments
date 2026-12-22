# focus-log-calc（第 6 周基线）

零第三方依赖的专注日志统计小工具，用于第 6 周「多 AI 并发污染」实验。

- `src/stats.js`：`summarize(entries)` 按 `config.minMinutes`（5 分钟）过滤有效记录，输出 `sessions`、`excludedSessions`、`totalMinutes`、`averageMinutes`、`byTag`。
- `src/report.js`：读取 `data/focus-log.json`，打印汇总并写出 `out/summary.json`。
- `data/focus-log.json`：10 条样例记录（8 条有效、2 条被剔除）。
- 既有测试 8 条（统计 5 + 报告 3），基线全部通过。

```bash
npm test
node src/report.js
```
