# 第 10 周微实验 / A5 补强：回归测试套件 + MR 评审记录 + 三不原则执行证据

## 一、目的

- 补强课程考核 A5：为仓库建立可一键运行的回归测试套件，并补 MR 代码评审记录，同时整理「三不原则」的执行证据。
- 作为第 10 周微实验：回归测试的价值在于「AI 或开发者宣称修复后，用一条命令验证是否真的没把别处改坏」。本实验用一个真实缺陷证明：没有回归套件时，类型混淆会被静默放过；有了回归套件，它被一条命令当场抓住。

## 二、实验设计与步骤

1. 在演示项目 `focus-log-calc`（基线模板）中新增回归测试套件 `tests/regression/regression.test.js`（5 条核心用例，零第三方依赖，`node:test`），并在 `package.json` 注册 `npm run regression` 一条命令跑全量。
2. 提交基线后，新建 `feature/robustness` 分支，把 `isValid()` 的 `Number.isFinite` 故意改成 `!Number.isNaN`，制造一个真实缺陷：字符串 `'30'` 会被当作有效分钟数。
3. 在 feature 分支上跑回归套件，非法边界用例真实失败（`AssertionError: true !== false`），模拟 MR 评审意见 1 的「阻断」证据。
4. 回 `main` 按评审意见修复（恢复 `Number.isFinite`），并把评审文档 `docs/MR-REVIEW.md` 入库；回归 5/5、全量 13/13 全绿后 `git merge --no-ff feature/robustness` 保留合并提交。
5. 整理三不原则执行证据（见第六节）。

## 三、回归测试套件（5 个核心用例）

| # | 用例 | 类别 | 断言要点 |
| --- | --- | --- | --- |
| 1 | 完整数据集的汇总字段与标签分布符合契约 | 正常 | `sessions=8`、`excludedSessions=2`、`totalMinutes=265`、`averageMinutes=33.1`、`byTag={编程:200,英语:55,阅读:10}` |
| 2 | 空输入不除零且返回全零契约对象 | 空值 | `summarize([])` 返回全零对象，`averageMinutes=0`（不 NaN） |
| 3 | 缺 tag 归入默认标签、minutes 边界 5 计入 | 非法边界 | `isValid({minutes:5})=true`、`isValid({minutes:4})=false`；缺 tag 记入「未分类」 |
| 4 | NaN/字符串/负数 minutes 均视为无效记录 | 非法边界 | `isValid({minutes:NaN/'30'/-1})=false`，汇总不污染 |
| 5 | run() 写出合法 JSON，摘要包含平均字段 | 非法边界 | 输出 JSON 可解析且等于返回值，摘要文案匹配 |

一条命令：`npm run regression`（等价 `node --test --test-reporter=spec "tests/regression/*.test.js"`）。

## 四、真实证据

### 4.1 基线 + 回归套件全绿（`evidence/01-regression-suite-baseline.log`）

```text
$ npm run regression
> node --test --test-reporter=spec "tests/regression/*.test.js"
✔ 回归-正常：完整数据集的汇总字段与标签分布符合契约 (1.2379ms)
✔ 回归-空值：空输入不除零且返回全零契约对象 (0.0984ms)
✔ 回归-非法边界：缺 tag 归入默认标签、minutes 边界 5 计入 (0.1085ms)
✔ 回归-非法边界：NaN/字符串/负数 minutes 均视为无效记录 (0.0926ms)
✔ 回归-非法边界：run() 写出合法 JSON，摘要包含平均字段 (4.2564ms)
ℹ tests 5
ℹ pass 5
ℹ fail 0
[exit code: 0]
```

基线提交 `4d42565`；全量单测（既有 8 条 + 回归 5 条）`ℹ tests 13 / pass 13 / fail 0`。

### 4.2 feature 分支缺陷触发回归失败（`evidence/02-mr-feature-regression-fail.log`）

真实 diff（`git diff HEAD~1 -- src/stats.js`）显示缺陷：

```diff
 function isValid(entry) {
-  return Number.isFinite(entry.minutes) && entry.minutes >= config.minMinutes;
+  // BUG：把 Number.isFinite 放宽为 !isNaN，导致字符串 '30' 被当作有效分钟数
+  return !Number.isNaN(entry.minutes) && entry.minutes >= config.minMinutes;
 }
```

回归套件真实失败：

```text
$ npm run regression
✔ 回归-正常：... (1.2965ms)
✔ 回归-空值：... (0.108ms)
✔ 回归-非法边界：缺 tag ... (0.0984ms)
✖ 回归-非法边界：NaN/字符串/负数 minutes 均视为无效记录 (0.5746ms)
✔ 回归-非法边界：run() ... (4.214ms)
ℹ tests 5
ℹ pass 4
ℹ fail 1

✖ failing tests:
test at tests\regression\regression.test.js:54:1
✖ 回归-非法边界：NaN/字符串/负数 minutes 均视为无效记录 (0.5746ms)
  AssertionError [ERR_ASSERTION]: Expected values to be strictly equal:
    true !== false
      at TestContext.<anonymous> (...regression.test.js:62:10)
[exit code: 1]
```

这对应 MR 意见 1 的阻断证据：`isValid({minutes:'30'})` 返回 `true`（实际值），而契约要求 `false`。

### 4.3 修复 + 合并全绿（`evidence/03-fix-merge-green.log`）

