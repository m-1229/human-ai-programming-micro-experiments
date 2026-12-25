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
- **可验证微里程碑与进度审计（A6）**：[`experiments/week11-milestone/REPORT.md`](experiments/week11-milestone/REPORT.md)
  用「口头进度 vs 测试通过率 + 原子提交记录」做进度审计，把 14 周课程拆成可验证的微型里程碑（每个里程碑以真实测试输出 + commit 号为验收证据），拒绝「只口头声称已完成」。
- **README 无损复现盲测与许可证排查（A6）**：[`experiments/week12-readme-blindtest/REPORT.md`](experiments/week12-readme-blindtest/REPORT.md)
  仓库采用 MIT License（[`LICENSE`](LICENSE)），已排查全部第三方依赖许可证兼容性（[`THIRD_PARTY_NOTICES.md`](experiments/week12-readme-blindtest/THIRD_PARTY_NOTICES.md)）；并以「新克隆到干净目录、仅按 README 操作」做无损复现盲测，记录卡点并修复文档（新增「快速开始」章节）。
- **需求狂欢节裁剪与版本边界锁定**：[`experiments/week08-scope-lock/REPORT.md`](experiments/week08-scope-lock/REPORT.md)
  收到 3 份炫酷但复杂度爆炸的新增需求（3D 动画图表 / 云端分布式同步 / 实时多人协作），依据三不原则与 5 个评估维度逐项评估，写技术拒绝函并冻结 `v1.0` 功能清单、锁定版本边界（零依赖 / 纯本地 / 单人 / 全量可测）。
- **静默冲突与集成陷阱**：[`experiments/week09-merge-race/REPORT.md`](experiments/week09-merge-race/REPORT.md)
  两分支分别改 `roundToOne` 的「实参类型」与「默认参数」，`git` 文本层无冲突自动合并，但合并后 `TypeError: value.toFixed is not a function` 静默逻辑错误，靠自动化测试 + MR 评审清单拦截并修复。
- **自选作品：数据清洗工具**：[`project/PRD.md`](project/PRD.md) + [`project/REPORT.md`](project/REPORT.md)
  从四类脚手架选「零第三方依赖」一路，立项一个纯本地数据清洗 CLI（剔空 / 去重 / 类型规范化 / 字段修剪），含三不原则声明、MVP 功能清单、验收契约、最小端到端闭环与 9 条全绿测试。
- **技术债重构**：[`experiments/week13-refactor/REPORT.md`](experiments/week13-refactor/REPORT.md)
  重访第 1 周 `focus_stats.py`，识别单文件多职责、重量级 `rich` 依赖、口径分散、无容错等技术债，用「提取函数/模块」重构为 5 个模块，并以同一套验收测试 + `summary.json` 逐字节 diff 证明行为不变。
- **AI 协同工程复盘（A7）**：[`docs/A7-retrospective.md`](docs/A7-retrospective.md)
  对第 1–13 周 + 自选作品做工程复盘：过程事实客观可查（35 个提交 + 41 条全绿测试）、人机分工证据充分（引用提交历史）、反思与改进明确（小步持续 / 一键全量测试 / 决策靠可验证依据）。
- **终期工程封包（A8）**：[`docs/A8-final-package.md`](docs/A8-final-package.md)
  仓库整洁检查 + 完整测试一条命令可运行（`bash scripts/test-all.sh`，46 条全绿）+ 关键决策说明汇总。

## 快速开始（如何复现实验）

> 本仓库是课程微实验记录仓库，每个实验都能一键复现。下面是最小复现路径。

**环境要求**：`git`、`bash`（Git Bash / Linux / macOS）、`node` v20+（第 1 周另需 `python` v3.11+，仅该周使用）。第 5 周联调需联网 `npm install`。

**1. 克隆仓库**

```bash
git clone https://github.com/m-1229/human-ai-programming-micro-experiments.git
cd human-ai-programming-micro-experiments
```

**2. 复现指定某一周实验**（以第 2 周为例）

```bash
bash experiments/week02-overwrite-recovery/run_experiment.sh
```

脚本会在已忽略的 `work/` 里重建演练目录、真实执行并重写该周 `evidence/` 日志，不会改动仓库本体。

**3. 直接跑演示项目 `focus-log-calc` 的测试**（零第三方依赖，Node 内置 `node:test`）

```bash
cd experiments/week02-overwrite-recovery/templates/base
node --test --test-reporter=spec
```

**4. 跑回归测试套件**（第 10 周 / A5，一条命令跑全量 5 条核心用例）

```bash
cd experiments/week10-regression/templates/baseline
npm run regression
```

**5. 一条命令跑全量测试**（终期封包 A8）

```bash
bash scripts/test-all.sh
```

> 更完整的运行/测试指令、接口约定与禁止事项见 [`AGENTS.md`](AGENTS.md)（新会话接手卡）。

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
| 第 8 周 | 需求狂欢节裁剪与版本边界锁定 | [`experiments/week08-scope-lock`](experiments/week08-scope-lock/REPORT.md) | 已完成 |
| 第 9 周 | 静默冲突与集成陷阱（自动合并后的语义错误与评审拦截） | [`experiments/week09-merge-race`](experiments/week09-merge-race/REPORT.md) | 已完成 |
| 第 10 周 | AI 宣称修复与回归测试（A5 补强） | [`experiments/week10-regression`](experiments/week10-regression/REPORT.md) | 已完成 |
| 第 11 周 | 口头进度 vs 测试通过率 + 原子提交（A6 补强） | [`experiments/week11-milestone`](experiments/week11-milestone/REPORT.md) | 已完成 |
| 第 12 周 | README 盲测复现与开源许可证排查（A6 补强） | [`experiments/week12-readme-blindtest`](experiments/week12-readme-blindtest/REPORT.md) | 已完成 |
| 第 13 周 | 技术债重构与 AI 协同效能复盘 | [`experiments/week13-refactor`](experiments/week13-refactor/REPORT.md) | 已完成 |
| 第 14 周 | 期末综合实操考核（不做） | — | 不适用 |
| 自选作品 | 数据清洗工具立项（PRD + 端到端闭环 + 测试） | [`project/`](project/REPORT.md) | 已完成 |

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
