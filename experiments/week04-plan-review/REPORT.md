# 第 4 周微实验记录：双分支方案评审与合并取舍

- **课程**：《人机协同编程与工作流基础》· U2「方案探索与评审取舍」第 4 周
- **主题**：同一功能需求的两条实现分支、预注册评审标准、真实性能与代码清晰度测量、合并取舍与落选分支处置
- **实验日期**：2026-12-22
- **目录**：`experiments/week04-plan-review/`

## 一、实验目的

1. 针对同一个功能需求（为 `focus-log-calc` 新增标签排行 Top-K 接口 `topTags(entries, limit)`），在 `feature/plan-a` 与 `feature/plan-b` 两条分支上分别试验「清晰优先」与「性能优先」两种实现方案。
2. **先写评审标准再实现、再测量**：在创建任何实现分支之前，把硬门槛、性能测量协议、清晰度评分规则、权重与落选处置写入仓库并经 Git 提交固定下来，避免看到结果后回头修改标准。
3. 用可复现脚本真实测量两类指标：性能（真实计时中位数、p95、吞吐与结果校验和）与代码清晰度（SLOC、决策点、缩进层级、人工核对），按预注册公式计算综合得分并作出取舍。
4. 用 `--no-ff` 合并胜出方案，保留历史；对落选分支记录明确的保留/归档处置（不合并、不删除、打归档标签、写明复活条件），确保整个过程可追溯、可复现。

## 二、场景设定与诚实说明

- **需求与候选方案**：基线演示仓库 `focus-log-calc` 已有统计与报告功能。周初需求是在不改变现有行为、零新增依赖、共用契约测试 `tests/rank.contract.test.js` 的前提下实现 `topTags(entries, limit = 3)`：
  - `feature/plan-a`（清晰优先）：`Map` 汇总全部标签 → 转为数组 → 整体排序（分钟数降序、同分按标签码点升序）→ `slice(0, limit)`。
  - `feature/plan-b`（性能优先）：`Map` 汇总全部标签 → 只维护长度为 `limit` 的有序数组（二分查找插入位置并在满载时淘汰末位），避免对全部标签排序，代码中用不变量注释说明。
- **评审标准先于实现**：`docs/requirements/top-tags.md`、`docs/reviews/plan-review-criteria.md`、共用测量脚本与先行契约测试一起构成基线提交 `cefd80b`（2026-12-22 21:08:06）；基线提交当时没有 `src/rank.js`，契约测试真实报 `Cannot find module '../src/rank'`。之后才在 21:08:07、21:08:10 创建两条分支。
- **远程**：使用本地裸仓库 `work/shared.git` 作为共享远程（与第 3 周一致，课程规则允许本地裸仓库或 GitHub）；两条 `feature/*` 分支、`main` 与归档标签都推送到该远程，以便核验落选分支确实保留。
- **诚实说明**：本实验为单人完成，不需要真实同伴参与，未进行同伴交叉验证。所有 `git`、`node` 命令与输出均由 [`run_experiment.sh`](run_experiment.sh) 在本机真实执行后落盘到 `evidence/`，未手工改写；演示仓库 `work/demo-repo`、裸仓库 `work/shared.git` 与测量 JSON `work/measurements/` 均在课程仓库 `.gitignore` 忽略的 `work/` 下，不纳入课程仓库提交。演示仓库哈希与耗时随重跑变化，本记录引用 2026-12-22 21:08 那次运行的结果。

## 三、预注册评审标准（测量前冻结）

完整标准见模板 [`templates/baseline/docs/reviews/plan-review-criteria.md`](templates/baseline/docs/reviews/plan-review-criteria.md)（演示仓库中为 `docs/reviews/plan-review-criteria.md`），要点：

1. **硬门槛（任一不满足即淘汰）**：G1 共用契约测试全过；G2 既有 8 条回归测试全过；G3 同一压力数据集两方案结果校验和一致；G4 零新增依赖、分支只新增 `src/rank.js` 且不改契约测试；G5 纯函数不修改入参。
2. **性能测量协议**：
   - 主评分负载 `stress`：确定性伪随机生成 200,000 条记录、60,000 个标签、`limit = 5`，固定种子 `20261222`；只对 `topTags` 调用计时（`performance.now()`），不含数据生成。
   - 参考负载 `typical`：仓库样例 `data/focus-log.json`（10 条、`limit = 3`），**仅作参考、不计分**。
   - 每次运行 3 轮，每轮预热 3 次 + 计时 15 次（typical 为 50 + 200）；每轮取中位数，最终取 3 轮中位数的中位数；同时记录 p95。
   - 性能得分（0–10，两位小数）：快者 10.00，慢者 `10 × 快者中位数 / 慢者中位数`。
