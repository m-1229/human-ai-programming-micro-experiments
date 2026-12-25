# 第 8 周微实验：需求狂欢节裁剪与版本边界锁定

本目录对应《人机协同编程与工作流基础》第 8 周微实验：模拟「需求狂欢节」——收到 3 份看似炫酷但复杂度爆炸的新增需求（3D 动画图表 / 云端分布式同步 / 实时多人协作），依据「三不原则」与预设评估维度逐项评估，写技术拒绝/推迟函，冻结下一稳定版功能清单，锁定版本边界。

## 目录结构

```text
week08-scope-lock/
├── README.md                    # 本文件
├── REPORT.md                    # 中文实验记录（目的、步骤、真实证据、结论、反思）
├── run_experiment.sh            # 一键复现脚本（重建演示仓库，真实评估并生成全部日志）
├── templates/
│   ├── requests/REQUESTS.md     # 3 份待评估需求提案（输入）
│   ├── evaluate.js              # 评估脚本（5 维度各 0-2 分，真实计算「纳入/推迟/拒绝」）
│   └── decisions/               # 3 份技术拒绝函 + 1 份冻结功能清单（模板，含占位符）
└── evidence/
    ├── 01-baseline-green.log    # 基线测试全绿
    ├── 02-requirements-festival-evaluation.log  # 逐项评估真实输出
    ├── 03-commit-scope-lock.log # 提交决策文档、锁定边界
    ├── R1-3d-animated-chart.md  # 技术拒绝函（真实数字填充后快照）
    ├── R2-cloud-sync.md
    ├── R3-realtime-collab.md
    └── FROZEN-FEATURES-v1.0.md  # 冻结功能清单快照
```

`work/` 为脚本重建的演练目录（演示仓库），已在课程仓库 `.gitignore` 中忽略。

## 复现

环境：Node.js 22+、Git、Git Bash（或 Linux/macOS bash）。零第三方依赖。

```bash
cd experiments/week08-scope-lock
bash run_experiment.sh
```

## 本次运行结论摘要

- 3 份需求全部**拒绝**（真实评估脚本计算）：
  - R1 3D 动画图表：总分 3/10（依赖失控 + 不可验证 + 复杂度爆炸）
  - R2 云端分布式同步：总分 0/10（破坏契约 + 需要服务端 + 冲突不可测）
  - R3 实时多人协作：总分 0/10（需要服务端 + 与串行纪律矛盾 + 伪需求）
- 冻结 `v1.0` 功能清单，锁定版本边界（零第三方依赖、纯本地、单人、全量可测）。

完整过程与反思见 [`REPORT.md`](REPORT.md)。
