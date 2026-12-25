# 第 7 周微实验 / A4 补强：无文档交接 vs AGENTS.md 交接卡

## 一、目的

- 补强课程考核 A4（文档与交接）：在仓库根目录建立新会话接手卡 `AGENTS.md`，写清项目意图、协作三不原则、接口/Schema 约定、关键文件、运行与测试指令、禁止事项。
- 同时作为第 7 周微实验，对比「无文档接手」与「只凭 `AGENTS.md` + `README.md` 接手」两种条件：
  1. 新接手者能否回答 10 个必须知道的接手问题；
  2. 定位演示项目、确认测试命令需要付出多少检索成本，是否存在歧义；
  3. 完成同一个小修改（为 `focus-log-calc` 增加 `longestMinutes` 字段，更新摘要与测试）的结果。
- 对真实仓库根目录只读 `README.md` + `AGENTS.md`，核对 10 项关键信息是否可达。

## 二、AGENTS.md 写了什么

路径：仓库根目录 [`AGENTS.md`](../../AGENTS.md)（121 行，约 11 KB），共 8 节：

1. **项目意图**：课程名称、14 周微实验（第 14 周不做）、每个实验的交付物、远程仓库与主分支、当前进度；
2. **协作三不原则**：绝不强制推送共享分支；绝不覆盖或回退他人已推送的提交；绝不推送未验证或带冲突标记的代码；
3. **目录与记录约定**：`experiments/weekNN-<topic>/` 结构、`REPORT.md` 必须中文、真实证据原则（严禁编造）、`work/` 不入库；
4. **接口 / Schema 约定**：演示项目 `focus-log-calc` 的导出模块与 `summarize` 返回字段（camelCase、口径）、第 5 周 `ActivityEvent` JSON Schema（draft 2020-12、`user_id` 形态、UTC 秒精度时间戳、`additionalProperties: false`）、第 4 周接口与第 6 周串行审查规范（R1–R6）；
5. **关键文件**：用表格列出根 `README.md`、实验索引、规范文档、各周模板与证据目录；
6. **运行与测试指令**：`run_experiment.sh`、第 1 周 Python 流程、第 5 周 `npm install`/`npm test`/`contract:probe`、`focus-log-calc` 单测 `node --test --test-reporter=spec`（当前 8 条全绿）、提交前自检与推送命令；
7. **标准工作流**：读文档 → 真实执行落盘 `evidence/` → 写中文 `REPORT.md` → 自检 → 原子提交并推送 → 停下汇报；
8. **禁止事项**：禁 force push / rebase / reset 改写已推送历史，禁推送未验证或含冲突标记的代码，禁编造证据，禁提交生成目录，禁把未完成标成已完成等。

## 三、实验设计与步骤

1. 编写 `AGENTS.md`（见上节），提交前用脚本检查两份副本。
2. 运行 `bash experiments/week07-agents-handover/run_experiment.sh`：
   - 把课程仓库当前工作树（未含 `experiments/week07-agents-handover/`）复制为两份到已忽略的 `work/`：
     - `work/no-doc`：删除所有 `.md`（副本内 `.md` 数量 0，文件总数 128）；
     - `work/with-doc`：只保留根 `README.md` 与 `AGENTS.md`，其余 `.md` 删除（副本 `.md` 为 `AGENTS.md`、`README.md` 共 2 个，合计 16.0 KB / 179 行）。
   - 用 `tools/handover_probe.js` 分别以 `--mode no-doc` 与 `--mode with-doc` 模拟「新会话」：
     - 检查文档清点；
     - 尝试回答 10 个接手问题（H1 仓库用途、H2 目录命名、H3 证据规则、H4 三不原则、H5 运行与测试命令、H6 Schema 约定、H7 不入库目录、H8 提交推送约定、H9 禁止事项、H10 当前进度）；
     - 定位演示项目 `focus-log-calc` 与确认测试命令；
     - 真实执行小修改并用 `node --test --test-reporter=spec` 运行修改前/后的测试；
     - 输出对照源模板的真实 `diff -u`。
   - 对真实仓库根目录执行 `--mode docs-check`，只读 `README.md` + `AGENTS.md` 检查 10 项关键信息可达性。
3. 全部原始输出分别落盘 `evidence/01-no-doc-handover.log`、`evidence/02-with-agents-card-handover.log`、`evidence/03-root-readme-agents-keyfacts.log`。

## 四、真实证据

### 4.1 核心对照（来自三份日志的汇总输出）

