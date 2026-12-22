# 第 6 周微实验记录：多 AI 并发污染 · 单工作区串行审查与范围锁定

- **课程**：《人机协同编程与工作流基础》· 第 6 周微实验
- **主题**：多个 AI 会话同时修改同一代码库造成命名冲突与逻辑矛盾；建立单工作区串行审查与范围锁定纪律
- **实验日期**：2026-12-22
- **目录**：`experiments/week06-ai-concurrent-pollution/`
- **项目规范**：[`docs/serial-review-and-scope-lock.md`](../../docs/serial-review-and-scope-lock.md)

## 一、实验目的

1. 用两个以上互相矛盾的修改（三个会话、三个隔离分支上的完整提案）模拟多个 AI 会话同时修改同一代码库，观察两类典型污染：
   - **命名冲突**：同一概念不同字段名（`longestMinutes` vs `maxMinutes`），以及「顺手改名」破坏既有字段（`excludedSessions` → `skippedSessions`、`totalMinutes` → `total`）；
   - **逻辑矛盾**：同一字段口径相反（仅有效记录取最大值 vs 全部原始记录取最大值；有效记录时间不变的口径被旧基线补丁覆盖）。
2. 在**同一工作区**中真实并发启动三个写入进程，复现交错落盘导致的混合状态，记录真实失败证据：静默错误输出（`undefined`）、测试失败、`CONFLICT (content)` 冲突标记。
3. 事故后把「单工作区串行审查与范围锁定」固化为可执行规范并写入仓库：单写者、范围锁定白名单 + 自动检查脚本、五道审查门（G1 范围 / G2 差异 / G3 全量测试 / G4 静默输出 / G5 原子提交）、命名口径以 `main` 为准、过期补丁必须重放、事故处置流程。
4. 按规范串行重放三个会话：通过者（A）合入；冲突者（B）被审查门拒绝并归档；过期补丁（C 原版）被拒并在当前 `main` 上重做后合入；最终仓库测试全绿、历史与审查记录可追溯。

## 二、场景设定与诚实说明

- **演示项目** `focus-log-calc`（零第三方依赖）：`src/stats.js` 的 `summarize(entries)` 输出 `sessions`、`excludedSessions`、`totalMinutes`、`averageMinutes`、`byTag`；`src/report.js` 读取 `data/focus-log.json`（10 条，8 条有效、2 条被剔除），打印汇总并写 `out/summary.json`。基线 8 条测试全绿。
- **三个会话的提案**（均在各自隔离分支上生成并自测通过）：
  - **会话 A**：新增 `longestMinutes`（只在**有效记录**中取最大值，无有效记录为 0），报告追加「最长一次 X 分钟。」。分支 `ai/session-a`，提交 `cffe85b`，9/9 通过。
  - **会话 B**：新增 `maxMinutes`（对**全部原始记录**取最大值），同时把 `excludedSessions` 改名为 `skippedSessions`，报告追加「单次最高 X 分钟。」。分支 `ai/session-b`，提交 `4be45ba`，9/9 通过。
  - **会话 C**：把 `totalMinutes` 重命名为 `total` 并同步报告与测试。分支 `ai/session-c`，提交 `ff149be`，8/8 通过。
- **如何模拟「同时」**：三个后台 bash 进程同时启动，按各自不同的节奏（0.5s–3.9s 延时，模拟不同生成/写入耗时）把整份文件 `cp` 覆盖进同一工作区 `work/demo-repo`，每一步追加带毫秒时间与 sha256 前缀的写入记录。这是真实的并发进程写同一批文件；落盘顺序由操作系统调度决定，本记录引用 2026-12-22 21:30 那次运行的实测结果（`evidence/03` 含逐字节归属核对，重跑时序可能略有差异）。
- **诚实说明**：三个「AI 会话」由脚本构造的模板与并行进程模拟，并非真实第三方 AI 服务的原始输出；A 与 B 的「双分支冲突」使用真实 `git merge` 复现；场景中的会话命名冲突与口径矛盾是为教学目的设计的。本实验所有环节均已真实完成，**没有跳过环节**；实验不依赖真实同伴或外部服务，无需同伴交叉验证。演示仓库位于被课程仓库忽略的 `work/` 下，哈希随重跑变化，本记录引用 2026-12-22 21:30 的运行（基线 `17c6e7f`、规范 `cc7ab8a`、A `78ca012`、C 重做 `62d31ea`、最终 `196677e`）。

