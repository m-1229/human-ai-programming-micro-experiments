# 活动事件契约（ActivityEvent）

**契约文件**：[`activity-event.schema.json`](activity-event.schema.json)（JSON Schema draft 2020-12，`additionalProperties: false`）
**校验实现**：[`src/contracts/activity-event.js`](../../src/contracts/activity-event.js)（Ajv 2020，`strict: true`，格式插件 ajv-formats）
**版本**：v1（2026-12-22 冻结）

## 为什么需要它

模块 A（采集端）与模块 B（统计端）由 AI 分别独立生成，各自的自测都通过，但两者对同一份数据的字段命名与时间戳格式做了不同假设：

| 维度 | 模块 A 实际输出（原实现） | 模块 B 假设输入（原实现） | 联调结果 |
| --- | --- | --- | --- |
| 用户字段 | `userId`（camelCase） | `user_id`（snake_case） | `event.user_id` 为 `undefined`，调用 `.trim()` 抛 `TypeError` |
| 时间字段 | `occurredAt`，带 `+08:00` 偏移的 ISO 8601 字符串 | `occurred_at`，Unix 秒（number） | 字段缺失；即便改名也会因 `字符串 * 1000 === NaN` 得到 `Invalid time value` |

这种不一致在各自的单元测试里都不会暴露，直到联调才崩溃——属于「静默不一致」。因此用一份严格的、可执行的 JSON Schema 把字段名、类型、取值范围、时间戳格式固定下来，并让两个模块都在边界上用同一个校验器校验。

## 规范的唯一数据结构

```json
{
  "user_id": "u_1042",
  "occurred_at": "2026-12-20T01:15:00Z",
  "action": "focus",
  "minutes": 25
}
```

- 字段命名：**snake_case**，仅允许 `user_id`、`occurred_at`、`action`、`minutes` 四个键，多一个键也拒绝（`additionalProperties: false`）。
- `user_id`：`^u_[0-9]{4}$`。
- `occurred_at`：UTC 时间，秒精度，`YYYY-MM-DDTHH:mm:ssZ`；不接受 `+08:00` 等本地偏移，也不接受 Unix 秒或毫秒数字。按天汇总一律按 UTC 日切分。
- `action`：`focus` / `break` / `review` 之一。
- `minutes`：1–720 的整数。

## 使用规则

1. **单一事实来源**：字段名与格式只以 `activity-event.schema.json` 为准，模块注释、README、测试夹具不得另行约定。
2. **两端都校验**：采集端在产出每条事件时、统计端在接收每条事件时都调用 `assertActivityEvent(record, source)`；任何一侧不符合契约立即抛 `ContractViolationError`，不再把错误数据传到下游。
3. **先改契约再改代码**：变更字段或格式必须同时修改 schema、校验器、契约测试与两个模块，并在同一个原子提交中完成；禁止先让某一模块「临时兼容」两种命名。
4. **测试夹具必须过契约**：两个模块的单元测试夹具都必须能通过 schema 校验；另有反向用例证明旧结构会被拒绝。