| 指标 | 场景 A：无文档 | 场景 B：仅 `README.md` + `AGENTS.md` |
| --- | --- | --- |
| 副本内 `.md` 文档数 | 0 | 2（16.0 KB / 179 行） |
| 仅凭文档回答 10 个接手问题 | 0/10（无文档可查） | **10/10** |
| 从代码/脚本/配置找线索（不含 `evidence/`） | 8/10（94 文件，185,914 字节，4,527 行） | 不需要 |
| 连同历史日志找线索（不含 `.md`） | 9/10（128 文件，346,202 字节，8,489 行），H10「当前进度」无线索 | 不需要 |
| 定位演示项目 | 遍历找到 7 个同名 `focus-log-calc` 项目，无法判断该改哪一个；按路径启发式猜测为 `experiments/week02-overwrite-recovery/templates/base`（无文档可证实），耗时 12 ms | 按 AGENTS.md 第 5 节直接定位 `experiments/week02-overwrite-recovery/templates/base/`，耗时 0 ms |
| 确认测试命令 | 读取 `package.json` 得到 `node --test --test-reporter=spec`；为确认接口契约需阅读 `src/`、`tests/` 4 个文件共 138 行 | 由 AGENTS.md 第 6 节与 `package.json` 直接得到 |
| 小修改结果 | 8/8 → **9/9 通过**，改动 4 个文件，耗时 326 ms | 8/8 → **9/9 通过**，改动 4 个文件，耗时 315 ms |
| 探针总耗时 | 431 ms | 334 ms |

### 4.2 场景 A 无文档的真实阻碍（`evidence/01-no-doc-handover.log`）

```text
## 0. 文档清点
根目录 README.md: 不存在；根目录 AGENTS.md: 不存在；副本中 .md 文档共 0 个

## 1. 仅凭文档回答 10 个接手问题
（没有任何文档：README.md / AGENTS.md 均不存在，10 个问题都无法从文档确认）

## 2. 无文档时从代码 / 脚本 / 历史日志里找线索
仅代码/脚本/配置（不含 evidence/）: 94 个文件, 185914 字节, 4527 行
连同历史日志（不含 .md）: 128 个文件, 346202 字节, 8489 行
...
  [无线索] H10 当前进度（哪些周已完成、第 14 周不做）
代码/脚本可拼凑线索: 8/10；连同历史日志: 9/10

无文档阻碍：遍历到 7 个同名 focus-log-calc 项目，无法从文档判断应改哪一个（只能询问原作者或猜测）：
  - experiments/week02-overwrite-recovery/templates/base
  - experiments/week03-push-conflict/templates/seed
  - experiments/week04-plan-review/templates/baseline
  - experiments/week05-schema-contract/templates/baseline
  - experiments/week05-schema-contract/templates/contract
  - experiments/week05-schema-contract/templates/fixed
  - experiments/week06-ai-concurrent-pollution/templates/baseline
按路径启发式猜测为 experiments/week02-overwrite-recovery/templates/base（无文档可证实）；遍历定位耗时 12 ms
从 package.json 读出测试命令: node --test --test-reporter=spec
为确认接口契约，需阅读 src/tests 4 个文件共 138 行（另有 src/config.js、data/focus-log.json 与既有测试断言语义）
```

无文档时并非完全不能干活：靠 grep 脚本注释、历史日志和 `.gitignore` 能拼出 8–9 条线索，但需要读 94 个代码/脚本文件（4,527 行）或 128 个文本文件（8,489 行）；关键阻碍是**歧义与不可证实**——7 个同名项目没有依据判断目标，接口口径（字段命名、有效记录阈值、舍入规则）只能从源码和旧断言反推，当前进度与第 14 周不做的约定完全无线索。

### 4.3 场景 B 只凭 AGENTS.md + README.md（`evidence/02-with-agents-card-handover.log`）

```text
## 0. 文档清点
根目录 README.md: 存在；根目录 AGENTS.md: 存在；副本中 .md 文档共 2 个: AGENTS.md, README.md

仅阅读 README.md + AGENTS.md（合计 16.0 KB / 179 行），不读任何实验 README/REPORT。

## 1. 仅凭文档回答 10 个接手问题
  [可达] H1 这个仓库是做什么的（课程与用途） -> 文档第 3 行: ...
  ...
  [可达] H10 当前进度（哪些周已完成、第 14 周不做） -> 文档第 70 行: - **当前进度**：`week01`–`week07`（含本接手卡与交接验证）已完成；...
文档可达: 10/10

按 AGENTS.md 第 5 节定位演示项目: experiments/week02-overwrite-recovery/templates/base/（耗时 0 ms）
按 AGENTS.md / package.json 确认测试命令: node --test --test-reporter=spec
```

