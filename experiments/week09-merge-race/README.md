# 第 9 周微实验：静默冲突与集成陷阱

本目录对应《人机协同编程与工作流基础》第 9 周微实验：两条分支分别改**同一函数** `roundToOne` 的「实参类型」与「默认参数」，`git` 文本层自动合并**无冲突**，但合并后自动化测试触发**静默逻辑错误**（`TypeError: value.toFixed is not a function`），用 MR 评审清单拦截并修复。

## 目录结构

```text
week09-merge-race/
├── README.md                    # 本文件
├── REPORT.md                    # 中文实验记录（目的、步骤、真实证据、结论、反思）
├── run_experiment.sh            # 一键复现脚本（重建演示仓库，真实执行合并→失败→评审→修复）
├── templates/
│   ├── baseline/                # focus-log-calc 基线（含回归套件，13 条单测 + 5 条回归）
│   ├── feature-a/src/stats.js   # 改「实参类型」：调用侧传字符串（String(...)）
│   ├── feature-b/src/stats.js   # 加「默认参数」：roundToOne(value, digits=1) + toFixed
│   ├── fixed/                   # 评审后修复版（回退字符串实参 + 保留默认参数 + 导出 roundToOne + 精度用例）
│   └── review/MR-REVIEW.md      # MR 评审清单（3 处意见 + 采纳证据）
└── evidence/
    ├── 01-baseline-green.log
    ├── 02-branch-arg-type.log
    ├── 03-branch-default-param.log
    ├── 04-merge-no-conflict.log # 关键：git 文本层无冲突自动合并
    ├── 05-merge-silent-error.log# 关键：合并后 TypeError
    ├── 06-review-fix-green.log
    └── 07-MR-REVIEW.md          # 评审清单快照
```

## 复现

```bash
cd experiments/week09-merge-race
bash run_experiment.sh
```

## 本次运行结论摘要（真实，2026-12-25）

| 阶段 | 单测 | 回归 | 结果 |
| --- | --- | --- | --- |
| 基线 | 13/13 | 5/5 | 绿 |
| feature/arg-type（传字符串） | 13/13 | — | 绿 |
| feature/default-param（toFixed） | 13/13 | — | 绿 |
| 合并（git 无冲突） | **4/13** | **1/5** | 红（`TypeError`） |
| 评审修复后 | 14/14 | 5/5 | 绿 |

核心教训：**「能自动合并」≠「语义正确」**。详见 [`REPORT.md`](REPORT.md)。