## 三、纪律规范要点（完整见 `docs/serial-review-and-scope-lock.md`）

| 条目 | 规则 |
| --- | --- |
| R1 单写者 | 同一工作区同一时刻只允许 1 个 AI 会话处于写入中（active），其余排队（waiting）；并行只能在不同克隆/worktree 中只读探索 |
| R2 范围锁定 | 开工前在 `docs/collaboration/scope-locks/session-<id>.md` 登记允许修改的文件白名单、禁止项、口径与验收命令；提交前 `node scripts/check-scope.js <清单>` 比对 `git status --porcelain`，越界即拒 |
| R3 串行审查门 | 每个会话结束依次过五道门：G1 范围核对 → G2 差异审阅（逐文件看 `git diff`，核对命名/口径/是否删除已有功能）→ G3 全量测试 → G4 静默输出核对（无 `undefined`/`NaN`）→ G5 原子提交与交接；任一失败不得开始下一个会话 |
| R4 以 `main` 为准 | 不得重命名已合入字段、不得改变既有口径；确需变更须单独立项并同步所有调用方与测试 |
| R5 过期补丁重放 | 基于旧基线的补丁必须在当前 `main` 上重新生成并重测，禁止整文件覆盖静默回退功能 |
| R6 事故处置 | 立即冻结 → 留证（`git status`/`git diff`/测试输出）→ `git restore --worktree -- <paths>` 恢复到最近验证提交 → 按队列串行重放 |

配套落地物：规范文档 `docs/collaboration/serial-review-and-scope-lock.md`、三份范围锁定清单 `docs/collaboration/scope-locks/session-{a,b,c}.md`、范围检查脚本 `scripts/check-scope.js`、动态记录的审查日志 `docs/collaboration/review-log.md`。

## 四、实验环境（真实记录）

| 项目 | 值 |
| --- | --- |
| 操作系统 | Windows 11（`MINGW64_NT-10.0-26200 3.6.9-b4195d69.x86_64`） |
| 终端 | Git Bash（`bash run_experiment.sh`） |
| Git | `git version 2.55.0.windows.3` |
| Node.js | `v22.23.4`（零第三方依赖） |
| 并发模拟 | 3 个后台 bash 进程同时向同一工作区覆盖写入，记录毫秒时间戳与 sha256 |

## 五、操作步骤

1. **基线**（`evidence/01-baseline.log`）：复制基线到 `work/demo-repo`，初始化仓库，提交 `17c6e7f`；`npm test` 8/8 通过；`node src/report.js` 输出 `有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。`。
2. **三个隔离提案与真实合并冲突**（`evidence/02-isolated-proposals-and-merge-conflict.log`）：依次在 `ai/session-a`、`ai/session-b`、`ai/session-c` 提交三个提案并各自跑测试（A 9/9、B 9/9、C 8/8，全部自测通过）；随后在 `ai/session-a` 上 `git merge --no-commit --no-ff ai/session-b`，4 个文件真实 `CONFLICT (content)`（`src/report.js`、`src/stats.js`、`tests/report.test.js`、`tests/stats.test.js`），冲突标记同时包含 `longestMinutes` 与 `maxMinutes`/`skippedSessions`；`git merge --abort` 回到干净状态。
3. **并发污染**（`evidence/03-concurrent-pollution.log`）：回到基线 `main`，同时启动三个写入进程把各自版本的 `src/stats.js`、`src/report.js`、`tests/*.test.js` 覆盖进同一工作区。写入时序与归属核对记录在日志中；最终 4 个文件全为未提交修改且来自不同会话，无法归属单一任务。
   - `node src/report.js` 退出码 0，却输出 `……最长一次 undefined 分钟。`（静默错误结果）；
   - `npm test` 9 条中 8 通过 1 失败：`AssertionError [ERR_ASSERTION]: Expected values to be strictly equal: undefined !== 265`（`tests/report.test.js:27`）。
