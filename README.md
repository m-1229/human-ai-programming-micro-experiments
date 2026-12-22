# 人机协同编程与工作流基础 · 课程微实验记录

本仓库是《人机协同编程与工作流基础》课程标准第四部分「单元教学设计（工程困境与微实验落点）」U1–U6 共 14 周微实验的记录仓库。

- 每个微实验对应 `experiments/` 下一个独立子目录（如 `experiments/week01-dependency-crash/`）。
- 每个子目录包含实验记录 `REPORT.md`、可复现代码与 `evidence/` 下的真实终端输出。
- 所有报错、测试结果、Git 输出均为本机真实运行结果，未做篡改或编造；无法真实完成的部分在记录中如实标注。
- 每个实验以原子提交（atomic commit）入库，提交历史即实验进度证据。

## 协作三不原则（本项目绝不做的三件事）

1. **绝不强制推送共享分支**：不对 `main` 等共享分支使用 `git push --force` / `--force-with-lease`，不使用 `rebase` / `reset` 改写已推送历史。
2. **绝不覆盖或回退他人已推送的提交**：遇到推送被拒时不以「我的版本为准」整体覆盖远程，必须保留双方提交并逐处合并审阅。
3. **绝不推送未验证或带冲突标记的代码**：推送前确认工作区没有冲突标记（`<<<<<<<` / `=======` / `>>>>>>>`），且全部测试通过。

> 第 3 周微实验（双克隆推送冲突）按上述原则完成碰撞与合并，证据见 [`experiments/week03-push-conflict/REPORT.md`](experiments/week03-push-conflict/REPORT.md)。

## 协作规范

- **新会话接手卡（AGENTS.md）**：[`AGENTS.md`](AGENTS.md)
  给任何新接手的 AI / 开发者会话：先读 `AGENTS.md` 和本 `README.md`。内容包括项目意图、协作三不原则、接口/Schema 约定、关键文件、运行与测试指令、标准工作流与禁止事项。交接验证（无文档 vs 仅有 `README.md` + `AGENTS.md`）见 [`experiments/week07-agents-handover/REPORT.md`](experiments/week07-agents-handover/REPORT.md)。
- **单工作区串行审查与范围锁定规范**：[`docs/serial-review-and-scope-lock.md`](docs/serial-review-and-scope-lock.md)
  针对第 6 周多 AI 并发污染事故制定：同一工作区同一时刻只允许一个 AI 会话写入；开工前登记范围锁定白名单并用 `scripts/check-scope.js` 校验；每个会话必须通过五道审查门（范围 / 差异 / 全量测试 / 静默输出 / 原子提交）后才轮到下一个；命名与口径以 `main` 为准，过期补丁必须在当前 `main` 重做。证据见 [`experiments/week06-ai-concurrent-pollution/REPORT.md`](experiments/week06-ai-concurrent-pollution/REPORT.md)。
- **回归测试套件与 MR 评审记录（A5）**：[`experiments/week10-regression/REPORT.md`](experiments/week10-regression/REPORT.md)
  为演示项目建立 `npm run regression` 一条命令跑全量的回归套件（5 条核心用例：正常 / 空值 / 非法边界），并以「分支 + 评审记录文档」模拟规范 MR 流程（3 处实质意见 + 采纳与修改证据），同时整理三不原则执行证据。

## 实验索引

| 周次 | 主题 | 目录 | 状态 |
| --- | --- | --- | --- |
| 第 1 周 | 依赖缺失崩溃与最小验收条件 | [`experiments/week01-dependency-crash`](experiments/week01-dependency-crash/REPORT.md) | 已完成 |
| 第 2 周 | 覆盖丢失与 Git 受控恢复 | [`experiments/week02-overwrite-recovery`](experiments/week02-overwrite-recovery/REPORT.md) | 已完成 |
| 第 3 周 | 推送冲突与「三不原则」 | [`experiments/week03-push-conflict`](experiments/week03-push-conflict/REPORT.md) | 已完成 |
| 第 4 周 | 双分支方案评审与合并取舍 | [`experiments/week04-plan-review`](experiments/week04-plan-review/REPORT.md) | 已完成 |
| 第 5 周 | 字段命名/时间戳不一致与 JSON Schema 契约 | [`experiments/week05-schema-contract`](experiments/week05-schema-contract/REPORT.md) | 已完成 |
| 第 6 周 | 多 AI 并发污染与串行审查纪律 | [`experiments/week06-ai-concurrent-pollution`](experiments/week06-ai-concurrent-pollution/REPORT.md) | 已完成 |
| 第 7 周 | 无文档交接 vs AGENTS.md 交接卡（A4 补强） | [`experiments/week07-agents-handover`](experiments/week07-agents-handover/REPORT.md) | 已完成 |
| 第 8 周 | 新增需求评估与版本边界锁定 | 待建 | 未开始 |
| 第 9 周 | 自动合并成功后的竞态冲突与评审拦截 | 待建 | 未开始 |
| 第 10 周 | AI 宣称修复与回归测试（A5 补强） | [`experiments/week10-regression`](experiments/week10-regression/REPORT.md) | 已完成 |
| 第 11 周 | 口头进度 vs 测试通过率 + 原子提交 | 待建 | 未开始 |
| 第 12 周 | README 盲测复现与开源许可证排查 | 待建 | 未开始 |
| 第 13 周 | 技术债重构与 AI 协同效能复盘 | 待建 | 未开始 |
| 第 14 周 | 期末综合实操考核（不做） | — | 不适用 |

## 目录约定

```text
experiments/weekNN-<topic>/
├── REPORT.md        # 实验记录：目的、操作步骤、真实证据、结论、反思
├── evidence/        # 真实终端输出日志（原始运行、报错、测试、git 输出等）
├── ...              # 该实验的代码、README、requirements、tests 等
```

## 证据原则

1. 运行命令、报错堆栈、测试输出均保存原始日志到 `evidence/`，记录中引用关键内容。
2. 需要同伴交叉验证的实验优先用本地双克隆/新会话模拟；无法模拟的如实写明跳过原因。
3. 每个实验做完即提交推送，不把多个实验混入同一个提交。