3. **清晰度评分（0–10，仅统计 `src/rank.js`）**：
   - 最大缩进层级（2 空格为 1 层，函数体为第 1 层）：≤3 得 3 分；4 得 2 分；5 得 1 分；≥6 得 0 分（满分 3）。
   - 决策点总数（`if`/`for`/`while`/`case`/`catch`/`&&`/`||`/`??`/三元 `?`，去除注释与字符串后统计）：≤8 得 3 分；9–12 得 2 分；13–18 得 1 分；≥19 得 0 分（满分 3）。
   - 有效代码行 SLOC（非空非纯注释行）：≤35 得 2 分；36–55 得 1 分；≥56 得 0 分（满分 2）。
   - 人工核对 3 项清单（导出函数与关键不变量有简洁准确注释；命名达意、无重复/死代码；控制流程自上而下易读）：满足 3 项得 2 分，2 项得 1 分，否则 0 分（满分 2）。
4. **综合决策**：综合得分 = `0.4 × 性能得分 + 0.6 × 清晰度得分`；综合高者胜出；同分依次比较清晰度、stress p95 更低者，仍相同保留 plan-a。清晰度权重更高的理由预先写明：该工具典型数据只有几十条，毫秒级以下的差异用户难以感知，可维护性长期影响更大；只有压力场景性能优势经加权仍胜出时才接受更复杂实现。
5. **落选分支处置**：保留分支与提交，不合并、不删除；在落选提交上打附注标签 `archive/plan-a-rejected` 或 `archive/plan-b-rejected` 并推送远程；落选分支视为只读归档，不继续开发；在决策记录中写明重新评估的触发条件。

## 四、实验环境（真实记录）

| 项目 | 值 |
| --- | --- |
| 操作系统 | Windows 11（`MINGW64_NT-10.0-26200 3.6.9-b4195d69.x86_64`） |
| 终端 | Git Bash（`bash run_experiment.sh`） |
| Git | `git version 2.55.0.windows.3` |
| Node.js | `v22.23.4`（内置 `node:test`、`perf_hooks`、`crypto`，零第三方依赖） |
| 共享远程 | 本地裸仓库 `work/shared.git`（`git init --bare -b main`） |
| 克隆/仓库配置 | `core.quotepath=false`、`core.autocrlf=false`，保证中文与换行不干扰状态判断 |

## 五、操作步骤

1. **基线：先提交需求、评审标准与测量工具，再有任何实现**
   - 把需求文档、预注册评审标准、共用基准/清晰度/评分脚本、先行契约测试与既有项目代码放入 `work/demo-repo`。
   - 仅运行既有回归测试确认基线功能正常（8/8 通过）；单独运行先行契约测试确认其真实失败（缺少 `src/rank.js`），形成「红基线」。
   - 以单个原子提交 `cefd80b` 提交全部基线文件并推送到 `work/shared.git`。自此评审标准冻结。