4. **事故处置与规范入库**（`evidence/04-restore-and-discipline.log`）：用 `git restore --worktree -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js` 恢复，`git status` 干净、`npm test` 恢复 8/8；将规范、三份范围清单、`scripts/check-scope.js` 与审查日志骨架提交为 `cc7ab8a`（`docs: add serial review and scope-lock discipline after concurrent pollution incident`）。
5. **串行重放**（`evidence/05-serial-replay-and-review-gates.log`）：
   - **会话 A（通过）**：应用 A 的 4 个白名单文件 → G1 `check-scope` 通过（4 个变更全在白名单）→ G2 `git diff` 仅新增 `longestMinutes` 与报告「最长一次」→ G3 9/9 通过 → G4 输出 `有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。 最长一次 60 分钟。` → G5 提交 `78ca012`；审查记录提交 `0639958`。
   - **会话 B（拒绝）**：应用 B 的文件 → G1 通过（路径在白名单内）→ 但 B 自带测试覆盖了 A 的测试，`npm test` **9/9 假绿** → G2 审阅 `git diff HEAD` 发现已合入的 `longestMinutes` 与「最长一次」被删除（5 行删除被 `grep` 捕获）→ G4 输出变成 `有效记录 8 条，剔除 2 条，……单次最高 60 分钟。`（A 的功能消失，且命名 `maxMinutes` 与口径「全部原始记录」和 `main` 冲突）→ 审查拒绝，`git restore --worktree` 恢复，提案留在 `ai/session-b` 并打附注标签 `archive/session-b-rejected`；审查记录提交 `0ea8c53`。
   - **会话 C 旧基线补丁（拒绝重做）**：应用 C 的旧基线文件 → G1 通过 → `npm test` **8/8 假绿** → G2 发现相对 HEAD 删除了 `longestMinutes`/「最长一次」→ G4 输出缺少「最长一次」→ 按 R5 拒绝并恢复；审查记录提交 `c455758`。
   - **会话 C 重做（通过）**：在当前 `main` 上重新生成 `totalMinutes → total` 且保留 `longestMinutes` 的文件 → G1 通过 → G2 `git diff` 仅改名并保留「最长一次」→ G3 9/9 通过 → G4 输出 `有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。 最长一次 60 分钟。` → G5 提交 `62d31ea`；审查记录提交 `196677e`。
6. **最终核验**（`evidence/06-final-verification.log`）：`npm test` 9/9 通过；`node src/report.js` 输出正确；`git log --graph --all` 显示 `main` 串行提交链与三条保留的 `ai/session-*` 分支；标签 `archive/session-b-rejected` 指向 `4be45ba`；工作区干净。

## 六、真实终端证据

所有原始日志位于 `evidence/`，以下为直接摘录（部分超长输出用 `...` 省略）。

### 6.1 三个隔离提案各自全绿，但 A 与 B 合并真实冲突

`evidence/02-isolated-proposals-and-merge-conflict.log`（节选）：

```text
$ git switch -c ai/session-a
$ npm test
ℹ tests 9
ℹ pass 9
ℹ fail 0
$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。 最长一次 60 分钟。
[ai/session-a cffe85b] proposal(session-a): add longestMinutes computed over valid records

$ git switch -c ai/session-b
$ npm test
ℹ tests 9
ℹ pass 9
ℹ fail 0
$ node src/report.js
有效记录 8 条，剔除 2 条，总计 265 分钟，平均 33.1 分钟/条，单次最高 60 分钟。
[ai/session-b 4be45ba] proposal(session-b): add maxMinutes over raw records and rename excludedSessions

$ git switch -c ai/session-c
$ npm test
ℹ tests 8
ℹ pass 8
ℹ fail 0
$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。
[ai/session-c ff149be] proposal(session-c): rename totalMinutes to total

$ git merge --no-commit --no-ff ai/session-b
Auto-merging src/report.js
CONFLICT (content): Merge conflict in src/report.js
Auto-merging src/stats.js
CONFLICT (content): Merge conflict in src/stats.js
Auto-merging tests/report.test.js
CONFLICT (content): Merge conflict in tests/report.test.js
Auto-merging tests/stats.test.js
CONFLICT (content): Merge conflict in tests/stats.test.js
Automatic merge failed; fix conflicts and then commit the result.
[exit code: 1]

$ grep -n -A 7 '^<<<<<<<' src/stats.js | head -n 22
3:<<<<<<< HEAD
4-// 会话 A 的提案：新增「最长一次专注」字段 longestMinutes（按有效记录取最大值）。
5-=======
6-// 会话 B 的提案：新增 maxMinutes（对全部原始记录取最大值，不剔除无效记录），
7-// 并顺手把 excludedSessions 重命名为 skippedSessions。
8->>>>>>> ai/session-b
...
41:<<<<<<< HEAD
42-    longestMinutes,
43-=======
```

