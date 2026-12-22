# 第 4 周微实验：双分支方案评审与合并取舍

本目录对应《人机协同编程与工作流基础》第 4 周微实验：针对同一功能需求（`focus-log-calc` 新增标签排行接口 `topTags(entries, limit)`），在 `feature/plan-a` 与 `feature/plan-b` 两条分支分别尝试不同实现方案，**先写评审标准并提交，再建分支、再测量**，依据真实的性能与代码清晰度指标决定合并哪一个方案，并记录落选分支的处置。

## 目录结构

```text
week04-plan-review/
├── README.md                    # 本文件
├── REPORT.md                    # 中文实验记录（目的、步骤、真实证据、结论、反思）
├── run_experiment.sh            # 一键复现脚本（重建独立演示仓库并生成全部真实日志）
├── templates/
│   ├── baseline/                # 基线：需求 + 预注册评审标准 + 共用契约测试/基准/清晰度/评分脚本
│   ├── plan-a/src/rank.js       # 清晰优先实现：Map 汇总 → 整体排序 → 截取前 K 名
│   ├── plan-b/src/rank.js       # 性能优先实现：Map 汇总 → 有界有序数组维护前 K 名
│   └── decision/render_decision.js  # 根据真实测量结果生成 ADR 决策记录
└── evidence/
    ├── 01-baseline-criteria-before-impl.log
    ├── 02-branch-plan-a.log
    ├── 03-branch-plan-b.log
    ├── 04-measure-plan-a.log
    ├── 05-measure-plan-b.log
    ├── 06-review-merge-archive.log
    └── 07-top-tags-decision.md  # 本次运行在演示仓库中生成的 ADR 快照
```

`work/` 为脚本重建的演练目录（独立演示仓库、裸仓库与测量 JSON），已在课程仓库 `.gitignore` 中忽略，不纳入课程仓库提交。

## 复现

环境：Node.js 22+、Git、Git Bash（或 Linux/macOS bash）。零第三方依赖。

```bash
cd experiments/week04-plan-review
bash run_experiment.sh
```

脚本约十几秒完成：重建 `work/demo-repo` 与裸远程 `work/shared.git`，按时间顺序执行基线提交、两条分支实现与测试、真实基准/清晰度测量、按预注册公式计分、合并胜出分支、归档落选分支、推送并核验，全部命令与输出写入 `evidence/*.log`，同时把决策记录快照写入 `evidence/07-top-tags-decision.md`。

> 每次重跑时，演示仓库的 commit 哈希与性能耗时都会变化；`review-score.js` 按同一预注册公式重新计算，因此胜出方案由当次真实测量决定。本目录实验记录引用 2026-12-22 21:08 那次运行的结果（胜出 `plan-b`，落选 `plan-a` 归档保留）。

## 本次运行结论摘要

- 预注册标准先于分支提交：基线提交 `cefd80b`，当时 `src/rank.js` 尚不存在，先行契约测试真实失败。
- 两条分支均通过 16/16 测试（8 条契约 + 8 条回归），压力负载结果校验和一致。
- 性能（200,000 条 / 60,000 标签 / limit=5）：plan-a 中位数 `29.4677 ms`，plan-b 中位数 `10.0432 ms`（约 2.93 倍）。
- 清晰度（仅 `src/rank.js`）：plan-a `10/10`，plan-b `7/10`。
- 综合得分（0.4 × 性能 + 0.6 × 清晰度）：plan-a `7.36`，plan-b `8.20` → 采用 **plan-b**。
- `feature/plan-b` 以 `--no-ff` 合并入 `main`（合并提交 `f8645f2`）；`feature/plan-a` 不合并、不删除，打上 `archive/plan-a-rejected` 标签并保留在共享远程。

完整过程、真实终端摘录与反思见 [`REPORT.md`](REPORT.md)。
