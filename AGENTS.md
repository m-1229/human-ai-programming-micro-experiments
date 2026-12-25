# AGENTS.md — 新会话接手卡

> 给任何新接手的 AI / 开发者会话：**先读本文件和 [`README.md`](README.md)**，再动手改代码或写记录。
> 本仓库是课程微实验记录仓库，不是产品仓库；最重要的产出是「真实、可复现、可审计的实验记录」。

## 1. 项目意图

- **课程**：《人机协同编程与工作流基础》U1–U6 共 14 周微实验（第 14 周期末考核不做）。
- **目的**：用一个个真实可复现的小实验，记录软件工程协作中的困境与纪律：依赖崩溃、覆盖丢失、推送冲突、方案评审、Schema 契约、多 AI 并发污染、交接卡、范围锁定、回归测试、里程碑度量、盲测与许可证、重构复盘。
- **每个实验的交付物**：可复现脚本 + 真实终端证据（`evidence/`）+ 中文实验记录 `REPORT.md` + 原子提交；脚本重建的临时目录 `work/` 不入库。
- **远程仓库**：`origin` = `https://github.com/m-1229/human-ai-programming-micro-experiments.git`，主分支 `main`，直接推送 `main`（单人仓库，无 PR 流程）。
- **当前进度**：`week01`–`week09`（含接手卡与交接验证、需求狂欢节裁剪与版本边界锁定、静默冲突与集成陷阱）、`week10`（回归测试套件 + MR 评审记录，A5 补强）、`week11`（可验证微里程碑与进度审计，A6）、`week12`（README 无损复现盲测 + 开源许可证排查，A6）、`week13`（技术债重构，提取模块去 rich 依赖、行为不变）已完成；`cross-validation-specpick`（真实同伴项目评审）已完成；**自选作品立项**（`project/` 数据清洗工具）已完成；`week14` 不做。

## 2. 协作三不原则（本项目绝不做的三件事）

1. **绝不强制推送共享分支**：不对 `main` 使用 `git push --force` / `--force-with-lease`；不用 `rebase` / `reset` 改写已推送历史。
2. **绝不覆盖或回退他人已推送的提交**：推送被拒时 `fetch` + 普通 `merge`，保留双方提交并逐处合并审阅。
3. **绝不推送未验证或带冲突标记的代码**：推送前确认无 `<<<<<<<` / `=======` / `>>>>>>>`，且全部测试通过。

## 3. 目录与记录约定

```text
README.md                      # 项目总览、三不原则、协作规范链接、实验索引、证据原则
AGENTS.md                      # 本文件：新会话接手卡
docs/                          # 项目级规范（如 serial-review-and-scope-lock.md）
experiments/
├── README.md                  # 实验目录表
├── weekNN-<topic>/            # 第 NN 周微实验
│   ├── README.md              # 说明 + 复现入口
│   ├── REPORT.md              # 中文实验记录（目的 / 步骤 / 真实证据 / 结论 / 反思）
│   ├── evidence/              # 真实终端输出日志（两位序号-含义.log）与留档文件
│   ├── run_experiment.sh      # 一键复现：重建 work/ 并重写 evidence/（week01 为 Python 复现步骤）
│   ├── templates/             # 脚本用模板（演示项目源码、契约、文档等）
│   └── work/                  # 脚本重建的演练目录，已 gitignore，不纳入仓库
└── cross-validation-specpick/ # 同伴项目 SpecPick 评审记录（REPORT.md / REVIEW-CHECKLIST.md / evidence/）
```

- 目录命名：`experiments/weekNN-<topic>/`（两位数周次 + 英文短横线主题）。
- `REPORT.md` 结构：**目的、步骤、真实终端输出/报错证据、结论、反思**；必须中文。
- **真实证据原则**：运行命令、报错堆栈、测试输出、Git 输出均真实执行并落盘到 `evidence/`；无法真实完成或模拟的环节（如无真实同伴）必须如实标注，**严禁编造**。
- 演示项目与实验产物一律放已忽略的 `work/` 或 `out/`；不要把自己的临时文件提交进仓库。

## 4. 接口 / Schema 约定

### 4.1 演示项目 `focus-log-calc`（`experiments/week02-overwrite-recovery/templates/base/`，零第三方依赖，Node 内置 `node:test`）

- 模块导出：`src/stats.js`（`isValid`、`summarize`）、`src/report.js`（`loadEntries`、`renderSummary`、`run`）、`src/config.js`（`minMinutes`、`defaultTag`）。
- `summarize(entries)` 返回对象字段固定为 **camelCase**：`{ sessions, excludedSessions, totalMinutes, averageMinutes, byTag }`。
- 口径：`minutes >= 5` 为有效记录（边界 5 计入，见 `config.minMinutes`）；`averageMinutes` 四舍五入保留 1 位小数，无有效记录时为 `0`；标签缺失时记入 `未分类`（`config.defaultTag`）。
- `run()` 把 `summarize` 结果原样写入 `out/summary.json`（字段与返回值一致），终端摘要由 `renderSummary` 输出。
- 修改任何返回字段/输出文案，必须同步更新 `tests/` 中的断言与调用方；**不擅自改名**。

