# focus-log-calc（第 5 周：JSON Schema 契约）

课程微实验演示项目。第 5 周新增「活动事件采集与统计」联调，并用严格的 JSON Schema 契约排除字段命名与时间戳格式的静默不一致。

- **契约（单一事实来源）**：`docs/contracts/activity-event.schema.json`（JSON Schema draft 2020-12，`additionalProperties: false`），说明见 `docs/contracts/README.md`。
- **契约校验器**：`src/contracts/activity-event.js`（Ajv 2020 严格模式 + ajv-formats），导出 `validateActivityEvent` 与 `assertActivityEvent`。
- **模块 A 采集端** `src/ingest/collector.js`：输出 `user_id`（snake_case）与 `occurred_at`（UTC、秒精度、以 `Z` 结尾）；每条产出都经过契约校验。
- **模块 B 统计端** `src/analytics/aggregator.js`：接收前先用同一契约校验，再按 `user_id` 与 UTC 日期汇总。
- **联调入口** `src/integrate.js`：采集端产出直接交给统计端，输出 `out/activity-summary.json`。

```bash
npm install          # 仅契约阶段新增 ajv@8.20.0 / ajv-formats@3.0.1
npm test             # 单元测试 + 契约测试 + 联调测试
npm run integrate    # 联调入口（采集 → 统计）
npm run contract:probe  # 证明旧结构（camelCase / Unix 秒 / +08:00 偏移 / 多余字段）全部被拒绝
```