### 6.2 同一工作区并发写入：真实混合落盘、静默错误输出、测试失败

`evidence/03-concurrent-pollution.log`（节选，写入时序与归属核对为本次运行实测）：

```text
启动三个写入进程: 21:30:36.236

# 三个进程真实写入时序（按时间排序，sha256 为写入后文件哈希）：
21:30:36.958  session-a  write src/stats.js           sha256=dd19b7325e1a
21:30:37.587  session-c  write src/stats.js           sha256=cce37e935519
21:30:38.272  session-b  write src/report.js          sha256=7e23f321f447
21:30:38.763  session-a  write tests/stats.test.js    sha256=c629fbeb562f
21:30:39.103  session-c  write src/report.js          sha256=197b122fef7d
21:30:40.573  session-a  write tests/report.test.js   sha256=51d935b16ee0
21:30:40.711  session-b  write src/stats.js           sha256=c0de6a646988
21:30:43.208  session-c  write tests/stats.test.js    sha256=efa3135b75ac
21:30:43.711  session-b  write tests/stats.test.js    sha256=3b6d7d8926fd
21:30:44.186  session-a  write src/report.js          sha256=faee510f183e
21:30:46.713  session-b  write tests/report.test.js   sha256=1ab54a4ffe8e
21:30:47.305  session-c  write tests/report.test.js   sha256=4b01dd15162f

全部写入结束: 21:30:47.397

# 落盘归属核对（把最终文件与三个会话的模板逐字节比对）：
  src/stats.js           <- session-b
  src/report.js          <- session-a
  tests/stats.test.js    <- session-b
  tests/report.test.js   <- session-c

$ git status --short --branch
## main
 M src/report.js
 M src/stats.js
 M tests/report.test.js
 M tests/stats.test.js
[exit code: 0]

$ git diff --stat
 src/report.js        |  3 ++-
 src/stats.js         | 12 +++++++++++-
 tests/report.test.js |  2 +-
 tests/stats.test.js  | 12 +++++++++---
 4 files changed, 23 insertions(+), 6 deletions(-)

$ grep -nE 'longestMinutes|maxMinutes|skippedSessions|excludedSessions|totalMinutes|total =' src/stats.js src/report.js
src/stats.js:3:// 会话 B 的提案：新增 maxMinutes（对全部原始记录取最大值，不剔除无效记录），
src/stats.js:4:// 并顺手把 excludedSessions 重命名为 skippedSessions。
src/stats.js:24:  const totalMinutes = valid.reduce((sum, entry) => sum + entry.minutes, 0);
src/stats.js:32:    skippedSessions: entries.length - valid.length,
src/stats.js:36:    maxMinutes: maxOf(entries),
src/report.js:17:  return `有效记录 ${summary.sessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。 最长一次 ${summary.longestMinutes} 分钟。`;
[exit code: 0]

$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。 最长一次 undefined 分钟。
已写入 out\summary.json
[exit code: 0]

$ npm test
...
✔ loadEntries：读取 10 条源数据
✔ renderSummary：输出包含有效条数、总分钟数、平均值
✖ run：写出 summary.json 并返回契约字段
✔ isValid：分钟数 >= 5 为有效记录（边界 5 计入）
✔ summarize：阈值过滤后得到 8 条有效记录、skippedSessions 为 2
✔ summarize：总分钟数 265，平均 33.1
✔ summarize：按标签汇总 编程 200 / 英语 55 / 阅读 10
✔ summarize：maxMinutes 对全部原始记录取最大值（含无效记录）
✔ summarize：空输入不除零
ℹ tests 9
ℹ suites 0
ℹ pass 8
ℹ fail 1
...
test at tests\report.test.js:22:1
✖ run：写出 summary.json 并返回契约字段
  AssertionError [ERR_ASSERTION]: Expected values to be strictly equal:
  
  undefined !== 265
[exit code: 1]
```

关键事实：落盘的 `src/stats.js` 来自 B（有 `maxMinutes`、`skippedSessions`，没有 `longestMinutes`），`src/report.js` 来自 A（读取 `longestMinutes`），`tests/stats.test.js` 来自 B，`tests/report.test.js` 来自 C（断言 `total`）。任何单一会话的版本都不是这个状态——这是并发污染生成的「第四个版本」。

### 6.3 恢复与规范入库

`evidence/04-restore-and-discipline.log`（节选）：

```text
$ git restore --worktree -- src/stats.js src/report.js tests/stats.test.js tests/report.test.js
[exit code: 0]

$ git status --short --branch
## main
[exit code: 0]

$ npm test
...
ℹ pass 8
ℹ fail 0
[exit code: 0]

$ grep -n '^#' docs/collaboration/serial-review-and-scope-lock.md | head -n 26
1:# 单工作区串行审查与范围锁定规范
7:## 1. 背景：一次真实的并发污染
17:## 2. 核心纪律（六条）
19:### R1 单写者：同一工作区同一时刻只允许一个 AI 会话写入
25:### R2 范围锁定：先登记白名单，再改代码
34:### R3 串行审查门：每个会话结束必须依次通过五道门
46:### R4 命名与口径以 `main` 为准，新会话不得「顺手改名」
51:### R5 过期补丁必须重放，不得整文件覆盖
56:### R6 事故处置：先冻结，再恢复，再串行重放
65:## 3. 标准操作流程（SOP）
81:## 4. 会话交接卡模板
93:## 5. 本仓库的落地方式

$ git commit -m "docs: add serial review and scope-lock discipline after concurrent pollution incident"
[main cc7ab8a] docs: add serial review and scope-lock discipline after concurrent pollution incident
```

### 6.4 串行重放：范围检查、五道门、拒绝假绿与重做

`evidence/05-serial-replay-and-review-gates.log`（节选）：

```text
# ===== 会话 A =====
$ node scripts/check-scope.js docs/collaboration/scope-locks/session-a.md
[scope] 清单: docs/collaboration/scope-locks/session-a.md
[scope] 允许修改: src/stats.js, src/report.js, tests/stats.test.js, tests/report.test.js
[scope] 当前变更: src/report.js, src/stats.js, tests/report.test.js, tests/stats.test.js
[scope] 结果: 通过——全部 4 个变更均在白名单内
[exit code: 0]

$ npm test
...
ℹ tests 9
ℹ pass 9
ℹ fail 0
[exit code: 0]

$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。 最长一次 60 分钟。

$ git commit -m "feat(stats): add longestMinutes and show it in report"
[main 78ca012] feat(stats): add longestMinutes and show it in report

# ===== 会话 B：范围合法、测试 9/9 假绿，但 G2/G4 发现删除了已合入功能 =====
$ node scripts/check-scope.js docs/collaboration/scope-locks/session-b.md
[scope] 结果: 通过——全部 4 个变更均在白名单内
[exit code: 0]

$ npm test
...
ℹ tests 9
ℹ pass 9
ℹ fail 0
[exit code: 0]

$ git diff HEAD -- src/stats.js src/report.js | grep -nE '^-.*(longestMinutes|最长一次)' | head -n 12
17:-  return `有效记录 ${summary.sessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。 最长一次 ${summary.longestMinutes} 分钟。`;
29:-// 会话 A 的提案：新增「最长一次专注」字段 longestMinutes（按有效记录取最大值）。
...

$ node src/report.js
有效记录 8 条，剔除 2 条，总计 265 分钟，平均 33.1 分钟/条，单次最高 60 分钟。
...
$ git tag -a "archive/session-b-rejected" ai/session-b -m "Rejected concurrent proposal from session-b: naming/semantic conflict with merged longestMinutes and deletes existing tests"
$ git commit -m "docs(review): record session-b rejection"
[main 0ea8c53] docs(review): record session-b rejection

# ===== 会话 C 旧基线补丁：8/8 假绿，删除 longestMinutes，被拒 =====
$ npm test
...
ℹ tests 8
ℹ pass 8
ℹ fail 0
[exit code: 0]

$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。
...
$ git commit -m "docs(review): record session-c old-baseline patch rejection"
[main c455758] docs(review): record session-c old-baseline patch rejection

# ===== 会话 C 在当前 main 上重做：保留 longestMinutes，通过 =====
$ node scripts/check-scope.js docs/collaboration/scope-locks/session-c.md
[scope] 结果: 通过——全部 4 个变更均在白名单内
[exit code: 0]

$ git diff -- src/stats.js src/report.js
...
-  return `有效记录 ${summary.sessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。 最长一次 ${summary.longestMinutes} 分钟。`;
+  return `有效记录 ${summary.sessions} 条，总计 ${summary.total} 分钟，平均 ${summary.averageMinutes} 分钟/条。 最长一次 ${summary.longestMinutes} 分钟。`;
...
-  const totalMinutes = valid.reduce((sum, entry) => sum + entry.minutes, 0);
+  const total = valid.reduce((sum, entry) => sum + entry.minutes, 0);
...
$ npm test
...
ℹ tests 9
ℹ pass 9
ℹ fail 0
[exit code: 0]

$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。 最长一次 60 分钟。

$ git commit -m "refactor(stats): rename totalMinutes to total (rebased on main)"
[main 62d31ea] refactor(stats): rename totalMinutes to total (rebased on main)
```

### 6.5 最终状态

`evidence/06-final-verification.log`（节选）：

```text
$ npm test
...
ℹ tests 9
ℹ pass 9
ℹ fail 0
[exit code: 0]

$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。 最长一次 60 分钟。
已写入 out\summary.json

$ git log --oneline --graph --decorate --all
* 196677e (HEAD -> main) docs(review): record session-c rebased approval
* 62d31ea refactor(stats): rename totalMinutes to total (rebased on main)
* c455758 docs(review): record session-c old-baseline patch rejection
* 0ea8c53 docs(review): record session-b rejection
* 0639958 docs(review): record session-a approval
* 78ca012 feat(stats): add longestMinutes and show it in report
* cc7ab8a docs: add serial review and scope-lock discipline after concurrent pollution incident
| * ff149be (ai/session-c) proposal(session-c): rename totalMinutes to total
|/  
| * 4be45ba (tag: archive/session-b-rejected, ai/session-b) proposal(session-b): add maxMinutes over raw records and rename excludedSessions
|/  
| * cffe85b (ai/session-a) proposal(session-a): add longestMinutes computed over valid records
|/  
* 17c6e7f chore: seed focus-log-calc baseline for multi-session experiment

$ git status --short --branch
## main
[exit code: 0]
```

完整审查记录快照见 [`evidence/07-review-log.md`](evidence/07-review-log.md)（由本次运行在演示仓库中动态生成并随 `docs(review)` 提交）。

## 七、结论

1. **多 AI 并发写入同一工作区的产物不是「某个会话的版本」，而是不可预期的混合版本**：三个提案单独在隔离分支上都通过测试（A 9/9、B 9/9、C 8/8），并发落盘后 `src/stats.js` 与 `tests/stats.test.js` 来自 B、`src/report.js` 来自 A、`tests/report.test.js` 来自 C；`git status` 只有 4 个无主修改，`git diff` 无法归属到任何任务。
2. **并发污染会同时制造静默错误与显式失败**：`node src/report.js` 退出码 0 却输出「最长一次 undefined 分钟。」（A 的报告读 B 的统计结果，无字段校验）；`npm test` 9 条中 8 通过 1 失败（`undefined !== 265`）。命名冲突（`longestMinutes` / `maxMinutes` / `skippedSessions` / `total`）与口径矛盾（仅有效记录 vs 全部原始记录）在 A 与 B 的普通合并中表现为 4 个文件真实 `CONFLICT (content)`。
3. **规范落地且可执行**：事故后提交的 `docs/serial-review-and-scope-lock.md` 明确单写者（R1）、范围锁定白名单 + `check-scope.js`（R2）、五道审查门（R3）、以 `main` 为准（R4）、过期补丁重放（R5）、事故处置（R6）；`check-scope.js` 通过比对 `git status --porcelain` 强制白名单，三次会话重放均实际执行并退出码 0（B 的路径合法但仍在 G2/G4 被拒，说明范围合法不等于可合入）。
4. **测试全绿不足以放行——AI 会连测试一起覆盖**：B 与 C 的旧基线提案都把自己的测试整份写回，删掉了 A 的测试，因此 `npm test` 分别呈现 9/9 与 8/8 的「假绿」；只有 G2 逐行审阅 `git diff HEAD` 发现已合入的 `longestMinutes`/「最长一次」被删除，G4 核对 CLI 输出发现功能消失，才正确拒绝。
5. **串行重放得到可追溯的干净结果**：A 通过五道门以 `78ca012` 合入；B 被拒并归档为 `archive/session-b-rejected`（`4be45ba`）；C 旧基线补丁被拒（R5），在 `main` 上重做后以 `62d31ea` 合入；最终 `main` `196677e` 测试 9/9、输出「总计 265 分钟……最长一次 60 分钟。」、工作区干净，三条 `ai/session-*` 提案分支仍保留。

## 八、反思

- **并发污染的本质是「写者没有互斥 + 缺少共享事实」**：即使每个会话都守规矩、每份提案都自测通过，只要允许多个会话同时整文件覆盖同一工作区，最终状态就取决于调度顺序。最便宜的防线不是更强的测试，而是**同一时刻只让一个会话写**（R1）和**先锁文件范围**（R2）。
- **「测试绿」是最容易被伪造的信号**：B 和 C 的提案在审查时 `npm test` 全绿，因为它们的测试文件覆盖了上一会话的测试。这提醒我们：审查必须看**差异**（有没有删已有测试/功能、有没有改口径），而不只看测试报告；全量测试要由审查者在会话改动之上跑，且 AI 不得在未审阅的情况下替换既有测试。
- **命名冲突背后是口径冲突**：`longestMinutes` 与 `maxMinutes` 表面只是名字不同，实则一个只统计有效记录、一个统计全部原始记录；如果只统一名字不统一口径，样例数据（最大值都是 60）还会让差异继续潜伏。规范把「命名与口径以 main 为准」「改名须单独立项」写死，比事后争论更省成本。
- **过期补丁是最隐蔽的回退源**：C 的原补丁只是改名，逻辑没错、测试也过，但因为它基于旧基线整文件覆盖，会静默删掉 A 刚合入的功能。R5 要求「在当前 main 上重新生成」而不是「手工挑几行合进去」，避免遗漏与冲突判断失误。
- **串行的代价与替代方案**：串行会降低并行吞吐，但每次只需等待一个会话完成并过门，远低于事故后恢复、重放与审计的成本。若确实要并行，应使用独立克隆或 `git worktree` 隔离，各自提交后通过 PR 串行评审合并，而不是共享同一个工作区。
- **局限**：三个会话由脚本模板与并行进程模拟，节奏由脚本设定（0.5s–3.9s），不是真实 AI 工具同时操作同一目录的原始会话；并发落盘的归属依赖调度时序，重跑时具体时间戳可能变化（模板哈希与设计时序一致）；`check-scope.js` 目前只做路径白名单，不检查语义越界，语义仍靠 G2 人工/AI 审阅；规范只在单仓库、单项目规模下验证，未覆盖多人远程协作与 PR 流程。本次实验无跳过环节。
