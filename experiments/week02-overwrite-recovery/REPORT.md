# 第 2 周微实验记录：混乱保存导致的覆盖丢失与 Git 受控恢复

- **课程**：《人机协同编程与工作流基础》· U1「目标与版本起点」第 2 周
- **主题**：为什么必须用版本控制与原子提交保护工作成果
- **实验日期**：2026-12-22
- **目录**：`experiments/week02-overwrite-recovery/`

## 一、实验目的

1. 模拟真实开发中「反复另存为 `最终版` / `最终版_v2` / `最终版_v2_修改`，再在混乱中把草稿覆盖回正式文件」的事故，观察没有版本控制时的**覆盖丢失**后果。
2. 在一个独立 Git 仓库中完成**有目的的原子提交**（每次提交只做一件事、提交前测试通过），建立可恢复的干净基线。
3. 事故发生后，使用 `git restore --worktree` 只恢复**单个被误改文件**，同时完整保留其他合法的未提交修改，并用对象哈希、差异与测试验证恢复的正确性与受控范围。

## 二、场景设定与诚实说明

- **事故情境（按课程情境构造）**：在一个专注日志统计小项目 `focus-log-calc` 中，开发者直接在 `src/stats.js` 上试改，并先后另存出 `src/stats_最终版.js`、`src/stats_最终版_v2.js`、`src/stats_最终版_v2_修改.js` 三份草稿；混乱中执行 `cp "src/stats_最终版_v2_修改.js" src/stats.js`，把尚未完成的草稿覆盖到正式文件上。同时 `src/report.js` 上有一处合法的、尚未提交的输出格式改进。
- **诚实说明**：本实验为单人完成，**没有真实同伴参与**。演示项目、三份混乱草稿与事故动作均由复现脚本 [`run_experiment.sh`](run_experiment.sh) 按上述情境生成并执行；草稿原文留档在 [`evidence/messy-saves/`](evidence/messy-saves/)。
- **证据均为真实输出**：`evidence/` 下 5 份日志由脚本在 Git Bash 中实际执行 `git` / `node` / `cp` / `sha256sum` 等命令后直接落盘，未手工改写。日志中的路径对应脚本生成的 `work/plain-folder`（无 Git 对照）与 `work/demo-repo`（独立 Git 仓库）；两者都在课程仓库 `.gitignore` 忽略的 `work/` 下，不纳入课程仓库提交。
- **同伴交叉验证**：本周任务不需要他人协作即可完整本地复现，未进行真实同伴交叉验证；事故与恢复在本地两个独立目录中做了对照模拟。

## 三、实验环境（真实记录）

| 项目 | 值 |
| --- | --- |
| 操作系统 | Windows 11（`MINGW64_NT-10.0-26200`） |
| 终端 | Git Bash（`bash run_experiment.sh`） |
| Git | `git version 2.55.0.windows.3` |
| Node.js | `v22.23.4`（测试使用内置 `node:test`，演示项目零第三方依赖） |
| 校验工具 | `sha256sum`、`git hash-object`、`git rev-parse` |
| 演示仓库配置 | `core.quotepath=false`（中文文件名不再转义显示）、`core.autocrlf=false` |

## 四、操作步骤

1. **场景 A：没有 Git 的普通文件夹（对照）**
   - 在 `work/plain-folder/` 放入基线代码与测试（无 `.git`；脚本设置 `GIT_CEILING_DIRECTORIES=work/`，确保 git 不会向上发现课程仓库），运行测试确认 5/5 通过并记录 `src/stats.js` 的 sha256。
   - 放入三份「最终版」草稿，执行 `cp "src/stats_最终版_v2_修改.js" src/stats.js` 模拟覆盖。
   - 观察测试失败、哈希变化与 `git status` / `git log` 报错，确认旧版本无处可寻。
