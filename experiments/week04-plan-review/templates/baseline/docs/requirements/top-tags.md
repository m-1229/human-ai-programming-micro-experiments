# 新需求：标签排行 Top-K 接口 `topTags`

> 本文件与 [`docs/reviews/plan-review-criteria.md`](../reviews/plan-review-criteria.md) 一起，在创建 `feature/plan-a`、`feature/plan-b` 两条实现分支之前提交到 `main`。

## 背景

`focus-log-calc` 目前只输出总体汇总（有效条数、总分钟数、平均值、按标签汇总）。用户希望直接看到「投入时间最多的前几个标签」，用于每周复盘。真实使用中标签数量会随记录增长，因此需要评估不同实现方案在大量标签场景下的性能，以及代码是否足够清晰、便于后续维护。

## 接口契约

在 `src/rank.js` 中新增并导出：

```js
topTags(entries, limit = 3) -> Array<{ tag: string, minutes: number }>
```

规则：

1. **有效性过滤**：仅统计 `src/stats.js` 的 `isValid(entry)` 判定为有效的记录（`minutes` 为有限数且 `>= config.minMinutes`，当前为 5，包含边界 5）。
2. **标签归一**：`entry.tag` 为空（`''`、`null`、`undefined`）时归入 `config.defaultTag`（当前为 `'未分类'`）。
3. **聚合**：同一标签的有效记录分钟数累加，得到 `{ tag, minutes }`。
4. **排序**：`minutes` 降序；`minutes` 相同时按 `tag` 的 UTF-16 码点升序（即 `a.tag < b.tag ? -1 : a.tag > b.tag ? 1 : 0`），确保结果稳定可复现。
5. **截断**：`limit` 默认 3；`limit` 为有限数时向下取整后截取前 `limit` 名；`limit <= 0`、`NaN`、`Infinity` 等非正或非有限值返回空数组 `[]`；`limit` 大于标签种类数时返回全部排行。
6. **纯函数**：不修改入参 `entries` 及其元素；返回新数组与新对象，每项只含 `tag`、`minutes` 两个字段。
7. **边界**：空数组返回 `[]`；所有记录都无效时返回 `[]`。

## 非功能约束

- 零第三方依赖（仅使用 Node.js 内置模块）。
- 不修改现有 `summarize` / `report` 的对外行为，现有测试必须继续全部通过。
- 不修改基线契约测试 `tests/rank.contract.test.js`（两条方案分支共用同一套验收标准）。

## 验收标准

- `tests/rank.contract.test.js` 全部通过（行为正确性硬门槛）。
- `tests/stats.test.js`、`tests/report.test.js` 回归全部通过。
- 性能与清晰度按预注册的 [`docs/reviews/plan-review-criteria.md`](../reviews/plan-review-criteria.md) 测量和评审。

## 不在本次范围

- 不修改 `src/report.js` 的命令行输出（排行接口先作为库函数交付）。
- 不做缓存、流式读取或持久化索引。
- 不对非法 `limit` 抛异常。
