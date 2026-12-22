# 第 7 周微实验 / A4 补强：无文档交接 vs AGENTS.md 交接卡

## 目的

1. 在仓库根目录建立 [`AGENTS.md`](../../AGENTS.md)（项目意图、三不原则、接口/Schema 约定、关键文件说明、运行与测试指令、禁止事项），作为新会话的「接手卡」。
2. 对比两种接手条件：
   - 场景 A（无文档）：仓库副本删除全部 `.md`，新接手者只能从代码、脚本、历史日志里翻找信息；
   - 场景 B（有交接卡）：副本只保留根目录 `README.md` + `AGENTS.md`，其余 `.md` 全部删除。
3. 两个场景都完成同一个小修改（为演示项目 `focus-log-calc` 增加 `longestMinutes` 字段并更新摘要与测试），用真实输出记录「信息可达性 / 定位成本 / 修改结果」的差异。
4. 对真实仓库根目录只读 `README.md` + `AGENTS.md` 做关键信息可达性检查（`docs-check`）。

## 复现方式

```bash
bash experiments/week07-agents-handover/run_experiment.sh
```

脚本只读课程仓库，把副本写到已忽略的 `work/`，日志写到 `evidence/`，不改动课程仓库本身。依赖：`git`、`node`（v22+）、`bash`、`diff`。

- 探针：`tools/handover_probe.js`（`--mode no-doc | with-doc | docs-check --target <dir>`）
- 日志：
  - `evidence/01-no-doc-handover.log`（场景 A 无文档副本）
  - `evidence/02-with-agents-card-handover.log`（场景 B 仅 `README.md` + `AGENTS.md`）
  - `evidence/03-root-readme-agents-keyfacts.log`（真实仓库根目录两部分文档的 10 项关键信息可达性）
- 实验记录：`REPORT.md`

## 关键结果（真实运行，2026-12-22）

| 指标 | 场景 A 无文档 | 场景 B 仅 README + AGENTS.md |
| --- | --- | --- |
| 副本内 `.md` 文档数 | 0 | 2（16.0 KB / 179 行） |
| 10 个接手问题从文档可得 | 0/10 | 10/10 |
| 从代码/脚本找线索 | 8/10（94 文件 / 4,527 行）；连同历史日志 9/10（128 文件 / 8,489 行） | 不需要 |
| 定位演示项目 | 遍历找到 7 个同名 `focus-log-calc`，只能按路径启发式猜测（12 ms，无法证实） | 按 AGENTS.md 第 5 节直接定位（0 ms） |
| 小修改结果 | 9/9 通过，改动 4 个文件 | 9/9 通过，改动 4 个文件（diff 相同） |

> 说明：本实验的「新会话」由脚本探针模拟（自动检索文档/代码并真实执行 `node --test`），不是另开一个真实 AI 会话，也没有真实同伴参与；耗时是机器执行毫秒数，不等同于人类理解所需时间。
