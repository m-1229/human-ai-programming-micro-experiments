# 第 13 周实验报告：技术债重构

## 一、目的

重访第 1 周「同伴交接」的原脚本 `peer-handoff/focus_stats.py`，识别其中的技术债，用「提取函数 / 提取模块」方式重构，并**以同一套验收测试证明行为不变**（输出契约与关键文案完全一致），记录重构前后对比。

## 二、重构前识别到的技术债

1. **单文件多职责**：82 行里 I/O（`load_sessions` / 写 JSON）、统计（`summarize`）、渲染（`print_report`）、编排（`main`）全部耦合，难以单独测试或复用。
2. **重量级第三方依赖**：仅为打印一个终端表格引入 `rich`（及其传递依赖 Pygments / markdown-it-py / mdurl），与「统计工具」的核心价值无关——这正是第 8 周拒绝过的「炫酷但复杂」需求的残留。
3. **口径分散**：有效阈值 `MIN_FOCUS_MINUTES=5` 作为脚本常量，验收测试里又硬编码 `THRESHOLD=5`，两处不同步即产生隐性 bug。
4. **无容错**：`int(row["minutes"])` 遇空值/脏数据直接抛异常，整个统计中断。

## 三、重构动作

| 模块 | 职责 | 来源 |
| --- | --- | --- |
| `focus_stats/io.py` | CSV 加载（含空行/坏行容错）+ JSON 落盘 | 从原 `load_sessions` + `main` 写文件部分提取 |
| `focus_stats/summarize.py` | 纯统计（阈值过滤、按标签/日期汇总、排序） | 从原 `summarize` 提取，口径字段契约不变 |
| `focus_stats/report.py` | 终端表格 + 汇总行（标准库 `print` 替代 `rich.Table`） | 从原 `print_report` 提取 |
| `focus_stats/main.py` | 编排入口 | 从原 `main` 提取 |
| `focus_stats.py` | 顶层入口脚本（`python focus_stats.py`） | 对等替换原脚本 |

## 四、真实证据

### 4.1 重构前基线（原脚本，依赖 rich）

```
$ .venv/Scripts/python.exe peer-handoff/focus_stats.py
┌──────┬──────┐
│ 标签 │ 分钟 │
│ 编程 │  200 │
...
有效记录 8 条（剔除 <5 分钟的 2 条），总计 265 分钟，平均 33.1 分钟/条。
```
验收测试：`Ran 5 tests ... OK`

### 4.2 重构后（纯标准库，行为不变）

```
$ python focus_stats.py
+----------+-----+
| 标签     | 分钟 |
| 编程     | 200 |
...
有效记录 8 条（剔除 <5 分钟的 2 条），总计 265 分钟，平均 33.1 分钟/条。
已写入 out/summary.json
```
验收测试：`Ran 5 tests ... OK`（同一套 5 条断言）

### 4.3 输出契约一致性（diff）

```
$ diff <原 summary.json> <重构 summary.json>
  [结论] summary.json 完全一致（输出契约不变）
```

### 4.4 依赖债消除

```
$ grep -rn "rich" templates/refactored/   → 无匹配
```

## 五、结论

重构在不改变任何可观测行为的前提下完成：同一套 5 条验收测试在重构前后均 `OK`，`summary.json` 逐字节一致，关键文案一致；同时消除了 `rich` 依赖债，把 82 行单文件拆成职责单一的 5 个模块，并补上了 CSV 容错。

## 六、反思

- **「行为不变」要用同一套测试证明，而不是用眼睛看**：重构版测试直接复用 week01 的 5 条断言，`test_04` 的独立计算 + `diff` 是「契约未变」的硬证据。
- **重构中暴露了新债**：初次用相对导入 `from . import io` 直接跑脚本，触发 `ImportError: attempted relative import with no known parent package`。这是「包模块 vs 脚本入口」的经典问题，解法是保留包内 `main.py`（相对导入）+ 包外入口 `focus_stats.py`（绝对导入调包），两条运行路径都通。
- **表格样式的差异是可接受的**：重构后表格用纯文本框线（`+---+`），视觉上不如 rich 的圆角表格，但 `test_05` 只断言关键 token（条数/总分钟/平均/标签），样式不在契约内——「炫酷样式」正是要偿还的债。
- **技术债的价值判断**：并非所有「单文件」都是债；只有当它阻碍测试、复用、依赖收敛时才值得重构。这里 rich 的移除是关键收益，模块拆分是手段。

## 证据文件

- `evidence/01-baseline-before-refactor.log`：重构前基线（原脚本运行 + 5 测试 OK）
- `evidence/02-refactored-tests-green.log`：重构后同一套 5 测试 OK
- `evidence/03-refactored-run.log`：重构后运行输出
- `evidence/04-summary-diff.log`：summary.json 逐字节一致
