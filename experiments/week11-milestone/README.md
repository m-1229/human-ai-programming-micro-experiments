# 第 11 周微实验 / A6 补强：可验证微里程碑与进度审计

## 目的

补强课程考核 A6（可验证交付），同时作为第 11 周微实验：

用「口头进度 vs 测试通过率 + 原子提交记录」做进度审计，把 14 周课程拆成可验证的微型里程碑（每个里程碑以真实 commit 号 + 测试输出为验收证据），拒绝「只口头声称已完成」。

## 复现方式

```bash
bash experiments/week11-milestone/run_experiment.sh
```

脚本真实统计原子提交（`git log` / `git rev-list --count`）并真实运行各演示项目测试（单测 / 回归 / 契约），输出写 `evidence/01-milestone-audit.log`，作为里程碑验收证据。

## 交付物

- [`MILESTONES.md`](MILESTONES.md)：14 周 → 11 个已达成 + 4 个待做里程碑的可验证地图（每个含 commit 号 + 测试通过率）。
- 复现脚本 `run_experiment.sh`；实验记录 [`REPORT.md`](REPORT.md)；真实日志 `evidence/01-milestone-audit.log`。

## 关键结果（真实运行，2026-12-22）

- 总原子提交：**23** 个，历史无冲突标记、无 force push。
- 测试通过率：demo 单测 **8/8**、回归套件 **5/5**、契约测试 **19/19**，全部 `fail=0`。
- 已达成里程碑：**11/14**（第 8、9、13 周待做，第 14 周不做）。
