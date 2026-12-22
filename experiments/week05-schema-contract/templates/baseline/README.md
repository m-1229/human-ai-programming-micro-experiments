# focus-log-calc（第 5 周基线）

课程微实验演示项目。第 5 周新增「活动事件采集与统计」：

- `src/ingest/collector.js`：模块 A（采集端），由 AI 独立生成；把 `data/pings.json` 中的原始打卡记录转为活动事件，字段为 `userId`、`occurredAt`（带 `+08:00` 偏移的 ISO 8601）、`action`、`minutes`。
- `src/analytics/aggregator.js`：模块 B（统计端），由 AI 独立生成；按用户与 UTC 日期汇总，期望输入字段为 `user_id`、`occurred_at`（Unix 秒），输出 `user_id`、`day_utc`、`events`、`minutes`、`actions`。
- `src/integrate.js`：联调入口，采集端产出直接交给统计端。

两个模块各自带有自测夹具，模块内自测均通过；但两模块之间没有共享契约，也从未在同一份数据上联调。

```bash
npm test          # 各模块自己的单元测试
npm run integrate # 联调入口（采集 → 统计）
```
