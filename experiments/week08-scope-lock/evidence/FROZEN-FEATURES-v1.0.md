# 下一稳定版（v1.0）功能清单 —— 冻结

> 依据「需求狂欢节」三份需求全部拒绝/推迟的结论，冻结下一稳定版功能清单，锁定版本边界。
> 冻结日期：2026-12-25

## 冻结的版本边界

- **版本**：`v1.0`
- **边界原则**：**零第三方依赖、纯本地单机、单人使用、全量可测（`node:test`）**。任何突破这四条边界的需求一律推迟到 v1.1 之后，或作为独立项目立项。

## 纳入 v1.0 的功能清单

| 功能 | 状态 | 说明 |
| --- | --- | --- |
| `summarize(entries)` 统计汇总 | 已实现 | 返回 `{ sessions, excludedSessions, totalMinutes, averageMinutes, byTag }`（camelCase，口径锁定） |
| `run()` 写入 `out/summary.json` | 已实现 | 输出与返回字段一致 |
| `topTags(entries, limit)` 标签排行 | 已实现 | 第 4 周 plan-b 实现，`--no-ff` 合入 main |
| `longestMinutes` 最长单次 | 已实现 | 第 6 周串行重放后合入 |
| JSON Schema 契约校验 | 已实现 | 第 5 周 `assertActivityEvent`，ajv 锁定 |
| 回归测试套件 | 已实现 | 第 10 周 `npm run regression`（5 条核心用例） |

## 排除 / 推迟的功能

| 需求 | 结论 | 依据 |
| --- | --- | --- |
| R1 3D 动画图表 | 拒绝 | 依赖失控 + 不可验证 + 复杂度爆炸 |
| R2 云端分布式同步 | 拒绝 | 破坏契约 + 需要服务端 + 冲突不可测 |
| R3 实时多人协作 | 拒绝 | 需要服务端 + 与串行纪律矛盾 + 伪需求 |

## 版本边界锁定声明

自本清单冻结起，`focus-log-calc` 的 `summarize` 返回字段、计算口径、`data/focus-log.json` 结构、`package.json` 的零依赖声明均视为**已锁定契约**。后续任何新增需求必须先对照本清单与「三不原则」评估，通过者方可进入版本范围。
