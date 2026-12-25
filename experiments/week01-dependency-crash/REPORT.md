# 第 1 周微实验记录：未装依赖直接运行同伴代码的崩溃与最小验收条件

- **课程**：《人机协同编程与工作流基础》· U1「目标与版本起点」第 1 周
- **主题**：做出一个东西，怎样才算完成？（《焦油坑》与交付鸿沟）
- **实验日期**：2026-12-22
- **目录**：`experiments/week01-dependency-crash/`

## 一、实验目的

1. 在未安装任何第三方依赖的干净 Python 环境中，直接运行同伴交来的未封装脚本，观察真实崩溃（`ModuleNotFoundError`）。
2. 体悟「在我的电脑上能跑」≠「可以交付给同伴运行」：单机可运行与工程交付之间存在依赖声明、环境隔离、运行说明与验收标准等鸿沟。
3. 为该脚本补齐 `requirements.txt`、`README.md` 运行说明与最小验收测试，并在**重新创建的全新虚拟环境**中按 README 从零复现跑通，全部验收测试变绿。

## 二、场景设定与诚实说明

- 课程情境：同伴把在自己电脑上能跑的脚本直接发来，他本机已全局装过 `rich`，但没有留下任何依赖声明、运行说明或测试。
- **诚实说明**：本实验为单人完成，**没有真实同伴**提供代码。`peer-handoff/focus_stats.py` 与 `focus_log.csv` 是本人按上述情境构造的「同伴交接原件」——包含一个第三方依赖 `rich`，未附 `requirements.txt` / `README` / 测试。脚本与数据在首次提交后未改动业务逻辑（仅缩短了表格标题以避免换行，以及修复了数据文件 BOM，见下）。
- 因此课程作业 A1 中的「同伴试用反馈」无法真实取得，本记录不伪造该部分；待有真实同伴时可让其按本目录 README 盲测复现。

## 三、实验环境（真实记录）

| 项目 | 值 |
| --- | --- |
| 操作系统 | Windows 11（`MINGW64_NT-10.0-26200`，`Windows-11-10.0.26200-SP0`） |
| 终端 | Git for Windows 2.55.0（Git Bash） |
| 基础 Python | 3.13.14（虚拟环境由 `python -m venv .venv` 创建） |
| 干净环境初始包 | 仅 `pip 26.1.2`（见 `evidence/01-clean-env-before.log`） |
| 新增直接依赖 | `rich==15.0.0`（传递依赖：`markdown-it-py==4.4.0`、`mdurl==0.1.2`、`Pygments==2.21.0`） |
| 验收测试框架 | Python 标准库 `unittest`（不引入额外依赖） |

## 四、操作步骤

1. **建立干净环境**：在 `experiments/week01-dependency-crash/` 下执行 `python -m venv .venv`，确认 `.venv` 中只有 `pip`，没有任何第三方包。
2. **直接运行同伴脚本**：执行 `.venv/Scripts/python.exe peer-handoff/focus_stats.py`，捕获真实报错与退出码，写入 `evidence/02-raw-run-crash.log`。
3. **定位原因**：报错指向 `from rich.console import Console`，依赖 `rich` 未声明也未安装；脚本读取相对路径的 `focus_log.csv`，并写出 `out/summary.json`，但没有任何文档说明。
4. **补齐工程封装**（不改业务逻辑）：
   - 新建 `requirements.txt`，固定 `rich==15.0.0` 及全部传递依赖；
   - 新建 `README.md`：环境要求、从干净环境复现的完整命令、预期输出、输入输出契约、5 条最小验收条件（A1–A5）；
   - 新建 `tests/test_acceptance.py`：用标准库 `unittest` 写 5 个验收测试（独立从 CSV 计算期望值，不依赖被测脚本的实现细节）；
   - 修复工具链引入的两个非业务问题：CSV 文件被保存为带 UTF-8 BOM 导致 `KeyError: 'date'`（提交 `e216559` 去除 BOM）；`rich` 表格标题过长在 80 列输出下换行（缩短为「专注时长统计」）。