2. **分支 `feature/plan-a`（清晰优先）**：从 `main` 创建分支，新增 `src/rank.js`（汇总后整体排序截取）；全部 16 条测试通过（8 条契约 + 8 条回归），清晰度统计为 SLOC 26、决策点 8、最大缩进 2；提交 `4dfdc9a` 并推送到远程。
3. **分支 `feature/plan-b`（性能优先）**：切回 `main` 再创建 `feature/plan-b`，新增 `src/rank.js`（二分插入维护有界有序数组）；全部 16 条测试通过，清晰度统计为 SLOC 43、决策点 16、最大缩进 3；提交 `3e15afa` 并推送到远程。
4. **真实测量 `plan-a`**：切到 `feature/plan-a`（`4dfdc9a557a5815f8f1b6cb802b46c2123fc2565`），先复跑 16 条测试，再运行 `clarity-metrics.js` 与 `bench-rank.js --profile stress`、`--profile typical`，结果写入 `work/measurements/plan-a-*.json`。
5. **真实测量 `plan-b`**：切到 `feature/plan-b`（`3e15afaf00773c9c2e2303a057c74a34403bf3b4`），用完全相同的脚本、种子、规模与轮次顺序测量，结果写入 `work/measurements/plan-b-*.json`。
6. **按预注册公式评审**：切回 `main`，人工核对两方案可读性清单（均满足 3 项，各得 2 分），运行 `review-score.js` 读取两份测量 JSON 计算性能分、清晰度分与综合得分，并核对两方案压力负载校验和一致。
7. **合并胜出方案、生成决策记录**：按评审结果动态确定胜出/落选分支，执行 `git merge --no-ff feature/plan-b`；在落选提交 `4dfdc9a` 上创建附注标签 `archive/plan-a-rejected`；由 `render_decision.js` 把真实测量值、加权计算与落选处置写入 `docs/reviews/top-tags-decision.md` 并单独提交 `docs(review): record top-tags plan review decision`。
8. **合并后核验与推送**：复跑 16/16 测试、排行接口样例与既有 CLI；检查 `git branch --merged main` 仅含 `feature/plan-b`、`git branch --no-merged main` 含 `feature/plan-a`、`git tag -n` 含归档标签；普通推送 `main` 与归档标签，`git ls-remote origin` 核验两条 `feature` 分支、`main` 与标签都在远程；最终工作区干净。

## 六、真实终端证据

所有原始日志位于 `evidence/`，以下为直接摘录。

### 6.1 评审标准先于实现提交，先行契约测试真实失败（红基线）

`evidence/01-baseline-criteria-before-impl.log`（节选）：

```text
$ node --test --test-reporter=spec tests/stats.test.js tests/report.test.js
✔ loadEntries：读取 10 条源数据 (0.8317ms)
...
ℹ tests 8
ℹ pass 8
ℹ fail 0
[exit code: 0]

# 先行契约测试在基线上真实失败（缺少 src/rank.js），证明契约与标准先于实现存在（红基线）。
$ node --test --test-reporter=spec tests/rank.contract.test.js
Error: Cannot find module '../src/rank'
...
✖ tests\rank.contract.test.js (60.5958ms)
ℹ tests 1
ℹ pass 0
ℹ fail 1
[exit code: 1]

$ sed -n '1,24p' docs/reviews/plan-review-criteria.md
# 标签排行接口方案评审标准（预注册）
- **状态**：在创建任何实现分支、运行任何性能测量之前确定，并提交到 `main`。
...
- **规则冻结**：本文件提交后，在本次评审结束前不得修改评分项、阈值或权重；...

$ git commit -m "chore: seed top-tags requirement and pre-registered review criteria"
[main (root-commit) cefd80b] chore: seed top-tags requirement and pre-registered review criteria
 15 files changed, 858 insertions(+)

$ git log -1 --format="%h %ad %an <%ae> %s" --date=iso
cefd80b 2026-12-22 21:08:06 +0800 Seed Maintainer <seed@example.local> chore: seed top-tags requirement and pre-registered review criteria

$ git push -u origin main
To ../shared.git
 * [new branch]      main -> main
```

基线提交 `cefd80b` 早于两条分支的创建与全部测量，且其中尚无 `src/rank.js`。

### 6.2 两条分支分别实现同一契约，测试全部通过并推送

`evidence/02-branch-plan-a.log`（节选）：

```text
$ git switch -c feature/plan-a
Switched to a new branch 'feature/plan-a'

$ node --test --test-reporter=spec
✔ 契约：样例数据默认返回前 3 名 (1.058ms)
✔ 契约：limit 截断，小数向下取整，超过种类数返回全部 (0.257ms)
✔ 契约：limit 非正数或非有限数返回空数组 (0.1123ms)
✔ 契约：无效记录被剔除，缺省标签归入未分类 (0.1072ms)
✔ 契约：同分按标签码点升序，limit 变化时顺序稳定 (0.1052ms)
✔ 契约：不修改入参，返回项只含 tag 与 minutes (0.1302ms)
✔ 契约：空输入返回空数组 (0.1029ms)
✔ 契约：确定性随机数据上与参考实现完全一致 (1.5331ms)
...（既有 8 条回归测试略）
ℹ tests 16
ℹ pass 16
ℹ fail 0
[exit code: 0]

$ node scripts/clarity-metrics.js src/rank.js
file: rank.js
totalLines: 33
sloc: 26
commentLines: 2
blankLines: 5
functionCount: 3 (compareRank, normalizeLimit, topTags)
exportedNames: topTags
decisionPoints: 8
maxIndentLevel: 2
[exit code: 0]

$ git commit -m "feat(rank): implement topTags with aggregate-then-sort (plan-a)"
[feature/plan-a 4dfdc9a] feat(rank): implement topTags with aggregate-then-sort (plan-a)
 1 file changed, 33 insertions(+)

$ git push -u origin feature/plan-a
 * [new branch]      feature/plan-a -> feature/plan-a
```