### 4.4 两个场景的小修改结果与真实 diff

两个场景执行的是同一段修改逻辑，均通过真实 `node --test` 验证；日志末尾的 `diff -u` 显示两者改动一致，修改了 4 个文件：

- `src/stats.js`：在 `summarize` 返回值中新增 `longestMinutes: valid.length === 0 ? 0 : Math.max(...valid.map((entry) => entry.minutes))`；
- `src/report.js`：终端摘要追加 `，最长一次 ${summary.longestMinutes} 分钟`；
- `tests/stats.test.js`：空输入断言补 `longestMinutes: 0`，新增「最长单次 60 分钟（只算有效记录）」；
- `tests/report.test.js`：新增 `assert.match(text, /最长一次 60 分钟/)`。

修改前基线均为 `exit=0, pass=8, fail=0`，修改后均为：

```text
✔ summarize：最长单次 60 分钟（只算有效记录） (0.0723ms)
ℹ tests 9
ℹ pass 9
ℹ fail 0
修改后测试: exit=0, pass=9, fail=0
```

（场景 A 日志摘录；场景 B 为同一组 9 条测试通过，`修改后测试: exit=0, pass=9, fail=0`，见 `evidence/02-with-agents-card-handover.log`。）

### 4.5 真实仓库根目录关键信息可达性（`evidence/03-root-readme-agents-keyfacts.log`）

```text
README.md: 5110 字节 / 58 行
AGENTS.md: 11232 字节 / 121 行
...
文档可达: 10/10

汇总: 只读 README.md + AGENTS.md 两份文档，可达 10/10，耗时 18 ms
[probe exit code: 0]
```

真实仓库中只读根目录两份文档（不改动、不读任何实验 README/REPORT），10 个接手问题全部能找到明确出处（行号与摘录见日志）。

## 五、结论

1. **文档把「隐性知识」变成「可检索知识」**：无文档时 10 个接手问题从文档可得 0/10，需要扫描 94 个代码/脚本文件（4,527 行）或 128 个文本文件（8,489 行）也只能拼出 8–9 条线索，且「当前进度」完全无解；有 `README.md` + `AGENTS.md`（16.0 KB / 179 行）后 10/10 全部可达。
2. **文档消除歧义**：仓库里存在 7 个同名 `focus-log-calc` 演示项目，无文档时只能靠路径猜测目标；AGENTS.md 第 5 节直接给出唯一基线路径与各周模板用途，定位耗时 12 ms → 0 ms，且不再需要猜。
3. **文档降低接口确认成本**：无文档时需要读 `src/`、`tests/` 4 个文件共 138 行反推字段与口径；AGENTS.md 第 4 节直接写明导出、字段、阈值、舍入规则与「改字段必须同步测试」要求。
4. **有文档并不改变小修改的正确性，但改变可预期性**：两个场景最终都 9/9 通过、diff 一致；差异在于接手者能否事先知道「改哪里、改什么、不能改什么」。本次两场景的机器任务耗时 326 ms vs 315 ms，差距很小，因为小修改本身很简单——文档的价值主要在信息获取与歧义消除，而非缩短几毫秒的编辑时间。
5. **5 分钟目标**：只读两份文档即可 10/10 回答接手问题并定位到目标项目与测试命令，远低于 5 分钟；但必须诚实说明，本验证由脚本探针（`handover_probe.js`）按文档/目录规则自动检索并真实执行修改与测试，**不是另开一个真实 AI 会话**，也没有真实同伴参与；探针不度量人类阅读理解时间，只保证信息可达、路径唯一、修改可执行。

## 六、反思

- 写 AGENTS.md 最大的收益不是「把 README 抄一遍」，而是把**散落在各周实验里、新会话必须遵守的硬约定**集中到一处：三不原则、演示项目基线路径、字段口径、禁止事项。无文档场景中正好是这些内容最难从代码里看出来（如「当前进度」「第 14 周不做」「不擅自改名」）。
- 文档也有维护成本：`AGENTS.md` 写死了「当前进度」「测试 8 条全绿」等会变化的事实。后续每完成一周或测试数变化时必须同步更新本文件，否则交接卡会变成误导；这也是把「更新 AGENTS.md」列入每次任务收尾清单的原因。
- 本次验证的局限：探针以小修改为样本，不能代表复杂需求的理解成本；「新会话」由脚本模拟而非真实新会话盲测。后续 A5（README 盲测复现）可进一步用真实盲测补足这一环。
- 未跳过任何环节；无真实同伴参与，无需同伴交叉验证。

