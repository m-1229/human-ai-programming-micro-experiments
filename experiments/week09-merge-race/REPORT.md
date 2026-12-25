# 第 9 周微实验：静默冲突与集成陷阱

## 一、目的

演示「静默冲突（semantic merge conflict）」：两条分支分别改**同一函数** `roundToOne` 的「实参类型」与「默认参数」，`git` 文本层自动合并**无冲突**，但合并后程序语义矛盾，自动化测试触发**静默逻辑错误**；用 MR 评审清单拦截并修复。核心结论：**「能自动合并」≠「语义正确」**。

## 二、实验设计

### 2.1 靶子函数

`src/stats.js` 的 `roundToOne(value)`（基线：`Math.round(value * 10) / 10`），在 `summarize` 第 25 行被调用：

```js
averageMinutes: valid.length === 0 ? 0 : roundToOne(totalMinutes / valid.length),
```

### 2.2 两个分支改同一函数的不同位置

| 分支 | 改动 | 位置 | 语义 |
| --- | --- | --- | --- |
| `feature/arg-type` | 实参类型从数字改为字符串：`roundToOne(String(totalMinutes / valid.length))` | 第 25 行（调用侧） | 传字符串 |
| `feature/default-param` | 加默认参数 `digits = 1`，函数体改为 `Number(value.toFixed(digits))` | 第 9–11 行（定义侧） | `toFixed` 要求数字 |

两分支改的是 `src/stats.js` 的**不同行**，`git merge` 三路合并在文本上**无冲突**（`Auto-merging` + `ort` 策略，见 `evidence/04-merge-no-conflict.log`）。但合并后定义侧要求数字、调用侧传字符串，语义矛盾。

## 三、真实证据

### 3.1 各分支独立全绿（`evidence/02`、`evidence/03`）

- `feature/arg-type`：单测 13/13 绿（基线 `roundToOne` 用 `*` 隐式转换，字符串 `'33.125' * 10` 仍得 `331.25`，`Math.round` 后 `33.1`，恰好正确）。
- `feature/default-param`：单测 13/13 绿（`toFixed` 接收数字实参 `33.125`，返回 `Number('33.1') = 33.1`）。

### 3.2 合并无冲突（`evidence/04-merge-no-conflict.log`）

```text
$ git merge --no-ff feature/default-param -m "merge: default-param change (toFixed)"
Auto-merging src/stats.js
Merge made by the 'ort' strategy.
```

无 `CONFLICT`。合并后 `src/stats.js` 现状（真实 `sed` 输出）：

```text
function roundToOne(value, digits = 1) {
  return Number(value.toFixed(digits));
}
    averageMinutes: valid.length === 0 ? 0 : roundToOne(String(totalMinutes / valid.length)),
```

定义侧是 `toFixed` 版（要求数字），调用侧是字符串版——矛盾。

### 3.3 合并后测试失败（`evidence/05-merge-silent-error.log`）

```text
ℹ tests 13 / pass 4 / fail 9
  TypeError: value.toFixed is not a function
ℹ tests 5  / pass 1 / fail 4
  TypeError: value.toFixed is not a function
```

单测 13 条中 9 条失败、回归 5 条中 4 条失败，全部是 `TypeError: value.toFixed is not a function`（字符串 `'33.125'` 没有 `toFixed` 方法）。

### 3.4 评审拦截与修复（`evidence/06-review-fix-green.log`）

MR 评审清单（`templates/review/MR-REVIEW.md`，快照 `evidence/07-MR-REVIEW.md`）给出 3 处意见：

1. **阻断**：实参类型与默认参数版本不兼容，合并后抛 TypeError；
2. **建议**：统一舍入口径（保留 `digits` 默认参数，回退调用侧字符串实参）；
3. **建议（非阻断）**：补 `roundToOne` 精度可配置的正向用例。

修复：调用侧回退为数字 `roundToOne(totalMinutes / valid.length)`，保留 `digits = 1` 默认参数 + `Number(value.toFixed(digits))`，并导出 `roundToOne` 补 3 条精度用例。修复后：

```text
ℹ tests 14 / pass 14 / fail 0   （单测，含新增 3 条精度用例）
ℹ tests 5  / pass 5  / fail 0   （回归）
```

## 四、结论

1. **文本层无冲突 ≠ 语义正确**：`git` 只能发现「同一行被两处改」的文本冲突，发现不了「一处改调用侧传字符串、一处改定义侧用 `toFixed`」的语义冲突。这种静默冲突只能靠**自动化测试**暴露。
2. **自动化测试是唯一的兜底**：合并前两分支各自测试全绿，合并后测试真实 9/13 + 4/5 失败——正是回归套件在「合并后」这个集成点发挥了拦截作用。
3. **MR 评审清单把「现象」收敛为「决策」**：评审清单不只记录失败，更定位到「实参类型 vs 默认参数」的根因，并给出统一口径的修复方案与采纳证据。

## 五、反思

- 静默冲突的**触发条件**很微妙：`roundToOne` 基线用 `*`（隐式转数字），所以「传字符串」在**每个分支单独看**都恰好正确；只有和「改用 `toFixed`（字符串无此方法）」的另一个改动**合并后**才爆炸。这解释了为什么它容易漏——单独 review 任何一个分支都看不出问题。
- 这周和第 6 周（字段改名并发污染）互补：第 6 周是「文本层冲突（CONFLICT）」+「并发落盘污染」；第 9 周是「文本层无冲突」+「合并后语义矛盾」。两者共同说明：**合并的安全性不能只看 git 是否报 CONFLICT**。
- 局限：本实验的「两分支」由脚本在同一演示仓库串行创建并 `--no-ff` 合并，非真实多人同时提交；但「各自绿 → 无冲突合并 → 合并后红 → 评审修复绿」的完整闭环是真实命令执行的结果，可复现、可审计。