`evidence/03-branch-plan-b.log`（节选）：

```text
$ git switch main
$ git switch -c feature/plan-b
Switched to a new branch 'feature/plan-b'

$ node --test --test-reporter=spec
...（8 条契约 + 8 条回归全部通过）
ℹ tests 16
ℹ pass 16
ℹ fail 0
[exit code: 0]

$ node scripts/clarity-metrics.js src/rank.js
file: rank.js
totalLines: 54
sloc: 43
commentLines: 4
blankLines: 7
functionCount: 3 (normalizeLimit, findInsertIndex, topTags)
exportedNames: topTags
decisionPoints: 16
maxIndentLevel: 3
[exit code: 0]

$ git commit -m "perf(rank): implement topTags with bounded top-k insertion (plan-b)"
[feature/plan-b 3e15afa] perf(rank): implement topTags with bounded top-k insertion (plan-b)
 1 file changed, 54 insertions(+)

$ git push -u origin feature/plan-b
 * [new branch]      feature/plan-b -> feature/plan-b

$ git log --oneline --graph --decorate --all
* 3e15afa (HEAD -> feature/plan-b, origin/feature/plan-b) perf(rank): implement topTags with bounded top-k insertion (plan-b)
| * 4dfdc9a (origin/feature/plan-a, feature/plan-a) feat(rank): implement topTags with aggregate-then-sort (plan-a)
|/  
* cefd80b (origin/main, main) chore: seed top-tags requirement and pre-registered review criteria
```

两条分支都只新增 `src/rank.js`，共用同一份基线契约测试与测量脚本。

### 6.3 真实性能测量（同一脚本、同一机器连续执行）

`evidence/04-measure-plan-a.log`（节选）：

```text
$ git rev-parse HEAD
4dfdc9a557a5815f8f1b6cb802b46c2123fc2565

$ node scripts/bench-rank.js --profile stress --label plan-a --out ../measurements/plan-a-bench.json
# profile=stress label=plan-a entries=200000 tags=60000 limit=5 warmup=3 iterations=15 rounds=3
# checksum=c8149aa6292ebc159cf4f0c1cb07164c587a5700a157752cf4a24540d853779b
round 1: median=28.1391 ms  p95=40.4269 ms  min=24.2127 ms  max=40.4269 ms
round 2: median=29.9123 ms  p95=32.9288 ms  min=24.8871 ms  max=32.9288 ms
round 3: median=29.4677 ms  p95=44.6337 ms  min=25.8889 ms  max=44.6337 ms
summary: median-of-round-medians=29.4677 ms  p95(median of rounds)=40.4269 ms  throughput=33.94 ops/s

$ node scripts/bench-rank.js --profile typical --label plan-a --out ../measurements/plan-a-typical.json
# profile=typical label=plan-a entries=10 tags=sample limit=3 warmup=50 iterations=200 rounds=3
# checksum=163b7befbf4a737d280b5ba6bf8e724da0e8d866e32296fc5c7f70f91d142369
round 1: median=0.0018 ms  p95=0.0029 ms ...
round 2: median=0.0016 ms  p95=0.0018 ms ...
round 3: median=0.0014 ms  p95=0.0020 ms ...
summary: median-of-round-medians=0.0016 ms  p95(median of rounds)=0.0020 ms  throughput=625000 ops/s
```

`evidence/05-measure-plan-b.log`（节选）：