2. **场景 B：独立 Git 仓库与原子提交**
   - 在 `work/demo-repo/` 执行 `git init -b main`。
   - 按 4 个独立意图提交：① 项目骨架与样例数据；② 统计核心 `src/config.js` + `src/stats.js` 及测试；③ 报告输出 `src/report.js` 及测试；④ 文档 `README.md` 补全统计口径与输出契约。每个代码提交前先跑测试，且每次 `git add` 只写明确路径。
3. **事故现场**
   - 在 `src/report.js` 写入一处合法的未提交改进（终端输出增加标题行与剔除条数），记录 `git diff`。
   - 在 `src/` 生成三份未跟踪草稿，执行 `cp "src/stats_最终版_v2_修改.js" src/stats.js` 覆盖正式文件。
   - 运行测试与命令行，捕获真实报错；用 `git status --short`、`git diff --stat` 确认工作区处于「一处误改 + 一处合法未提交修改 + 三个未跟踪草稿」的混合状态。
4. **单文件受控恢复**
   - 先执行 `git diff --cached --name-only` 确认暂存区为空（误改文件没有被 `git add`，索引仍指向 HEAD 的正确版本）。
   - 只执行一条命令：`git restore --worktree -- src/stats.js`。
   - 依次核验：`git status --short`、`git diff --name-only`、`git hash-object src/stats.js` 与 `git rev-parse HEAD:src/stats.js` 相等、`git diff -- src/stats.js` 为空、`git diff -- src/report.js` 仍保留合法修改、测试重新通过。
5. **善后与原子提交**
   - 把三份混乱草稿原样留档到 `evidence/messy-saves/`，再用显式 `rm -- <三个文件名>` 清理（不使用 `git clean -fd`）。
   - 为保留下来的 `src/report.js` 合法修改补全测试断言与 README 预期输出，以原子提交入库（代码 + 测试 + 文档同一意图）。
   - 记录最终 `git log --oneline`、`git status`、命令行输出与测试结果。

## 五、真实终端证据

所有原始日志位于 `evidence/`，以下为直接摘录。

### 5.1 无 Git 普通文件夹：覆盖后真实丢失、无法恢复

`evidence/01-nongit-disaster.log`：

```text
$ node --test --test-reporter=spec
✔ isValid：分钟数 >= 5 为有效记录（边界 5 计入）
✔ summarize：阈值过滤后得到 8 条有效记录、剔除 2 条
✔ summarize：总分钟数 265，平均 33.1
✔ summarize：按标签汇总 编程 200 / 英语 55 / 阅读 10
✔ summarize：空输入不除零
ℹ tests 5
ℹ pass 5
ℹ fail 0
[exit code: 0]

$ sha256sum src/stats.js
2d8734f94d65e6aede316b1c35c7276adc066ec1eb366f9cb6881415f310628a *src/stats.js

$ cp "src/stats_最终版_v2_修改.js" src/stats.js
[exit code: 0]

$ head -n 20 src/stats.js
'use strict';

// 混乱保存 3/3：stats_最终版_v2_修改.js
// 从 v2 继续改：把逻辑拆成 roundToOne / buildByTag，但工具函数没保存进来
...
    averageMinutes: valid.length === 0 ? 0 : roundToOne(totalMinutes / valid.length),
    byTag: buildByTag(valid),
...
module.exports = { summarize };

$ node --test --test-reporter=spec
✖ isValid：分钟数 >= 5 为有效记录（边界 5 计入）
✖ summarize：阈值过滤后得到 8 条有效记录、剔除 2 条
✖ summarize：总分钟数 265，平均 33.1
✖ summarize：按标签汇总 编程 200 / 英语 55 / 阅读 10
✖ summarize：空输入不除零
ℹ tests 5
ℹ pass 0
ℹ fail 5
...
test at tests\stats.test.js:13:1
  TypeError: isValid is not a function
test at tests\stats.test.js:19:1
  ReferenceError: roundToOne is not defined
[exit code: 1]

$ sha256sum src/stats.js
4359f0b214f0adc3c0b95012ad52d1d9823083f191e6e554c3b5559a08c5b9bf *src/stats.js

$ sha256sum src/stats_最终版*.js
f73a1926bd27108a1664a3ab402e484e78460306696fc4a46298be25a908b497 *src/stats_最终版.js
ca1d7e9e463d51789a3c4160f2bf7bb7697a316a177580c86d3e91a8760f24c4 *src/stats_最终版_v2.js
4359f0b214f0adc3c0b95012ad52d1d9823083f191e6e554c3b5559a08c5b9bf *src/stats_最终版_v2_修改.js

$ git status
fatal: not a git repository (or any of the parent directories): .git
[exit code: 128]

$ git log --oneline
fatal: not a git repository (or any of the parent directories): .git
[exit code: 128]
```