## 七、人机分工表（A4 补强：个人贡献清晰）

> 本节明确全课程中「哪些决策由学生本人做出、哪些由 AI 执行」，使 A4「个人贡献清晰」可被逐条审计。决策均引用对应周次与提交号，执行类事项引用证据文件。

### 7.1 学生本人做的决策（方向、取舍、范围、把关）

| 决策 | 内容 | 周次 | 引用提交 / 文件 |
| --- | --- | --- | --- |
| 协作三不原则 | 定下三条硬规则：绝不强制推送共享分支；绝不覆盖/回退他人已推送提交；绝不推送未验证或带冲突标记的代码 | week03 / week07 | `9d87e42`、`eaeb820`、`AGENTS.md` |
| 证据真实原则 | 要求每个实验落盘真实终端输出、禁编造证据、禁把未完成标成已完成 | 全程 / week07 | `eaeb820`、`AGENTS.md` 第 3/8 节 |
| 依赖崩溃归因与验收口径 | 把「能跑 ≠ 可交付」的差距锁定为四处：依赖未声明、环境未隔离、运行方式未说明、无验收标准；定下 5 条最小验收条件 | week01 | `1a36ab0`、`e216559` |
| 需求裁剪的评分维度 | 设计 5 维打分（deps/server/verifiable/effort/contract，各 0–2 分）与「拒绝/推迟/纳入」阈值规则 | week08 | `88d71d3`（`templates/evaluate.js`） |
| 三项需求的拒绝结论 | 判定 3D 图表(3/10)、云同步(0/10)、多人协作(0/10) 全部拒绝并出具技术拒绝函、锁定 `FROZEN-FEATURES-v1.0.md` | week08 | `88d71d3`、`6e2bee1` |
| 静默冲突的实验设计 | 设计「两分支改同一函数不同行、各自全绿、git 无冲突、合并后运行时报错」这一反直觉集成陷阱 | week09 | `49e95b7` |
| 评审拦截标准 | 定下 MR 评审清单 3 条意见（修复后 14/14 + 5/5 全绿才放行） | week09 | `49e95b7`、`c1d2a65` |
| 自选作品选题与验收契约 | 从四类脚手架选「数据清洗工具」，定下三不原则（零第三方依赖/可自动验证/契约安全）+ F1–F8 功能清单 + 计数守恒断言 | project | `726f926` |
| 重构对象与边界 | 选定 week01 的 82 行单文件 `focus_stats.py` 为重构对象，定下「行为不变」验收标准（同一套 5 测试 + `summary.json` 逐字节 diff 一致） | week13 | `76680f3` |
| 许可证合规结论 | 判定 10 个第三方包全为宽松许可证、与 MIT 兼容、仅声明式引用不触发 BSD 再分发义务 | week12 | `8c626e5` |

### 7.2 AI 执行的事项（在既定决策下落地）

| 事项 | 说明 | 周次 | 引用 |
| --- | --- | --- | --- |
| 补工程封装 | 生成 `requirements.txt` / `README.md` / `tests/test_acceptance.py` 并跑通验证 | week01 | `1a36ab0`、`evidence/03–06` |
| 交接卡成文 | 起草 `AGENTS.md` 8 节并写交接探针脚本 | week07 | `eaeb820`、`173ab5f` |
| 打分脚本与拒绝函 | 实现 `evaluate.js`、生成 3 份技术拒绝函文本 | week08 | `88d71d3` |
| 竞态复现 | 建两分支、跑合并、捕获 `TypeError`、执行评审清单修复 | week09 | `49e95b7` |
| 数据清洗实现 | 实现 `clean.js` / `contract.js` / `report.js` 与 9 条测试 | project | `726f926` |
| 重构拆包 | 把 `focus_stats.py` 拆成 `focus_stats/` 包并去 `rich`、复跑验收 | week13 | `76680f3` |
| 盲测复现 | 跑 README 盲测、定位 3 卡点并补「快速开始」章节 | week12 | `910712f` |

### 7.3 一句话结论

人的角色是**定方向、定取舍、定验收、拦截风险**（三不原则、评分维度、拒绝结论、范围锁定、评审拦截），AI 的角色是**在既定决策下高效执行并保留真实证据**。所有决策均可追溯到具体提交号，执行均可追溯到证据日志，二者边界清晰、可审计。

## 八、结论