```text
$ git rev-parse HEAD
3e15afaf00773c9c2e2303a057c74a34403bf3b4

$ node scripts/bench-rank.js --profile stress --label plan-b --out ../measurements/plan-b-bench.json
# profile=stress label=plan-b entries=200000 tags=60000 limit=5 warmup=3 iterations=15 rounds=3
# checksum=c8149aa6292ebc159cf4f0c1cb07164c587a5700a157752cf4a24540d853779b
round 1: median=10.9862 ms  p95=27.6720 ms  min=8.9670 ms  max=27.6720 ms
round 2: median=10.0432 ms  p95=11.5177 ms  min=9.0487 ms  max=11.5177 ms
round 3: median=9.3987 ms  p95=11.2821 ms  min=8.7320 ms  max=11.2821 ms
summary: median-of-round-medians=10.0432 ms  p95(median of rounds)=11.5177 ms  throughput=99.57 ops/s

$ node scripts/bench-rank.js --profile typical --label plan-b --out ../measurements/plan-b-typical.json
# profile=typical label=plan-b entries=10 tags=sample limit=3 warmup=50 iterations=200 rounds=3
# checksum=163b7befbf4a737d280b5ba6bf8e724da0e8d866e32296fc5c7f70f91d142369
summary: median-of-round-medians=0.0015 ms  p95(median of rounds)=0.0016 ms  throughput=666666.67 ops/s
```

关键事实：两方案结果校验和完全一致（stress 为 `c8149aa6…`，typical 为 `163b7bef…`）；在 200,000 条 / 60,000 标签压力负载下，plan-b 中位数 `10.0432 ms`，比 plan-a 的 `29.4677 ms` 快约 **2.93 倍**，p95 也更低（`11.5177 ms` vs `40.4269 ms`）；在 10 条样例的典型负载下两者相差约 0.0001 ms（`0.0016` vs `0.0015 ms`），实际使用中均不可感知。

### 6.4 按预注册公式计分并合并、归档

`evidence/06-review-merge-archive.log`（节选）：

```text
$ node scripts/review-score.js --a-bench ../measurements/plan-a-bench.json --b-bench ../measurements/plan-b-bench.json --a-clarity ../measurements/plan-a-clarity.json --b-clarity ../measurements/plan-b-clarity.json --a-readable 2 --b-readable 2 --out ../measurements/review-score.json
# 按预注册标准计算方案得分（标准见 docs/reviews/plan-review-criteria.md）
硬门槛 G3 checksum 一致: 是（A=c8149aa6292ebc15… B=c8149aa6292ebc15…）

性能（stress 中位数）: plan-a=29.4677 ms (p95 40.4269 ms)  plan-b=10.0432 ms (p95 11.5177 ms)
性能得分（满分 10，占 40%）: plan-a=3.41  plan-b=10.00

清晰度（仅 src/rank.js）:
  maxIndentLevel         plan-a=       2  plan-b=       3
    -> 得分                plan-a=     3/3  plan-b=     3/3
  decisionPoints         plan-a=       8  plan-b=      16
    -> 得分                plan-a=     3/3  plan-b=     1/3
  sloc                   plan-a=      26  plan-b=      43
    -> 得分                plan-a=     2/2  plan-b=     1/2
  readability（人工）        plan-a=     2/2  plan-b=     2/2
  清晰度总分（占 60%）           plan-a=      10  plan-b=       7

综合得分 = 0.4 × 性能 + 0.6 × 清晰度:
  plan-a = 0.4 × 3.41 + 0.6 × 10 = 7.36
  plan-b = 0.4 × 10.00 + 0.6 × 7 = 8.20
胜出方案: plan-b
落选方案: plan-a
[exit code: 0]

$ git merge --no-ff feature/plan-b -m "merge: adopt plan-b for topTags after pre-registered review"
Merge made by the 'ort' strategy.
 src/rank.js | 54 ++++++++++++++++++++++++++++++++++++++++++++++++++++++
 1 file changed, 54 insertions(+)

$ git log -1 --format="%h %an <%ae> %s"
f8645f2 Seed Maintainer <seed@example.local> merge: adopt plan-b for topTags after pre-registered review

$ git tag -a "archive/plan-a-rejected" "4dfdc9a557a5815f8f1b6cb802b46c2123fc2565" -m "Archived losing plan plan-a: kept for reference, not merged into main"

# 决策记录提交
$ git commit -m "docs(review): record top-tags plan review decision"
[main da785ab] docs(review): record top-tags plan review decision
 1 file changed, 74 insertions(+)

# 合并后核验
$ node --test --test-reporter=spec
ℹ tests 16
ℹ pass 16
ℹ fail 0
[exit code: 0]

$ node -e "const { topTags } = require('./src/rank'); console.log(JSON.stringify(topTags(require('./data/focus-log.json'))))"
[{"tag":"编程","minutes":200},{"tag":"英语","minutes":55},{"tag":"阅读","minutes":10}]

$ node src/report.js
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。
已写入 out\summary.json

$ git log --oneline --graph --decorate --all
* da785ab (HEAD -> main) docs(review): record top-tags plan review decision
*   f8645f2 merge: adopt plan-b for topTags after pre-registered review
|\  
| * 3e15afa (origin/feature/plan-b, feature/plan-b) perf(rank): implement topTags with bounded top-k insertion (plan-b)
|/  
| * 4dfdc9a (tag: archive/plan-a-rejected, origin/feature/plan-a, feature/plan-a) feat(rank): implement topTags with aggregate-then-sort (plan-a)
|/  
* cefd80b (origin/main) chore: seed top-tags requirement and pre-registered review criteria

$ git branch --merged main
  feature/plan-b
* main

$ git branch --no-merged main
  feature/plan-a

$ git tag -n
archive/plan-a-rejected Archived losing plan plan-a: kept for reference, not merged into main

$ git push origin main
To ../shared.git
   cefd80b..da785ab  main -> main

$ git push origin "archive/plan-a-rejected"
 * [new tag]         archive/plan-a-rejected -> archive/plan-a-rejected

$ git ls-remote origin
da785abf20e749d8c0a3188d0303753e756b40c5	HEAD
4dfdc9a557a5815f8f1b6cb802b46c2123fc2565	refs/heads/feature/plan-a
3e15afaf00773c9c2e2303a057c74a34403bf3b4	refs/heads/feature/plan-b
da785abf20e749d8c0a3188d0303753e756b40c5	refs/heads/main
b2908c49f8492e60cf71c5d0170a2b16c9cf22f1	refs/tags/archive/plan-a-rejected
4dfdc9a557a5815f8f1b6cb802b46c2123fc2565	refs/tags/archive/plan-a-rejected^{}

$ git status --short --branch
## main...origin/main
```