5. **从零复现验证**：删除 `.venv` 与 `out/`，重新 `python -m venv .venv`，严格按 `README.md` 的 3 条命令依次安装、运行、测试，保存真实日志 `03`–`06`。
6. **原子提交并推送**：每个独立意图一个提交（见第六节），推送到 GitHub。

## 五、真实终端证据

所有原始日志位于 `evidence/`，以下为直接摘录。

### 5.1 干净环境：只有 pip

`evidence/01-clean-env-before.log`：

```text
$ python -m venv .venv
$ .venv/Scripts/python.exe --version
Python 3.13.14

$ .venv/Scripts/python.exe -m pip list
Package Version
------- -------
pip     26.1.2
```

### 5.2 未装依赖直接运行：真实崩溃

`evidence/02-raw-run-crash.log`：

```text
$ .venv/Scripts/python.exe peer-handoff/focus_stats.py
Traceback (most recent call last):
  File "C:\Users\Jaman\WorkBuddy\2026-12-22-20-30-52\human-ai-programming-micro-experiments\experiments\week01-dependency-crash\peer-handoff\focus_stats.py", line 11, in <module>
    from rich.console import Console
ModuleNotFoundError: No module named 'rich'
[exit code: 1]
```

### 5.3 按 README 安装依赖

`evidence/03-install-deps.log`（节选）：

```text
$ .venv/Scripts/python.exe -m pip install -r requirements.txt
...
Installing collected packages: Pygments, mdurl, markdown-it-py, rich
Successfully installed Pygments-2.21.0 markdown-it-py-4.4.0 mdurl-0.1.2 rich-15.0.0
...
[exit code: 0]
```

`evidence/06-venv-freeze.log`：

```text
$ .venv/Scripts/python.exe -m pip freeze
markdown-it-py==4.4.0
mdurl==0.1.2
Pygments==2.21.0
rich==15.0.0
```

### 5.4 按 README 运行脚本成功

`evidence/04-run-after-fix.log`：

```text
$ .venv/Scripts/python.exe peer-handoff/focus_stats.py
 专注时长统计
┌──────┬──────┐
│ 标签 │ 分钟 │
├──────┼──────┤
│ 编程 │  200 │
│ 英语 │   55 │
│ 阅读 │   10 │
│ 合计 │  265 │
└──────┴──────┘
有效记录 8 条（剔除 <5 分钟的 2 条），总计 265 分钟，平均 33.1 分钟/条。
已写入 out/summary.json
[exit code: 0]

$ cat peer-handoff/out/summary.json
{
  "threshold_minutes": 5,
  "sessions": 8,
  "excluded_sessions": 2,
  "total_minutes": 265,
  "average_minutes": 33.1,
  "by_tag": {
    "编程": 200,
    "英语": 55,
    "阅读": 10
  },
  "by_date": {
    "2026-12-15": 55,
    "2026-12-16": 60,
    "2026-12-17": 30,
    "2026-12-18": 50,
    "2026-12-19": 30,
    "2026-12-20": 40
  }
}
```

### 5.5 最小验收测试全部通过

`evidence/05-acceptance-tests.log`：

```text
$ .venv/Scripts/python.exe -m unittest discover -s tests -v
test_01_script_exits_zero (test_acceptance.AcceptanceTest.test_01_script_exits_zero) ... ok
test_02_summary_json_written (test_acceptance.AcceptanceTest.test_02_summary_json_written) ... ok
test_03_threshold_filters_short_sessions (test_acceptance.AcceptanceTest.test_03_threshold_filters_short_sessions) ... ok
test_04_totals_match_source_csv (test_acceptance.AcceptanceTest.test_04_totals_match_source_csv) ... ok
test_05_console_output_shows_totals (test_acceptance.AcceptanceTest.test_05_console_output_shows_totals) ... ok

----------------------------------------------------------------------
Ran 5 tests in 0.218s

OK
[exit code: 0]
```

### 5.6 BOM 插曲（真实遇到，已修复）

装好 `rich` 后首次试跑并未直接成功，而是出现：

```text
KeyError: 'date'
```

