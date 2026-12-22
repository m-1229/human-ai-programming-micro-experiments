# 第 10 周微实验 / A5 补强：回归测试套件 + MR 评审 + 三不原则执行证据

## 目的

补强课程考核 A5（回归测试与 MR 评审），同时作为第 10 周微实验：

1. 为演示项目 `focus-log-calc` 建立**回归测试套件**：至少 5 个核心用例，覆盖正常 / 空值 / 非法边界，一条命令跑全量，真实输出存 `evidence/`。
2. 补 **MR 代码评审记录**：用「分支 + 评审记录文档」模拟规范 MR 流程，评审意见至少 2 处实质内容，并保留采纳与修改的完整证据。
3. **整理三不原则执行证据**：把第 3 周至今各次实验中对「绝不强制推送 / 绝不覆盖回退 / 绝不推送未验证代码」三条原则的遵守动作汇总成清单。

## 复现方式

```bash
bash experiments/week10-regression/run_experiment.sh
```

脚本只读课程仓库，在已忽略的 `work/demo-repo` 里真实执行全流程，日志写 `evidence/`。依赖：`git`、`node`（v22+）、`bash`、`diff`。

## 交付物

- 回归套件：`templates/baseline/tests/regression/regression.test.js`（5 条核心用例）+ `package.json` 的 `npm run regression` 一条命令。
- MR 评审记录：`templates/review/docs/MR-REVIEW.md`（3 条意见：1 阻断 + 2 建议，含采纳与修改证据表）。
- 复现脚本：`run_experiment.sh`；实验记录 `REPORT.md`；真实日志 `evidence/`。

## 关键结果（真实运行，2026-12-22）

| 阶段 | 回归套件 | 全量单测 | 结果 |
| --- | --- | --- | --- |
| 基线 + 回归套件 | 5/5 通过 | 13/13 通过 | 绿 |
| feature/robustness 引入缺陷 | 4/5，1 条非法边界用例真实 `AssertionError`（`true !== false`） | — | 红（触发评审意见 1） |
| 按意见修复 + `--no-ff` 合并 | 5/5 通过 | 13/13 通过 | 绿 |