### 4.2 JSON Schema 契约（`experiments/week05-schema-contract/templates/contract/`）

- 契约文件：`docs/contracts/activity-event.schema.json`，JSON Schema **draft 2020-12**，`additionalProperties: false`。
- 必填字段：`user_id`、`occurred_at`、`action`、`minutes`；`user_id` 匹配 `^u_[0-9]{4}$`；`occurred_at` 必须是 UTC 秒精度 `YYYY-MM-DDTHH:mm:ssZ`（带 `+08:00` 偏移或 Unix 秒数字均非法）；`action` 为枚举；`minutes` 为 1–720 的整数。
- 校验器：`src/contracts/activity-event.js` 的 `assertActivityEvent(event, source)`，采集端出口与统计端入口都必须调用；违规抛出 `ContractViolationError`。
- 依赖精确锁定：`ajv@8.20.0`、`ajv-formats@3.0.1`（`package.json` + `package-lock.json` 入库）。

### 4.3 方案接口与协作纪律

- 第 4 周排行接口 `topTags(entries, limit)` 以合并进 `main` 的 plan-b 实现为准；落选分支保留并打 `archive/plan-a-rejected` 标签。
- 第 6 周并发协作规范见 [`docs/serial-review-and-scope-lock.md`](docs/serial-review-and-scope-lock.md)：R1 单写者（同一工作区同一时刻只允许一个会话写入）、R2 范围锁定白名单 + `scripts/check-scope.js`、R3 五道审查门（G1 范围 / G2 差异 / G3 全量测试 / G4 静默输出 / G5 原子提交与交接）、R4 命名与口径以 `main` 为准、R5 过期补丁必须在当前 `main` 上重做、R6 事故先冻结再留证再恢复再串行重放。
- 命名与口径以 `main` 为准；发现命名/口径冲突时先对齐再改，不「顺手改名」。

## 5. 关键文件

| 路径 | 说明 |
| --- | --- |
| `README.md` | 项目总览、协作三不原则、协作规范链接、实验索引、证据原则 |
| `experiments/README.md` | 实验目录表（新增周次时同步登记） |
| `docs/serial-review-and-scope-lock.md` | 单工作区串行审查与范围锁定规范（第 6 周产出） |
| `experiments/week01-dependency-crash/` | 依赖缺失崩溃；`peer-handoff/` 为同伴交接原件；`requirements.txt` 锁定 `rich==15.0.0`；`tests/test_acceptance.py` |
| `experiments/week02-overwrite-recovery/templates/base/` | `focus-log-calc` 基线项目源码、测试与数据（`src/`、`tests/`、`data/focus-log.json`） |
| `experiments/week03-push-conflict/` | 双克隆推送冲突与三不原则；`templates/` 含 seed/alice/bob/resolved 版本 |
| `experiments/week04-plan-review/` | 双分支方案评审；`templates/baseline/docs/reviews/` 为预注册评审标准与 ADR |
| `experiments/week05-schema-contract/templates/contract/` | 第 5 周 JSON Schema 契约与校验器 |
| `experiments/week06-ai-concurrent-pollution/` | 多 AI 并发污染；`templates/discipline/` 为规范与范围清单、`check-scope.js` |
| `experiments/week07-agents-handover/` | 本接手卡的交接验证实验（无文档 vs AGENTS.md + README，可一键复现） |
| `experiments/week08-scope-lock/` | 需求狂欢节裁剪与版本边界锁定（`templates/evaluate.js` 评估 + 技术拒绝函 + `FROZEN-FEATURES-v1.0.md`） |
| `experiments/week09-merge-race/` | 静默冲突与集成陷阱（`templates/feature-a|b` 改实参类型/默认参数 + `MR-REVIEW.md` 评审拦截） |
| `experiments/week10-regression/` | 回归测试套件（`npm run regression`）与 MR 评审记录（`templates/review/docs/MR-REVIEW.md`） |
| `experiments/week11-milestone/` | 可验证微里程碑地图（`MILESTONES.md`）与进度审计（commit 号 + 测试通过率） |
| `experiments/week12-readme-blindtest/` | README 无损复现盲测（`run_experiment.sh`）与第三方许可证清单（`THIRD_PARTY_NOTICES.md`） |
| `experiments/week13-refactor/` | 技术债重构（`templates/refactored/` 拆 5 模块去 rich，同一套验收测试证明行为不变） |
| `experiments/cross-validation-specpick/` | 同伴项目 SpecPick 评审记录（评审清单、作者回应栏留空待同学填写） |
| `project/` | 自选作品：数据清洗工具（`PRD.md` 立项 + `src/` 闭环 + `tests/clean.test.js` 9 条用例；零第三方依赖） |
| `LICENSE` / `README.md` | MIT 许可证 / 项目总览（含「快速开始」最小复现路径） |
| 各 `experiments/weekNN-*/run_experiment.sh` | 一键复现脚本；只重写本目录 `work/` 与 `evidence/`，不改课程仓库本身 |
| 各 `experiments/weekNN-*/evidence/` | 真实终端日志与留档；被 `REPORT.md` 引用，不随意删除或改写 |