原因是数据文件 `focus_log.csv` 被保存为带 UTF-8 BOM（首字节 `ef bb bf`），`csv.DictReader` 读到的首列名是 `\ufeffdate` 而非 `date`。修复方式是去掉数据文件的 BOM，不改脚本业务逻辑；`git diff` 仅首行变化，对应提交 `e216559`（该次终端输出未单独落盘，修复差异可在 Git 历史中核查）。

## 六、最小验收条件与达成情况

| 编号 | 验收条件 | 验证证据 | 结果 |
| --- | --- | --- | --- |
| A1 | 全新虚拟环境（仅含 `pip`）中按 README 安装依赖成功 | `01-clean-env-before.log` → `03-install-deps.log` | 通过 |
| A2 | 运行脚本退出码 0，并生成 `peer-handoff/out/summary.json` | `04-run-after-fix.log`、测试 01/02 | 通过 |
| A3 | 汇总字段与数值和源 CSV 独立计算完全一致 | 测试 04（`compute_expected_summary` 独立计算） | 通过 |
| A4 | 阈值过滤生效：剔除 2 条 `<5` 分钟记录，有效 8 条 | 测试 03、输出 `excluded_sessions=2` | 通过 |
| A5 | 控制台输出包含有效条数、总分钟数、平均分钟数 | 测试 05 | 通过 |

## 六点五、个人改动与解释（A1 补强）

> 本节明确区分「谁改了什么、为什么这么改、执行流如何、验证结果如何」，对应课程考核 A1「个人改动与解释」。所有改动均可在 Git 历史中逐条核查（提交号见各条末尾）。

### 6.5.1 本人在本实验中的核心改动清单

| 改动项 | 文件 | 内容 | 提交 |
| --- | --- | --- | --- |
| ① 固定直接依赖 | `requirements.txt` | 新增 `rich==15.0.0` | `1a36ab0` |
| ② 固定传递依赖 | `requirements.txt` | 追加 `markdown-it-py==4.4.0`、`mdurl==0.1.2`、`Pygments==2.21.0`（`pip freeze` 实测） | `1a36ab0` |
| ③ 运行说明 | `README.md` | 新增：环境要求、从干净环境复现的 3 条命令、输入输出契约、5 条最小验收条件 | `1a36ab0` |
| ④ 最小验收测试 | `tests/test_acceptance.py` | 标准库 `unittest`，5 个用例（A1–A5），独立实现期望值 | `1a36ab0` |
| ⑤ 修复数据文件 BOM | `peer-handoff/focus_log.csv` | 去除 UTF-8 BOM，消除 `KeyError: 'date'` | `e216559` |

> 说明：`peer-handoff/focus_stats.py` 本身是构造的「同伴交接原件」，其**业务逻辑未改动**（见第二节诚实说明）；上表是我作为接手的工程负责人，为把它变成可交付物而亲手补齐的工程封装，这也是本实验「个人改动」的真实含义。

### 6.5.2 每处改动的「为什么 + 执行流 + 验证结果」

**① ② 固定依赖（为什么）**：同伴脚本只 `from rich.console import Console`，却没有任何依赖声明。在干净环境直接运行会 `ModuleNotFoundError: No module named 'rich'`（`evidence/02-raw-run-crash.log`，退出码 1）。要让任何人「装上就能跑」，必须把依赖显式声明出来。

- **执行流**：在干净 `.venv`（仅 `pip 26.1.2`）中 `pip install rich`，再用 `pip freeze` 拿到完整解析结果，把直接依赖与传递依赖一并固定。
- **验证结果**：`evidence/03-install-deps.log` 显示 `Successfully installed ... rich-15.0.0`（退出码 0）；`evidence/06-venv-freeze.log` 列出 4 个包版本，与 `requirements.txt` 逐行一致。

**③ 运行说明（为什么）**：脚本读取相对路径的 `focus_log.csv`、写出 `out/summary.json`，但这些路径、运行方式、预期结果没有任何文档。「能跑」的信息只存在于作者脑子里，接手者无从下手。

