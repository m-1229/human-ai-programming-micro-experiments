# focus-log-calc

第 2 周微实验「混乱保存覆盖丢失与 Git 受控恢复」使用的演示仓库：一个零第三方依赖的专注日志统计小工具。

## 环境

- Node.js 22+（本次实测 v22.23.4）

## 运行

```bash
node src/report.js      # 读取 data/focus-log.json，打印汇总并写出 out/summary.json
node --test --test-reporter=spec      # 运行全部验收测试
```

预期终端输出：

```text
专注时长统计
有效记录 8 条（剔除 2 条），总计 265 分钟，平均 33.1 分钟/条。
已写入 out/summary.json
```

## 统计口径

- 分钟数 >= `src/config.js` 中 `minMinutes`（当前为 5，含等于）的记录计入汇总，其余剔除。
- `averageMinutes` 四舍五入保留 1 位小数。

## 输出契约（`out/summary.json`）

| 字段 | 类型 | 含义 |
| --- | --- | --- |
| `sessions` | number | 有效记录条数 |
| `excludedSessions` | number | 被阈值剔除的条数 |
| `totalMinutes` | number | 有效记录总分钟数 |
| `averageMinutes` | number | 有效记录平均分钟数，保留 1 位小数 |
| `byTag` | object | 各标签总分钟数 |