覆盖前 `src/stats.js` 的 sha256 是 `2d8734f9...`；覆盖后该哈希不存在于目录中的任何文件，且该目录没有 `.git`、没有备份，`git` 直接报 `not a git repository`（退出码 128），被覆盖的版本无法找回。

### 5.2 独立 Git 仓库：4 个有目的的原子提交

`evidence/02-repo-init-atomic-commits.log`：

```text
$ git init -b main
Initialized empty Git repository in D:/human-ai-programming-micro-experiments/experiments/week02-overwrite-recovery/work/demo-repo/.git/

$ git config user.name
m-1229
$ git config user.email
2928503731@qq.com
$ git config core.quotepath false
$ git config core.autocrlf false

$ git add -- package.json .gitignore README.md data/focus-log.json
$ git diff --cached --stat
 .gitignore          |  1 +
 README.md           | 14 ++++++++++++++
 data/focus-log.json | 12 ++++++++++++
 package.json        | 11 +++++++++++
 4 files changed, 38 insertions(+)
$ git commit -m "chore: bootstrap focus-log-calc skeleton with sample data"
[main (root-commit) 6079372] chore: bootstrap focus-log-calc skeleton with sample data
 4 files changed, 38 insertions(+)

$ git add -- src/config.js src/stats.js tests/stats.test.js
$ node --test --test-reporter=spec
ℹ tests 5
ℹ pass 5
ℹ fail 0
[exit code: 0]
$ git commit -m "feat(stats): add summarize with threshold filter"
[main 4a7d02c] feat(stats): add summarize with threshold filter
 3 files changed, 81 insertions(+)

$ git add -- src/report.js tests/report.test.js
$ node --test --test-reporter=spec
ℹ tests 8
ℹ pass 8
ℹ fail 0
[exit code: 0]
$ git commit -m "feat(report): add CLI summary renderer and JSON output"
[main 29100c4] feat(report): add CLI summary renderer and JSON output
 2 files changed, 60 insertions(+)

$ git add -- README.md
$ node --test --test-reporter=spec
ℹ tests 8
ℹ pass 8
ℹ fail 0
[exit code: 0]
$ git commit -m "docs: document summary contract and expected CLI output"
[main 8d5f716] docs: document summary contract and expected CLI output
 1 file changed, 24 insertions(+), 2 deletions(-)

$ git log --oneline --decorate
8d5f716 (HEAD -> main) docs: document summary contract and expected CLI output
29100c4 feat(report): add CLI summary renderer and JSON output
4a7d02c feat(stats): add summarize with threshold filter
6079372 chore: bootstrap focus-log-calc skeleton with sample data

$ git status --short --branch
## main
```

提交 3 之后的命令行与输出（同一日志）：

```text
$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。
已写入 out\summary.json
[exit code: 0]
```

### 5.3 事故现场：混乱保存覆盖 `src/stats.js`

`evidence/03-chaos-overwrite.log`：