完整的决策记录快照见 [`evidence/07-top-tags-decision.md`](evidence/07-top-tags-decision.md)（由本次运行真实生成并提交在演示仓库 `docs/reviews/top-tags-decision.md`）。

## 七、评审计分与取舍分析

| 维度 | plan-a（清晰优先） | plan-b（性能优先） | 说明 |
| --- | ---: | ---: | --- |
| 压力负载中位数 | 29.4677 ms | **10.0432 ms** | 200,000 条 / 60,000 标签 / limit=5；plan-b 约 2.93 倍快 |
| 压力负载 p95 | 40.4269 ms | **11.5177 ms** | 3 轮 p95 的中位数 |
| 典型负载中位数（参考） | 0.0016 ms | 0.0015 ms | 10 条样例；差异不可感知、不计分 |
| 性能得分（40%） | 3.41 | **10.00** | 慢者 = 10 × 10.0432 / 29.4677 = 3.41 |
| SLOC 得分（2） | 2（26 行） | 1（43 行） | plan-b 逻辑更长 |
| 决策点得分（3） | 3（8 个） | 1（16 个） | plan-b 二分插入与淘汰判断分支更多 |
| 缩进层级得分（3） | 3（2 层） | 3（3 层） | 均在 ≤3 档，各得满分 |
| 可读性人工核对（2） | 2 | 2 | 两方案均满足 3 项清单 |
| 清晰度总分（60%） | **10** | 7 | plan-a 明显更易读 |
| 综合得分 | 7.36 | **8.20** | 0.4×性能 + 0.6×清晰度 |

**取舍结论**：清晰度是预注册权重更高的一项，plan-a 也拿到了满分 10；但压力负载下 plan-b 的速度优势达到约 2.93 倍，使性能分从 3.41 拉到 10.00，加权后 plan-b 以 `8.20` 对 `7.36` 胜出。按规则合并 **plan-b**，保留合并提交 `f8645f2` 与 `feature/plan-b` 的历史；**plan-a** 契约测试同样全部通过、并非错误实现，只是未在当前权重下胜出，按预注册处置保留分支与提交 `4dfdc9a`、打归档标签 `archive/plan-a-rejected`（标签对象 `b2908c4`）、远程保留 `refs/heads/feature/plan-a`，不合并、不删除，并写明复活条件。若只看典型负载 10 条数据，两者几乎无差异；这一事实与「为什么仍按压力负载计分」一同如实写入决策记录与反思。

## 八、结论