## 6. 运行与测试指令

> 环境（实测）：Windows 11 + Git Bash；Node.js v22.x（≥ 20 即可）；Python 3.13（仅 week01 需要，标准库 `venv`）。以下命令默认在**仓库根目录**（Git Bash）执行。

| 目的 | 命令 |
| --- | --- |
| 一键复现第 2–7 周实验（重建 `work/`、重写对应 `evidence/` 日志） | `bash experiments/weekNN-<topic>/run_experiment.sh`（如 `bash experiments/week07-agents-handover/run_experiment.sh`） |
| 第 1 周环境复现 | 按 `experiments/week01-dependency-crash/README.md` 创建 `.venv`、安装 `requirements.txt`、运行脚本与 `python -m unittest discover -s tests -v` |
| 第 5 周联调（需联网安装已锁定的依赖） | 进入 `templates/contract` 或按 `run_experiment.sh` 执行 `npm install`；测试 `npm test`、`npm run contract:probe` |
| 演示项目 `focus-log-calc` 单测 | `cd experiments/week02-overwrite-recovery/templates/base && node --test --test-reporter=spec`（或 `npm test`；当前 8 条全绿） |
| 回归测试套件（第 10 周 / A5） | `cd experiments/week10-regression/templates/baseline && npm run regression`（5 条核心用例：正常 / 空值 / 非法边界，一条命令跑全量） |
| 里程碑审计（第 11 周 / A6） | `bash experiments/week11-milestone/run_experiment.sh`（真实统计提交 + 跑单测/回归/契约测试） |
| README 盲测复现（第 12 周 / A6） | `bash experiments/week12-readme-blindtest/run_experiment.sh`（新克隆到干净目录，仅按 README 复现） |
| 需求裁剪与版本边界锁定（第 8 周） | `bash experiments/week08-scope-lock/run_experiment.sh`（真实评估 3 份需求并生成拒绝函 + 冻结清单） |
| 静默冲突与集成陷阱（第 9 周） | `bash experiments/week09-merge-race/run_experiment.sh`（两分支各自绿 → 无冲突合并 → 合并后 TypeError → 评审修复绿） |
| 自选作品数据清洗工具 | `cd project && npm test`（9 条全绿）；端到端 `node src/report.js data/raw-sample.csv` |
| 技术债重构（第 13 周） | `bash experiments/week13-refactor/run_experiment.sh`（同一套 5 验收测试 + summary.json diff 证明行为不变） |
| 第 5 周契约测试（在实验脚本重建的 `work/demo-repo` 中） | `npm test`；旧结构探针 `npm run contract:probe` |
| 提交前自检 | `git status --short --branch`、`git log --oneline -5`；比对 `git rev-parse HEAD` 与 `git ls-remote origin refs/heads/main` |
| 推送 | `git push origin main` |

- 运行 `run_experiment.sh` 前确认工作区干净；脚本不会改动课程仓库本身，`work/` 已忽略。
- 脚本依赖：Git Bash / Linux / macOS；`git`、`node`、`bash`、`sha256sum`；第 5 周需联网 `npm install`。
- 任何测试失败都不得推送；修复后重新运行并更新证据。

## 7. 标准工作流（每次任务）

1. 读 [`README.md`](README.md) + 本文件 + 目标实验的 `README.md` / `REPORT.md`；
2. 按步骤真实执行；把原始命令与输出落盘到 `evidence/NN-<含义>.log`（不要手工编造输出）；
3. 写/更新中文 `REPORT.md`（目的、步骤、真实证据、结论、反思），必要时更新 `README.md` 索引；
4. 自检：测试/脚本通过、无冲突标记、`git status` 只包含预期改动；
5. **原子提交**（一个意图一个 commit，消息用 `feat(weekNN):` / `docs(weekNN):` / `chore:` / `fix(scope):` 等前缀）并 `git push origin main`；
6. 一次只做一个实验/一项任务，完成后停下并汇报「做了什么、证据在哪、commit 号」，等用户发下一项指令。

## 8. 禁止事项

- 禁止 `git push --force` / `--force-with-lease`、`rebase` / `reset` 改写已推送历史；禁止覆盖或回退他人已推送提交。
- 禁止推送未验证、测试失败或含冲突标记的代码。
- 禁止编造、篡改终端输出、测试结果或 `evidence/` 日志；未执行/无法执行必须写明原因。
- 禁止提交 `work/`、`out/`、`.workbuddy/`、`.venv/`、`node_modules/` 等本地/生成目录。
- 禁止新建第二个课程仓库或覆盖已有周次成果；禁止改写已提交的历史证据（修正需新增提交并在 `REPORT.md` 说明）。
- 禁止把未完成的周次标成「已完成」；禁止一次连续做完多个实验或跳过用户确认。
- 禁止把个人密钥、令牌、真实账号信息写入仓库；禁止 `rm -rf` 个人目录或删除他人文件。
- 禁止只口头声称「已修复/已完成」而不给出真实命令输出与 commit 号。
