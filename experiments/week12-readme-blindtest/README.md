# 第 12 周微实验 / A6 补强：README 无损复现盲测 + 开源许可证排查

## 目的

补强课程考核 A6（可验证交付与开源合规），同时作为第 12 周微实验：

1. **加 LICENSE 并排查第三方依赖许可证**：仓库采用 MIT License，排查全部第三方依赖（Python `rich` 系、Node `ajv` 系）的许可证，确认与 MIT 兼容。
2. **README 无损复现盲测**：把仓库新克隆到干净目录，仅按 `README.md` 操作尝试复现，记录卡点并修复文档，直到「仅凭 README 即可无损复现」。

## 复现方式

```bash
bash experiments/week12-readme-blindtest/run_experiment.sh
```

脚本会 `git clone` 远程仓库到已忽略的 `work/blindtest/`，先按修复前 README 盲测（记录卡点 P1–P3），再用修复版 README 盲测（真实跑通 demo 测试与回归套件），日志写 `evidence/`。

## 交付物

- 根 [`LICENSE`](../../LICENSE)（MIT 全文）+ [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)（10 个第三方包许可证清单与兼容性结论）。
- 复现脚本 `run_experiment.sh`；实验记录 [`REPORT.md`](REPORT.md)；真实日志 `evidence/`。

## 关键结果（真实运行，2026-12-22）

| 轮次 | 输入 | 结果 |
| --- | --- | --- |
| 第 1 轮（修复前） | 只读远程旧 README | 3 个卡点全部命中：无「快速开始」、无复现命令示例、无环境说明 → 无法复现 |
| 第 2 轮（修复后） | 修复版 README（新增「快速开始」章节） | demo 测试 8/8 绿、回归套件 5/5 绿 → 无损复现成功 |
