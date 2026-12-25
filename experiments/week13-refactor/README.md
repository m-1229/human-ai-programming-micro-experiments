# 第 13 周微实验：技术债重构

重访第 1 周「同伴交接」的原脚本 `focus_stats.py`，识别其中的技术债（单文件多职责、魔法数字、重量级 `rich` 依赖），用「提取函数/模块」方式重构，并以同一套验收测试证明**行为不变**。

- 完整实验记录（目的、步骤、真实证据、结论、反思）：[`REPORT.md`](REPORT.md)
- 真实终端输出日志：[`evidence/`](evidence/)
- 一键复现：[`run_experiment.sh`](run_experiment.sh)

## 重构对象与方向

| 维度 | 重构前（`peer-handoff/focus_stats.py`） | 重构后（`templates/refactored/`） |
| --- | --- | --- |
| 结构 | 单文件 82 行，I/O + 统计 + 渲染 + 编排混杂 | 拆 5 个模块：`io.py` / `summarize.py` / `report.py` / `main.py` + 入口 `focus_stats.py` |
| 依赖 | `rich`（重量级第三方，仅为表格样式） | 纯标准库（`csv` / `json` / `pathlib`） |
| 口径 | `MIN_FOCUS_MINUTES=5` 作为模块常量，测试另硬编码 `THRESHOLD=5` | 口径集中在 `summarize.py` 的 `MIN_FOCUS_MINUTES` |
| 容错 | `int(row["minutes"])` 遇脏数据直接抛异常 | `io.py` 跳过空行、无法解析的行并提示 |

## 快速开始

```bash
# 一键复现（重建 work/ 并重写 evidence/）
bash experiments/week13-refactor/run_experiment.sh

# 或手动：先建 week01 的 venv（提供原脚本基线），再直接跑重构版
cd experiments/week13-refactor/work/refactored
python focus_stats.py
python -m unittest discover -s tests -v
```

## 目录

```text
week13-refactor/
├── README.md
├── REPORT.md
├── run_experiment.sh              # 一键复现
├── templates/refactored/          # 重构版源码（focus_stats 包 + 入口 + 测试）
└── evidence/                      # 真实终端日志（基线 / 测试 / 运行 / diff）
```