1. **先写标准再测量，决策才可复核**：评审标准、权重与测量脚本在基线提交 `cefd80b` 中先于两条分支存在（当时 `src/rank.js` 不存在，先行契约测试真实失败）；后续测量与计分完全由基线中的脚本按冻结规则执行，没有事后调整阈值或权重。
2. **两条分支实现了同一契约且行为一致**：`feature/plan-a`（`4dfdc9a`）与 `feature/plan-b`（`3e15afa`）均通过 16/16 测试（8 条契约 + 8 条回归），压力与典型负载的结果校验和完全相同，满足全部硬门槛。
3. **性能指标差异真实且可解释**：在 60,000 个标签、前 5 名的压力场景下，plan-a 需对全部标签做 O(T log T) 排序，中位数 29.4677 ms；plan-b 用有界有序数组只维护前 5 名，中位数 10.0432 ms，约 2.93 倍提升，p95 也更稳定。典型 10 条数据下两者都在约 0.0015 ms 量级，差异不可感知。
4. **清晰度指标有可量化差距**：plan-a 更短（SLOC 26 vs 43）、决策点更少（8 vs 16），清晰度 10 分 vs 7 分；最大缩进层级两者均在预注册的满分档（2 与 3，均 ≤3）。
5. **按预注册公式得出取舍**：综合得分 plan-b 8.20 > plan-a 7.36，采用 plan-b 并以 `--no-ff` 合并（`f8645f2`），保留分支历史；合并后 `main` 全部 16 条测试通过、既有 CLI 输出无回归。
6. **落选分支有明确处置**：`feature/plan-a` 不合并、不删除，归档标签 `archive/plan-a-rejected` 指向 `4dfdc9a`；`git branch --merged main` 只含 plan-b，`git branch --no-merged main` 含 plan-a；`git ls-remote origin` 同时可见两条 `feature` 分支、`main` 与归档标签，决策记录写明了重新评估触发条件。

## 九、反思

- **预注册防止「先射箭再画靶」**：如果先看到 plan-b 快 2.93 倍再定权重，很容易把权重说成「性能优先」；本次先把「典型数据很小、清晰度占 60%」的理由与公式提交进 Git，再让真实数据决定结果。最终即使清晰度权重更高，plan-b 仍凭 2.93 倍性能优势胜出，这个结论比拍脑袋更有说服力。
- **清晰度指标要区分「可度量」与「可感受」**：`decisionPoints`、SLOC 能稳定区分两份实现（8 vs 16、26 vs 43），但 `maxIndentLevel` 本次两方案都在满分档（2 与 3，阈值 ≤3 均得 3 分），区分度不足；另外词法级统计不是完整 AST，模板字符串、可选链、正则等写法可能影响决策点计数，本实验两份实现风格统一、已人工逐行复核，后续如有更复杂代码应改用 AST 工具并重新预注册指标。
- **性能测量要接受噪声并提前约定统计量**：plan-b 第 1 轮中位数 10.9862 ms、第 2/3 轮降到约 9.4–10.0 ms，p95 在各轮间也有波动（27.6720 → 11.5177 → 11.2821 ms）。预注册「3 轮中位数的中位数」并同时报告 p95，比只跑一次或只报最好成绩更稳健；即便如此，结果仍受机器负载影响，跨机器比较需谨慎。
- **典型负载与压力负载的结论可能相反**：10 条样例下 plan-a 与 plan-b 都是微秒级（0.0016 vs 0.0015 ms），若只测典型负载，清晰度更高的 plan-a 可能更合适；预注册把压力负载作为主评分并事先说明理由，避免在两种负载之间事后挑选有利数据，同时在决策记录中保留典型负载结果供读者判断。
- **落选不等于失败**：plan-a 通过所有契约测试，是正确且更易读的实现。保留分支、打归档标签、写明复活条件，比直接删分支更符合可审计的工程习惯；未来若需求转为教学示例或数据规模大幅下降，可按复活条件从最新 `main` 重新评估，而不是在归档分支上继续开发。
- **局限**：单人实验，无真实同伴评审；「人工可读性核对」2 分由本人按清单打分，存在主观空间（已用 3 项清单约束并写明理由）；性能数据仅代表本机 Windows 11 + Node v22.23.4 的一次运行；演示仓库由脚本重建，重跑后的提交哈希、耗时与胜出结论可能变化，本记录引用 2026-12-22 21:08 运行。
