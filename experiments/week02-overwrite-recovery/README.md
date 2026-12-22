# 第 2 周微实验：混乱保存覆盖丢失与 Git 受控恢复

本目录记录课程 U1 第 2 周微实验：模拟把 `最终版_v2_修改.js` 之类的杂乱草稿复制回正式文件所造成的覆盖丢失；在独立 Git 仓库中以有目的的原子提交建立可恢复基线；事故后仅对单个被误改文件执行 `git restore --worktree`，实现受控、可验证的安全恢复。

- 完整实验记录（目的、步骤、真实证据、结论、反思）：[`REPORT.md`](REPORT.md)
- 真实终端输出日志：[`evidence/`](evidence/)
- 混乱保存的三份草稿原件留档：[`evidence/messy-saves/`](evidence/messy-saves/)
- 一键复现脚本：[`run_experiment.sh`](run_experiment.sh)
- 脚本使用的文件模板：[`templates/`](templates/)

## 目录结构

```text
week02-overwrite-recovery/
├── run_experiment.sh          # 一键重建场景并生成全部真实日志
├── templates/
│   ├── base/                  # 演示项目初始文件（package.json、config/stats/report、测试、数据）
│   ├── docs/                  # 补全输出契约后的 README
│   ├── wip/                   # 事故发生时 src/report.js 上的合法未提交修改
│   ├── messy/                 # 三份「最终版」混乱草稿（含触发事故的 stats_最终版_v2_修改.js）
│   └── final/                 # 善后阶段补全的测试与 README
├── evidence/                  # 5 份真实终端日志 + messy-saves 草稿留档
├── work/                      # 脚本运行时生成（已被课程仓库 .gitignore 忽略）
│   ├── plain-folder/          # 场景 A：没有 Git 的普通文件夹
│   └── demo-repo/             # 场景 B：独立 Git 仓库（自带 .git）
├── REPORT.md                  # 实验记录
└── README.md                  # 本文件
```

> `work/` 下是脚本重建的演练目录，不纳入课程仓库提交；演示仓库的提交历史由 `run_experiment.sh` 按同样步骤重新生成，因此重跑后 commit 哈希会变化（`REPORT.md` 引用的是 2026-12-22 那次运行的哈希）。

## 环境要求

- Git 2.55+（本次实测 `git version 2.55.0.windows.3`）
- Node.js 22+（本次实测 `v22.23.4`，测试使用内置 `node:test`，零第三方依赖）
- Bash（Git Bash / Linux / macOS），以及 `sha256sum`

## 一键复现

在本目录（`experiments/week02-overwrite-recovery/`）下执行：

```bash
bash run_experiment.sh
```

脚本会清空并重建 `work/` 与 `evidence/` 下的日志，依次完成：

1. **场景 A（无 Git 对照）**：普通文件夹里基线测试 5/5 通过 → 反复另存出三个「最终版」草稿 → 把 `stats_最终版_v2_修改.js` 覆盖到 `src/stats.js` → 测试 5/5 失败、`git` 报 `not a git repository`、旧哈希无处可寻。日志：`evidence/01-nongit-disaster.log`。
2. **场景 B（独立 Git 仓库）**：`git init -b main` 后完成 4 个有目的的原子提交（骨架与数据 / 统计核心 / 报告输出 / 文档契约），每个代码提交前测试全绿。日志：`evidence/02-repo-init-atomic-commits.log`。
3. **事故现场**：保留 `src/report.js` 上一处合法未提交修改；在 `src/` 下生成三个混乱草稿，并把 `stats_最终版_v2_修改.js` 覆盖成 `src/stats.js`；测试 1 通过 7 失败，命令行报 `ReferenceError: roundToOne is not defined`。日志：`evidence/03-chaos-overwrite.log`。
4. **受控恢复**：确认暂存区干净后执行 `git restore --worktree -- src/stats.js`；只有 `src/stats.js` 回到 HEAD 版本（blob 哈希与 `HEAD:src/stats.js` 一致），`src/report.js` 的合法修改完整保留，测试恢复 8/8 通过。日志：`evidence/04-controlled-restore.log`。
5. **善后与提交**：把三份草稿原样留档到 `evidence/messy-saves/`，显式删除三个未跟踪草稿（不用 `git clean -fd`），补全测试与 README 后把合法的 `src/report.js` 修改以原子提交入库；最终测试 9/9 通过、工作区干净。日志：`evidence/05-cleanup-and-commit.log`。

## 演示项目（`work/demo-repo`）说明

这是一个零第三方依赖的专注日志统计小工具 `focus-log-calc`：

- 输入：`data/focus-log.json`（10 条记录）
- 口径：`minutes >= config.minMinutes`（5，含等于）计入汇总，平均分钟数保留 1 位小数
- 输出：终端打印汇总，并写出 `out/summary.json`（`out/` 已忽略）
- 验收：`node --test --test-reporter=spec`，最终 9 个测试全部通过