```text
$ git status --short
 M src/report.js
[exit code: 0]

$ git diff -- src/report.js
...
-  return `有效记录 ${summary.sessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。`;
+  return [
+    '专注时长统计',
+    `有效记录 ${summary.sessions} 条（剔除 ${summary.excludedSessions} 条），总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。`,
+  ].join('\n');
...

$ ls -la src/
-rw-r--r-- 1 Jaman 197121  212 Dec 22 20:51 config.js
-rw-r--r-- 1 Jaman 197121 1179 Dec 22 20:51 report.js
-rw-r--r-- 1 Jaman 197121  789 Dec 22 20:51 stats.js
-rw-r--r-- 1 Jaman 197121 1032 Dec 22 20:51 stats_最终版.js
-rw-r--r-- 1 Jaman 197121  853 Dec 22 20:51 stats_最终版_v2.js
-rw-r--r-- 1 Jaman 197121  649 Dec 22 20:51 stats_最终版_v2_修改.js

$ cp "src/stats_最终版_v2_修改.js" src/stats.js
[exit code: 0]

$ git status --short
 M src/report.js
 M src/stats.js
?? src/stats_最终版.js
?? src/stats_最终版_v2.js
?? src/stats_最终版_v2_修改.js

$ git diff --stat
 src/report.js |  5 ++++-
 src/stats.js  | 21 +++++----------------
 2 files changed, 9 insertions(+), 17 deletions(-)

$ node --test --test-reporter=spec
✔ loadEntries：读取 10 条源数据
✖ renderSummary：输出包含有效条数、总分钟数、平均值
✖ run：写出 summary.json 并返回契约字段
✖ isValid：分钟数 >= 5 为有效记录（边界 5 计入）
✖ summarize：阈值过滤后得到 8 条有效记录、剔除 2 条
✖ summarize：总分钟数 265，平均 33.1
✖ summarize：按标签汇总 编程 200 / 英语 55 / 阅读 10
✖ summarize：空输入不除零
ℹ tests 8
ℹ pass 1
ℹ fail 7
...
  ReferenceError: roundToOne is not defined
      at summarize (...\work\demo-repo\src\stats.js:14:34)
  TypeError: isValid is not a function
[exit code: 1]

$ node src/report.js
...\work\demo-repo\src\stats.js:14
    averageMinutes: valid.length === 0 ? 0 : roundToOne(totalMinutes / valid.length),
                                 ^
ReferenceError: roundToOne is not defined
    at summarize (...\work\demo-repo\src\stats.js:14:34)
    at run (...\work\demo-repo\src\report.js:23:19)
[exit code: 1]
```

此时工作区里同时存在三种状态：被误改的 `src/stats.js`（未暂存）、合法未提交修改 `src/report.js`（未暂存）、三个未跟踪的混乱草稿。

### 5.4 受控恢复：只对 `src/stats.js` 执行 `git restore --worktree`

`evidence/04-controlled-restore.log`：

```text
$ git diff --cached --name-only
[exit code: 0]

$ git restore --worktree -- src/stats.js
[exit code: 0]

$ git status --short
 M src/report.js
?? src/stats_最终版.js
?? src/stats_最终版_v2.js
?? src/stats_最终版_v2_修改.js

$ git diff --name-only
src/report.js

$ git hash-object src/stats.js
12b6ffdb8199378d9b1d0c8bdb9736b12b03cd96

$ git rev-parse HEAD:src/stats.js
12b6ffdb8199378d9b1d0c8bdb9736b12b03cd96

$ git diff -- src/stats.js
[exit code: 0]

$ git diff -- src/report.js
...
+  return [
+    '专注时长统计',
+    `有效记录 ${summary.sessions} 条（剔除 ${summary.excludedSessions} 条），总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。`,
+  ].join('\n');
...

$ node --test --test-reporter=spec
✔ loadEntries：读取 10 条源数据
✔ renderSummary：输出包含有效条数、总分钟数、平均值
✔ run：写出 summary.json 并返回契约字段
✔ isValid：分钟数 >= 5 为有效记录（边界 5 计入）
✔ summarize：阈值过滤后得到 8 条有效记录、剔除 2 条
✔ summarize：总分钟数 265，平均 33.1
✔ summarize：按标签汇总 编程 200 / 英语 55 / 阅读 10
✔ summarize：空输入不除零
ℹ tests 8
ℹ pass 8
ℹ fail 0
[exit code: 0]
```

关键点：

- `git restore --worktree -- src/stats.js` 退出码 0，只影响指定路径；
- 恢复后 `src/stats.js` 的 blob 哈希 `12b6ffdb...` 与 `HEAD:src/stats.js` 完全一致，`git diff -- src/stats.js` 为空，且与事故前基线哈希一致；
- `src/report.js` 的合法修改仍在（`git diff --name-only` 只剩 `src/report.js`）；
- 三个未跟踪的混乱草稿保持原样，未被恢复命令删除；
- 测试从 1/8 通过恢复为 8/8 通过。

### 5.5 善后：留档、显式清理与合法修改的原子提交

`evidence/05-cleanup-and-commit.log`：

```text
$ ls -1                      # 在 evidence/messy-saves/ 下：三份草稿已原样留档
stats_最终版.js
stats_最终版_v2.js
stats_最终版_v2_修改.js

$ rm -- "src/stats_最终版.js" "src/stats_最终版_v2.js" "src/stats_最终版_v2_修改.js"
[exit code: 0]

$ git status --short
 M src/report.js

# 为保留下来的合法修改补全测试断言与 README 预期输出后：
$ git status --short
 M README.md
 M src/report.js
 M tests/report.test.js

$ node --test --test-reporter=spec
ℹ tests 9
ℹ pass 9
ℹ fail 0
[exit code: 0]

$ git add -- src/report.js tests/report.test.js README.md
$ git diff --cached --stat
 README.md            | 3 ++-
 src/report.js        | 5 ++++-
 tests/report.test.js | 6 ++++++
 3 files changed, 12 insertions(+), 2 deletions(-)

$ git commit -m "feat(report): show heading and excluded count in CLI summary"
[main 8424bcc] feat(report): show heading and excluded count in CLI summary
 3 files changed, 12 insertions(+), 2 deletions(-)

$ git status --short --branch
## main

$ node src/report.js
专注时长统计
有效记录 8 条（剔除 2 条），总计 265 分钟，平均 33.1 分钟/条。
已写入 out\summary.json
[exit code: 0]

$ node --test --test-reporter=spec
ℹ tests 9
ℹ pass 9
ℹ fail 0
[exit code: 0]

$ git log --oneline --decorate
8424bcc (HEAD -> main) feat(report): show heading and excluded count in CLI summary
8d5f716 docs: document summary contract and expected CLI output
29100c4 feat(report): add CLI summary renderer and JSON output
4a7d02c feat(stats): add summarize with threshold filter
6079372 chore: bootstrap focus-log-calc skeleton with sample data
```

### 5.6 演示仓库原子提交清单

| 顺序 | commit | 提交信息 | 改动文件 | 提交前验证 |
| --- | --- | --- | --- | --- |
| 1 | `6079372` | `chore: bootstrap focus-log-calc skeleton with sample data` | `package.json`、`.gitignore`、`README.md`、`data/focus-log.json` | 读取 JSON 得到 `10 entries loaded` |
| 2 | `4a7d02c` | `feat(stats): add summarize with threshold filter` | `src/config.js`、`src/stats.js`、`tests/stats.test.js` | 5/5 通过 |
| 3 | `29100c4` | `feat(report): add CLI summary renderer and JSON output` | `src/report.js`、`tests/report.test.js` | 8/8 通过 |
| 4 | `8d5f716` | `docs: document summary contract and expected CLI output` | `README.md` | 8/8 通过 |
| 5 | `8424bcc` | `feat(report): show heading and excluded count in CLI summary` | `src/report.js`、`tests/report.test.js`、`README.md` | 9/9 通过 |

## 六、结论

1. **没有版本历史时，覆盖就是永久丢失**：场景 A 中覆盖前 `src/stats.js` 的 sha256 为 `2d8734f9...`，覆盖后该内容不存在于任何文件，且无 `.git`、无备份，无法恢复；错误草稿还让 5 个测试全部失败（`TypeError: isValid is not a function`、`ReferenceError: roundToOne is not defined`）。
2. **在独立 Git 仓库中，原子提交建立了可恢复基线**：4 个提交各只做一件事，提交前测试全绿；误改发生后 `git status` 清楚区分了「已跟踪文件被改」与「未跟踪草稿」，误改可被定位到具体文件。
3. **`git restore --worktree -- src/stats.js` 实现了单文件受控恢复**：只回滚被误改的一个文件，不触碰 `src/report.js` 的合法未提交修改，也不删除未跟踪草稿；恢复后对象哈希与 `HEAD:src/stats.js` 一致、差异为空、测试由 1/8 恢复为 8/8 通过。
4. **「受控」依赖前置检查**：`--worktree` 默认从索引恢复工作区文件，本次恢复前用 `git diff --cached --name-only` 确认暂存区为空（坏版本没有被 `git add`），因此索引仍指向 HEAD 的正确版本；恢复后用哈希、差异和测试三重验证，而不是只看命令退出码。
5. **善后同样要克制**：恢复命令不会处理未跟踪的混乱草稿（它们原样保留），善后时先将其留档到 `evidence/messy-saves/`，再显式 `rm -- <三个具体文件名>`，没有使用会波及未知未跟踪文件的 `git clean -fd`；保留下来的合法修改随后以独立原子提交入库。

## 七、反思

- **「最终版_v2_修改」式命名是事故温床**：多份近乎同名的手工副本 + 用 `cp` 覆盖正式文件，使「哪份是最新的、哪份能用」只能靠记忆判断。Git 的提交历史、明确路径与原子提交替代了这种脆弱的手工版本管理。
- **Git 只能恢复「已经提交」的内容**：如果 `src/stats.js` 的好版本从未提交，`git restore --worktree` 同样无能为力；而覆盖前已存在于工作区、尚未提交的中间改动也不会被 `git restore` 找回。所以真正救命的不是事故后的恢复命令，而是**小步、及时、有目的的原子提交**。
- **恢复前先看暂存区**：`git restore --worktree` 的默认来源是索引而非直接来自 HEAD；若事故后慌乱执行了 `git add -A`，索引已被污染，单靠 `--worktree` 只会恢复出坏版本。本周日志中先验证 `git diff --cached --name-only` 为空，这是「受控」的必要一步。
- **只回滚一个文件比整体回滚更安全**：本次事故里 `src/report.js` 有合法的在途修改，如果直接 `git reset --hard` 或整仓回滚，会把它一起抹掉；按路径限定的 `git restore --worktree -- <file>` 把影响面精确限制在一个文件，再配合 `git diff --name-only` 确认剩余差异，是可验证的最小干预。
- **不要把 `git clean -fd` 当习惯动作**：恢复后工作区仍有三个未跟踪草稿，若为了「看起来干净」直接 `git clean -fd`，可能连同其他未跟踪的工作成果一起删掉。先留档、再按确切文件名删除，才符合受控原则。
- **局限**：演示仓库与事故由脚本按课程情境构造，没有真实同伴参与；`work/` 不纳入课程仓库提交，演示仓库的 commit 哈希由每次运行的时间戳决定（本记录引用 2026-12-22 20:51 那次运行的哈希）；仅在 Windows 11 + Git 2.55.0 + Node 22.23.4 下实测。
