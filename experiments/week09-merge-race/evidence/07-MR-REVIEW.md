# MR 评审清单：feature/arg-type + feature/default-param 合并评审

> 第 9 周微实验「静默冲突与集成陷阱」的评审记录。
> 两分支各自改动 `src/stats.js` 的不同行，`git merge` **文本层自动合并、无冲突**，
> 但合并后 `roundToOne` 的定义与调用方实参类型**语义矛盾**，自动化测试触发静默逻辑错误。
> 本清单记录「合并后测试失败 → 评审拦截 → 定位根因 → 修复 → 全绿」的完整过程。

## 1. 背景

- 源分支 A：`feature/arg-type`，改 `src/stats.js` 第 25 行——把 `roundToOne(...)` 的**实参类型**从数字改为字符串（`String(totalMinutes / valid.length)`），声称「统一用字符串传参」。
- 源分支 B：`feature/default-param`，改 `src/stats.js` 第 9–11 行——给 `roundToOne` 增加**默认参数** `digits = 1`，并把函数体改为 `Number(value.toFixed(digits))`，声称「让舍入精度可配置」。
- 目标分支：`main`。

## 2. 静默冲突（语义层，文本层不可见）

- 两分支改动落在 `src/stats.js` 的**不同行**（A 改第 25 行调用侧，B 改第 9–11 行定义侧），`git merge` 三路合并在文本上**无冲突**，自动合并成功。
- 但合并后语义矛盾：`roundToOne` 定义（B 版）依赖 `value.toFixed(digits)`，要求 `value` 是**数字**；而调用侧（A 版）传入的是**字符串** `'33.125'`。字符串没有 `toFixed` 方法，运行时抛 `TypeError: value.toFixed is not a function`。

## 3. 评审意见

### 意见 1（阻断）— 实参类型与默认参数版本不兼容，合并后抛 TypeError

- 位置：`src/stats.js` `roundToOne` 定义（B 版）与 `summarize` 第 25 行调用（A 版）。
- 问题：A 分支传字符串、B 分支用 `Number(value.toFixed(digits))`，合并后 `'33.125'.toFixed(1)` 抛 `TypeError`。这是**静默冲突**——`git merge` 无冲突，但程序语义已坏，只能靠自动化测试捕获。
- 证据：合并后 `npm test` / `npm run regression` 真实失败（`TypeError: value.toFixed is not a function`）。
- 处理意见：**阻断合并**，统一口径后重新提交。

### 意见 2（建议）— 统一舍入口径，避免「字符串/数字」双轨

- 问题：A 分支「传字符串」与 B 分支「toFixed 数字」是两套互斥的舍入口径。既有约定（AGENTS.md 4.1）明确 `averageMinutes` 四舍五入保留 1 位小数、为数字。
- 处理意见：保留 B 的「默认参数 digits」这个有价值的可配置性，但**调用侧仍传数字**（回退 A 的字符串化），`roundToOne` 用 `Number(value.toFixed(digits))` 保持返回数字、默认 1 位。

### 意见 3（建议，非阻断）— 补充「精度可配置」的正向用例

- 位置：`tests/`。
- 问题：B 分支新增了 `digits` 默认参数，但缺一个「digits=2 时返回 33.13」的正向断言，导致该能力未被锁定。
- 处理意见：补一条 `roundToOne(33.125, 2) === 33.13` 的用例。

## 4. 采纳与修改证据

| 意见 | 采纳情况 | 修改 | 证据 |
| --- | --- | --- | --- |
| 意见 1 | 采纳（阻断） | 调用侧回退为数字实参 `roundToOne(totalMinutes / valid.length)` | 合并后 `npm test` 全绿 |
| 意见 2 | 采纳 | 保留 `digits = 1` 默认参数 + `Number(value.toFixed(digits))`，口径统一为数字 | `templates/fixed/src/stats.js` |
| 意见 3 | 采纳 | 补 `roundToOne(33.125, 2) === 33.13` 断言 | 见 `tests/stats.test.js` 增补 |

## 5. 结论

- 评审前：`git merge` **无冲突**（文本层），但合并后 `npm test` 真实 `TypeError`，回归套件红。
- 评审后：按意见 1 回退字符串实参、保留默认参数，合并后全量测试全绿（单测 + 回归）。
- 教训：**「能自动合并」≠「语义正确」**；文本层无冲突的合并仍可能产生静默逻辑错误，必须靠自动化测试 + 评审清单双重拦截。