```text
$ npm run regression
ℹ tests 5 / pass 5 / fail 0  [exit code: 0]

$ npm test
ℹ tests 13 / pass 13 / fail 0  [exit code: 0]

$ git merge --no-ff feature/robustness -m 'merge: robustness branch after review'
Merge made by the 'ort' strategy.
 src/stats.js | 5 ++++-
 1 file changed, 4 insertions(+), 1 deletion(-)

$ git log --oneline --graph --decorate --all
*   69f6a6c (HEAD -> main) merge: robustness branch after review
|\
| * 3358249 (feature/robustness) refactor: loosen minutes validation (WIP)
* | ab21f5f fix: restore Number.isFinite validation and add MR review record
|/
* 4d42565 chore: bootstrap focus-log-calc with regression suite
```

演示仓库提交（本地，已忽略，不纳入课程仓库）：`4d42565`（基线）→ `3358249`（feature 缺陷）→ `ab21f5f`（main 修复 + 评审文档）→ `69f6a6c`（合并）。

## 五、MR 评审记录（3 处实质意见）

完整记录见 [`templates/review/docs/MR-REVIEW.md`](templates/review/docs/MR-REVIEW.md)，摘要：

1. **意见 1（阻断）**：`isValid` 把 `Number.isFinite` 放宽为 `!Number.isNaN`，实际是「放宽」而非「收紧」，导致字符串 `'30'` 被当作有效分钟数，构成类型混淆回归。**采纳**：恢复 `Number.isFinite`，回归套件由红转绿（见 4.2→4.3）。
2. **意见 2（建议）**：基线单测未覆盖「字符串数字 / NaN / 负数」非法边界，正是缺口让回归被放过。**采纳**：回归套件显式断言 `isValid({minutes:'30'})===false` 等 4 条边界（见 `templates/baseline/tests/regression/regression.test.js` 用例 3、4）。
3. **意见 3（建议，非阻断）**：`isValid` 把「数值合法性」与「阈值 >= minMinutes」耦合，未来若需区分「非法输入」与「合法但低于阈值」两种原因需拆分。**本次仅加注释说明口径，不改结构**。

## 六、三不原则执行证据（整理）

| 原则 | 执行证据（周次 / 证据位置） |
| --- | --- |
| 1. 绝不强制推送共享分支 | 第 3 周：Bob 推送被 `[rejected]` 后只用 `fetch` + 普通 `merge` + 普通 `push`，未用 `--force`（`experiments/week03-push-conflict/evidence/03-bob-push-rejected.log`、`05-bob-resolve-and-push.log`）；本仓库至今无 `git push --force` 记录。 |
| 2. 绝不覆盖或回退他人已推送的提交 | 第 3 周：保留 Alice 与 Bob 双方提交，合并提交 `635cf0f` 同时含双方历史（`experiments/week03-push-conflict/REPORT.md`）；第 4 周：落选方案 `feature/plan-a` 不删除、打 `archive/plan-a-rejected` 标签保留（`experiments/week04-plan-review/REPORT.md`）。 |
| 3. 绝不推送未验证或带冲突标记的代码 | 第 3 周：冲突标记 `<<<<<<<`/`=======`/`>>>>>>>` 全部清除、10/10 测试通过后才推送（`evidence/04-bob-merge-conflict.log`、`05-bob-resolve-and-push.log`）；第 6 周：串行重放中 B/C 假绿被 G2/G4 审查门拦截，最终 main 9/9 通过才合入（`experiments/week06-ai-concurrent-pollution/REPORT.md`）；本实验（第 10 周）：feature 分支回归失败被拦截、修复后 13/13 全绿才合并。 |

> 说明：本仓库为单人仓库，无真实 MR 平台；本实验的 MR 流程用「本地分支 + 评审文档 + 真实 diff/测试日志」等价复现，作者与评审角色由同一人模拟，无真实同伴参与。交叉评审部分引用已有的真实同伴项目评审 [`experiments/cross-validation-specpick/REVIEW-CHECKLIST.md`](../cross-validation-specpick/REVIEW-CHECKLIST.md)（对同学项目 SpecPick 的盲测评审）作为交叉评审证据。

## 七、结论与反思

- **回归套件让「宣称修复」可证伪**：feature 分支声称「收紧判空」，回归套件一条命令就证明了它其实是「放宽」，并用 `AssertionError: true !== false` 给出可复现的失败证据。这正是回归测试的核心价值——把「口头宣称」变成「可执行的验收」。
- **边界用例是回归套件的关键**：本次被改坏的正是「字符串数字」这种边界，而基线单测恰好没覆盖。回归套件新增的 4 条非法边界断言把这一行为固化成契约，之后任何人再放宽判空都会被立刻拦下。
- **一条命令跑全量**：`npm run regression` 与 `npm test` 都是零依赖、单命令，任何接手者（含新 AI 会话）都能在 AGENTS.md 指引下复现全绿基线。
- **局限**：本实验的「评审」是单人模拟（作者=评审人），意见的真实对抗性弱于真实多人评审；已有真实同伴评审（SpecPick）作为交叉评审证据补充，但两者作用不同——本实验证明「回归套件能拦住回归」，SpecPick 证明「人工盲测能发现计算逻辑缺陷」。无真实 MR 平台与真实同伴参与，未跳过任何可本地模拟的环节。
