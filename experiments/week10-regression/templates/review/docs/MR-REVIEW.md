# MR 评审记录：feature/robustness — isValid 判空逻辑收紧

> 本记录演示规范的 MR（Merge Request）评审流程：用「分支 + 评审记录文档」模拟真实 MR，
> 评审意见不少于 2 处实质内容，并保留采纳与修改的完整证据（真实终端输出见 `evidence/`）。
> 本仓库为单人仓库，无真实 MR 平台，故以「本地分支 + 本评审文档 + 真实 diff/测试日志」等价复现。

## 1. 背景

- 源分支：`feature/robustness`（基线 `main` 的 `cef...` 之上新建）
- 目标分支：`main`
- 变更内容：改动 `src/stats.js` 的 `isValid()`，声称「收紧分钟数判空逻辑，防止异常值污染汇总」。
- 作者：Wardell（模拟）

## 2. 评审意见（至少 2 处实质内容）

### 意见 1（阻断）— 判空逻辑实际被放宽而非收紧，引入类型混淆回归

- 位置：`src/stats.js` `isValid()`。
- 问题：把 `Number.isFinite(entry.minutes)` 改成了 `!Number.isNaN(entry.minutes)`。后者对字符串 `'30'` 返回 `true`
  （`!Number.isNaN('30')` 为 `true`，因为 `'30'` 不是 NaN），随后 `'30' >= 5` 会做隐式字符串→数字比较也为真，
  于是字符串分钟数被错误地当作有效记录计入汇总。这与「收紧判空」的目标相反，构成类型混淆回归。
- 证据：回归套件用例「回归-非法边界：NaN/字符串/负数 minutes 均视为无效记录」真实失败，见 `evidence/02-*`。
- 处理意见：**必须修复后重新提交**；改用 `Number.isFinite(entry.minutes)`。

### 意见 2（建议）— 补充非数值输入的单测，固化边界行为

- 位置：`tests/` 回归套件。
- 问题：基线单测未覆盖「字符串数字 / NaN / 负数」这类非法边界，正是这个缺口让上述回归未被既有测试捕获。
- 处理意见：回归套件应显式断言 `isValid({minutes:'30'}) === false`、`isValid({minutes:NaN}) === false`、
  `isValid({minutes:-1}) === false`，把边界行为写成契约，防止再次放宽。

### 意见 3（建议，非阻断）— 保持 `isValid` 只做「判定」不掺入业务口径

- 位置：同上。
- 问题：`isValid` 目前把「数值合法性」与「阈值 >= minMinutes」耦合在一个函数里，未来若要区分「非法输入」与
  「合法但低于阈值被剔除」两种原因，需要拆分。
- 处理意见：本次可不动，后续若出现区分需求再重构；建议在代码注释里注明「>= 5 为有效（含等于）」。

## 3. 采纳与修改证据

| 意见 | 采纳情况 | 修改 | 证据 |
| --- | --- | --- | --- |
| 意见 1 | 采纳（阻断） | `isValid` 恢复 `Number.isFinite(entry.minutes) && entry.minutes >= config.minMinutes` | `evidence/03-*` diff 与回归全绿 |
| 意见 2 | 采纳 | 回归套件新增 4 条非法边界断言（NaN / 字符串 / 负数 / 缺 tag） | `templates/baseline/tests/regression/regression.test.js` |
| 意见 3 | 采纳（本次仅加注释） | 在 `config.js` 已注明口径，`isValid` 保持单函数 | — |

## 4. 结论

- 评审前：`feature/robustness` 上回归套件 5 条中 1 条失败（非法边界用例，真实 `AssertionError`），阻止合并。
- 评审后：按意见 1 修复，回归套件 5/5 全绿，全量单测 10/10 全绿（含回归 5 + 既有 5）。
- 合并方式：`git merge --no-ff feature/robustness`（合并提交保留，见 `evidence/` 历史图）。

## 5. 交叉评审证据（复用已有 SpecPick 同伴评审）

本实验自身无真实同伴参与，交叉评审部分引用已有的真实同伴项目评审：
[`experiments/cross-validation-specpick/REVIEW-CHECKLIST.md`](../../cross-validation-specpick/REVIEW-CHECKLIST.md)
（评审人 Wardell，2026-12-22，对同学项目 SpecPick 的盲测评审，含淘汰理由、反事实、完整度门槛等实质意见）。
这证明本课程已实际开展过「同伴互换盲测/交叉评审」环节，可作为本仓库交叉评审的证据来源。
