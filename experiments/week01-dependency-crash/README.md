# 第 1 周微实验：依赖缺失崩溃与最小验收条件

本目录记录课程 U1 第 1 周微实验：在未安装第三方依赖的干净环境中直接运行同伴交来的脚本，观察真实崩溃；随后补齐环境依赖声明、运行说明与最小验收条件，使脚本在全新环境中可复现地跑通。

- 同伴交接原件：[`peer-handoff/`](peer-handoff/)（脚本与输入数据）
- 完整实验记录（目的、步骤、真实证据、结论、反思）：[`REPORT.md`](REPORT.md)
- 真实终端输出日志：[`evidence/`](evidence/)

## 目录结构

```text
week01-dependency-crash/
├── peer-handoff/
│   ├── focus_stats.py      # 同伴交来的统计脚本（原件，未改动业务逻辑）
│   ├── focus_log.csv       # 输入：专注时长记录
│   └── out/summary.json    # 运行后生成（已被 .gitignore 忽略）
├── requirements.txt        # 新增：直接依赖 + 传递依赖，全部固定版本
├── tests/test_acceptance.py# 新增：最小验收测试（仅标准库 unittest）
├── evidence/               # 真实终端运行日志
└── REPORT.md               # 实验记录
```

## 脚本作用（输入—处理—输出）

- **输入**：`peer-handoff/focus_log.csv`，列 `date,minutes,tag`，UTF-8（无 BOM）。
- **处理**：剔除 `minutes < 5` 的记录，按标签与日期汇总专注分钟数。
- **输出**：
  - 终端打印 `rich` 表格与汇总行；
  - 写出 `peer-handoff/out/summary.json`。

## 环境要求

- Python 3.10+（本次实测：Python 3.13.14，Windows 11 `10.0.26200`，Git for Windows 2.55.0）
- 可访问 PyPI 以安装 `requirements.txt` 中的依赖（或使用内部镜像源）
- 依赖全部声明在 [`requirements.txt`](requirements.txt) 中（`rich==15.0.0` 及其传递依赖）

## 从干净环境复现（按顺序执行）

以下命令均在**本目录**（`experiments/week01-dependency-crash/`）下执行。

### 1. 创建并进入虚拟环境

Windows PowerShell / CMD / Git Bash：

```bash
python -m venv .venv
```

macOS / Linux：

```bash
python3 -m venv .venv
```

> 说明：本文档以 Windows 路径为例；macOS / Linux 请将下文 `.venv/Scripts/python.exe` 替换为 `.venv/bin/python`，CMD 中可用 `.venv\Scripts\python.exe`。

### 2. 安装依赖

```bash
.venv/Scripts/python.exe -m pip install -r requirements.txt
```

### 3. 运行统计脚本

```bash
.venv/Scripts/python.exe peer-handoff/focus_stats.py
```

预期终端输出（节选）：

```text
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
```

### 4. 运行最小验收测试

```bash
.venv/Scripts/python.exe -m unittest discover -s tests -v
```

预期结果：5 个测试全部 `ok`，结尾为 `OK`。

## 最小验收条件（Definition of Done）

同时满足以下 5 条，才视为「在本机之外也能交付」：

| 编号 | 验收条件 | 验证方式 |
| --- | --- | --- |
| A1 | 全新虚拟环境（仅含 pip）中，按 README 步骤安装依赖成功 | `pip install -r requirements.txt` 退出码 0 |
| A2 | 运行脚本退出码为 0，并生成 `peer-handoff/out/summary.json` | `test_01_script_exits_zero`、`test_02_summary_json_written` |
| A3 | 汇总结果与源 CSV 独立计算的期望值完全一致（字段、数值、排序） | `test_04_totals_match_source_csv` |
| A4 | 阈值过滤正确：2 条 `< 5` 分钟记录被剔除，有效记录 8 条 | `test_03_threshold_filters_short_sessions` |
| A5 | 控制台输出包含有效条数、总分钟数、平均值等关键信息 | `test_05_console_output_shows_totals` |

## 输出契约（`summary.json`）

| 字段 | 类型 | 含义 |
| --- | --- | --- |
| `threshold_minutes` | int | 有效记录的最小分钟阈值（当前为 5，含等于） |
| `sessions` | int | 有效记录条数 |
| `excluded_sessions` | int | 被阈值剔除的条数 |
| `total_minutes` | int | 有效记录总分钟数 |
| `average_minutes` | float | 有效记录平均分钟数，保留 1 位小数 |
| `by_tag` | object | 各标签总分钟数，按分钟数降序、同值按标签名升序 |
| `by_date` | object | 各日期总分钟数，按日期升序 |

## 已知限制

- 输入数据必须是无 BOM 的 UTF-8 CSV；带 BOM 时表头会变成 `\ufeffdate` 并触发 `KeyError`（本周已修复数据文件，见 `REPORT.md`）。
- 本目录未包含真实同伴的试用反馈；`peer-handoff/` 为按课程情境构造的「未封装交接」样例，详见 `REPORT.md` 的诚实说明。