- **执行流**：按「环境要求 → 3 条复现命令 → 输入输出契约 → 5 条验收条件」结构编写 `README.md`，Windows 与 macOS/Linux 路径写法分别给出。
- **验证结果**：按 README 的 3 条命令在**重建的全新 `.venv`** 中从零复现，`evidence/04-run-after-fix.log` 输出与 README 承诺的 `out/summary.json` 完全一致。

**④ 最小验收测试（为什么）**：只有「跑通了」没有客观判据，无法回答「什么才算完成」。用 5 条验收条件分别锁住退出码、输出文件、阈值过滤、数值正确性、关键控制台输出。

- **执行流**：用标准库 `unittest`（不引入额外依赖）写 `tests/test_acceptance.py`；关键设计是**不 import 被测脚本的函数**，而是通过子进程跑脚本 + 读输出契约（退出码 / JSON / 控制台信息），并用 `compute_expected_summary` 独立重算期望值，避免「用被测代码验证被测代码」。
- **验证结果**：`evidence/05-acceptance-tests.log` 显示 `Ran 5 tests ... OK`，5/5 全绿。

**⑤ 修复 BOM（为什么）**：装好 `rich` 后首次试跑并未直接成功，而是 `KeyError: 'date'`。根因是 `focus_log.csv` 被存成带 UTF-8 BOM（首字节 `ef bb bf`），`csv.DictReader` 读到的首列名是 `\ufeffdate` 而非 `date`。

- **执行流**：去掉数据文件 BOM，**不改脚本业务逻辑**。
- **验证结果**：`git diff` 仅首行变化（见提交 `e216559`）；修复后 `04-run-after-fix.log` 正常输出汇总表与 `out/summary.json`。

### 6.5.3 一句话解释（面向评审）

本人亲手完成了「把单机脚本变成可交付物」的全部工程动作——声明并固定依赖、补齐运行说明、建立 5 条可自动验证的验收条件、并修复了真实遇到的数据编码问题（BOM），每一项都对应一个具体提交、一条真实终端日志，可在全新环境中复现。

## 七、结论

1. 同伴脚本在未声明依赖的干净环境中**必定崩溃**：`ModuleNotFoundError: No module named 'rich'`，退出码 1。所谓「在我电脑上能跑」依赖的是同伴本机未记录的环境状态，不是可交付的工程事实。
2. 「可运行」与「可交付」之间的差距，本实验具体落在四处：**依赖未声明、环境未隔离、运行方式未说明、结果没有验收标准**。补齐 `requirements.txt` + `README.md` + `tests/test_acceptance.py` 后，一个全新环境仅凭仓库文档即可得到**可复现的相同结果**。
3. 最小验收条件不是形式：5 个测试分别锁住退出码、输出文件、阈值过滤、数值正确性、关键输出，任何一项不满足都会给出明确失败信号。
4. 真实交付还会遇到依赖之外的偶然复杂性（如 CSV BOM 导致的 `KeyError`），这类问题靠「按 README 从零复现」才能暴露，靠「我这能跑」永远发现不了。

## 八、反思

- **对《焦油坑》的体会**：这个统计脚本本身只有约 80 行，写出来很快；但把它变成别人能装、能跑、能验证的交付物，还要额外处理依赖固定、环境隔离、文档、BOM 兼容、验收测试。单机脚本到可交接的「编程系统产品」之间的差距，在几十行代码上就已经清晰可见。
- **文档必须实测**：README 里的每条命令都在重建的干净 `.venv` 中真实执行过；如果不删环境重来，很容易把本机残留状态误当成文档有效。
- **版本固定策略**：除直接依赖 `rich==15.0.0` 外，一并固定了传递依赖。好处是可复现；代价是升级需要显式操作。对于课程交付，确定性优先。
- **测试设计**：验收测试没有 import 被测脚本的函数，而是通过子进程 + 输出契约（退出码、JSON、控制台关键信息）从外部验证，并用独立实现重新计算期望值，避免「用被测代码验证被测代码」。
- **局限**：只在 Windows 11 + Python 3.13.14 实测；README 中 macOS/Linux 的路径写法未实际验证；没有真实同伴盲测反馈；未做阈值参数的个人改动（本实验聚焦依赖与验收，留待后续或自选作品完成）。
