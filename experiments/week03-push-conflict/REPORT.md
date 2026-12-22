# 第 3 周微实验记录：双克隆推送冲突与「三不原则」

- **课程**：《人机协同编程与工作流基础》· U1「目标与版本起点」第 3 周
- **主题**：两人结对同时推送不兼容修改的协同碰撞，以及协作中绝不做的三件事
- **实验日期**：2026-12-22
- **目录**：`experiments/week03-push-conflict/`

## 一、实验目的

1. 用同一远程仓库的两个独立克隆模拟两人（Alice / Bob）结对开发：双方基于同一基线各自完成修改并提交，再先后向同一个 `main` 推送互不兼容的改动。
2. 亲历真实的推送拒绝报错：`! [rejected] main -> main (non-fast-forward)`，理解「本地提交成功 ≠ 远程接受」以及 `fetch first` 与 `non-fast-forward` 两种拒绝提示的触发条件。
3. 当推送被拒后，不使用强制推送、不覆盖对方提交、不推送带冲突标记的代码，而是通过普通 `fetch` / `merge`、人工解决真实冲突、测试验证与普通 `push` 完成协作。
4. 将本项目「绝不做的三件事」（协作三不原则）明确写入实验记录与仓库文档，并逐条对照本次实验证据说明落实方式。

## 二、场景设定与诚实说明

- **远程**：使用本地裸仓库 `work/shared.git` 充当共享远程（课程规则允许「GitHub 仓库或本地裸仓库」），避免在课程仓库或真实 GitHub 分支上制造冲突历史。
- **两人**：`work/alice` 与 `work/bob` 是同一裸仓库的两个独立克隆，本地 Git 身份分别配置为 `Alice <alice@example.local>`、`Bob <bob@example.local>`，日志中的提交作者可区分两人。
- **不兼容修改**：基线项目 `focus-log-calc` 的 `src/report.js` 中，`renderSummary()` 原本只返回一行汇总。Alice 把返回值改为「标题行 + 原汇总行」，Bob 把同一行改为「带剔除条数的汇总行」，并各自更新了 `tests/report.test.js` 与 `README.md` 的预期输出——同一处代码、同一处测试末尾、同一处文档输出形成三方冲突。
- **诚实说明**：本实验为单人完成，**没有真实同伴参与**，Alice 与 Bob 由脚本创建的两个克隆与两套 Git 身份模拟。所有 `git` / `node` 输出均由 [`run_experiment.sh`](run_experiment.sh) 在本机真实执行后落盘到 `evidence/`，未手工改写。`work/` 已在课程仓库 `.gitignore` 中忽略，不纳入课程仓库提交；演示仓库的 commit 哈希随运行时间变化，本记录引用 2026-12-22 20:59 那次运行的结果。

## 三、协作三不原则（本项目绝不做的三件事）

> 同步写入仓库根目录 [`README.md`](../../README.md) 与演示仓库各版本 `README.md`。

1. **绝不强制推送共享分支**：不对 `main` 等共享分支使用 `git push --force` / `--force-with-lease`，不使用 `rebase` / `reset` 改写已推送历史。
2. **绝不覆盖或回退他人已推送的提交**：遇到推送被拒时不以「我的版本为准」整体覆盖远程，必须保留双方提交并逐处合并审阅。
3. **绝不推送未验证或带冲突标记的代码**：推送前确认工作区没有冲突标记（`<<<<<<<` / `=======` / `>>>>>>>`），且全部测试通过。

## 四、实验环境（真实记录）

| 项目 | 值 |
| --- | --- |
| 操作系统 | Windows 11（`MINGW64_NT-10.0-26200`） |
| 终端 | Git Bash（`bash run_experiment.sh`） |
| Git | `git version 2.55.0.windows.3` |
| Node.js | `v22.23.4`（内置 `node:test`，演示项目零第三方依赖） |
| 共享远程 | 本地裸仓库 `work/shared.git`（`git init --bare -b main`） |
| 克隆配置 | 克隆时 `-c core.autocrlf=false -c core.quotepath=false`，保证工作区干净、中文路径正常显示 |

## 五、操作步骤

1. **准备共享远程与两个克隆**：在 `work/seed` 构建演示项目基线并提交（提交前 8/8 测试通过），推送至裸仓库 `work/shared.git`；克隆出 `work/alice` 与 `work/bob`，分别设置 Alice / Bob 身份，确认两克隆起点相同、工作区干净。
2. **Alice 修改、提交并先推送成功**：Alice 在 `src/report.js` 增加标题行并同步修改测试与 README；本地 9/9 测试通过后 `git add` 明确路径并提交，`git push origin main` 成功。
3. **Bob 独立提交不兼容修改**：Bob 在另一份克隆里把同一行改成显示剔除条数，同样同步测试与 README；本地 9/9 测试通过后提交。
4. **Bob 推送被拒**：Bob 尚未 `fetch` 时直接 `git push origin main`，收到 `[rejected] main -> main (fetch first)`；执行 `git fetch origin` 看到远程新提交与分叉历史后再次 `git push origin main`，收到 `[rejected] main -> main (non-fast-forward)`。
5. **普通合并触发真实冲突**：Bob 执行 `git merge origin/main`（不使用 `rebase`、不使用强制推送），`README.md`、`src/report.js`、`tests/report.test.js` 同时报 `CONFLICT (content)`，`git status --short` 显示三个 `UU`，冲突标记真实写入文件。
6. **人工合并与验证**：逐处合并双方意图——保留 Alice 的标题行，同时保留 Bob 的「剔除 N 条」；清除冲突标记后用 `grep` 确认零匹配，10/10 测试通过，命令行输出同时含两处改动。
7. **合并提交与普通推送**：`git add` 三个已解决文件，`git diff --name-only --diff-filter=U` 为空，`git commit --no-edit` 生成合并提交，普通 `git push origin main` 成功。
8. **Alice 同步与最终核验**：Alice 用 `git pull --ff-only origin main` 快进到合并提交，复跑测试 10/10 通过；核对 Alice HEAD、Bob HEAD 与远程 `main` 指向同一合并提交，历史图同时保留双方提交。

## 六、真实终端证据

所有原始日志位于 `evidence/`，以下为直接摘录。

### 6.1 共享远程、种子基线基线 `e59f67e` 与两个独立克隆

`evidence/01-setup-shared-remote.log`（节选）：

```text
$ git commit -m "chore: seed focus-log-calc baseline with collaboration rules"
[main (root-commit) e59f67e] chore: seed focus-log-calc baseline with collaboration rules
 9 files changed, 192 insertions(+)

$ git log -1 --format="%h %an <%ae> %s"
e59f67e Seed Maintainer <seed@example.local> chore: seed focus-log-calc baseline with collaboration rules

$ git init --bare -b main shared.git
Initialized empty Git repository in D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared.git/

$ git push -u origin main
To ../shared.git
 * [new branch]      main -> main
branch 'main' set up to track 'origin/main'.

$ git clone -c core.autocrlf=false -c core.quotepath=false shared.git alice
Cloning into 'alice'...
done.

$ git clone -c core.autocrlf=false -c core.quotepath=false shared.git bob
Cloning into 'bob'...
done.

$ git log --oneline --decorate -1        # 在 alice 克隆中
e59f67e (HEAD -> main, origin/main, origin/HEAD) chore: seed focus-log-calc baseline with collaboration rules

$ git status --short --branch            # 两个克隆均为干净状态
## main...origin/main
```

### 6.2 Alice 修改、提交并先推送成功

`evidence/02-alice-push.log`：

```text
$ git status --short
 M README.md
 M src/report.js
 M tests/report.test.js

$ node --test --test-reporter=spec
✔ loadEntries：读取 10 条源数据
✔ renderSummary：输出包含有效条数、总分钟数、平均值
✔ run：写出 summary.json 并返回契约字段
✔ renderSummary：第一行为标题「专注时长统计」
✔ isValid：分钟数 >= 5 为有效记录（边界 5 计入）
✔ summarize：阈值过滤后得到 8 条有效记录、剔除 2 条
✔ summarize：总分钟数 265，平均 33.1
✔ summarize：按标签汇总 编程 200 / 英语 55 / 阅读 10
✔ summarize：空输入不除零
ℹ tests 9
ℹ pass 9
ℹ fail 0
[exit code: 0]

$ node src/report.js
专注时长统计
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。
已写入 out\summary.json

$ git commit -m "feat(report): add heading line to CLI summary"
[main 7ddcec5] feat(report): add heading line to CLI summary
 3 files changed, 10 insertions(+), 1 deletion(-)

$ git log -1 --format="%h %an <%ae> %s"
7ddcec5 Alice <alice@example.local> feat(report): add heading line to CLI summary

$ git push origin main
To D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared.git
   e59f67e..7ddcec5  main -> main
[exit code: 0]
```

### 6.3 Bob 提交不兼容修改，推送被拒（真实 non-fast-forward）

`evidence/03-bob-push-rejected.log`：

```text
$ git diff -- src/report.js
@@ -13,7 +13,7 @@ function loadEntries(filePath = DEFAULT_INPUT) {
 function renderSummary(summary) {
-  return `有效记录 ${summary.sessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。`;
+  return `有效记录 ${summary.sessions} 条（剔除 ${summary.excludedSessions} 条），总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。`;
 }

$ node --test --test-reporter=spec
ℹ tests 9
ℹ pass 9
ℹ fail 0
[exit code: 0]

$ node src/report.js
有效记录 8 条（剔除 2 条），总计 265 分钟，平均 33.1 分钟/条。
已写入 out\summary.json

$ git commit -m "feat(report): show excluded count in CLI summary"
[main f8ac95a] feat(report): show excluded count in CLI summary
 3 files changed, 7 insertions(+), 2 deletions(-)

$ git log -1 --format="%h %an <%ae> %s"
f8ac95a Bob <bob@example.local> feat(report): show excluded count in CLI summary

$ git log --oneline --decorate -3
f8ac95a (HEAD -> main) feat(report): show excluded count in CLI summary
e59f67e (origin/main, origin/HEAD) chore: seed focus-log-calc baseline with collaboration rules

# 第一次直接推送（尚未 fetch）：
$ git push origin main
To D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared.git
 ! [rejected]        main -> main (fetch first)
error: failed to push some refs to 'D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared.git'
hint: Updates were rejected because the remote contains work that you do not
hint: have locally. This is usually caused by another repository pushing to
hint: the same ref. If you want to integrate the remote changes, use
hint: 'git pull' before pushing again.
hint: See the 'Note about fast-forwards' in 'git push --help' for details.
[exit code: 1]

$ git fetch origin
From D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared
   e59f67e..7ddcec5  main       -> origin/main

$ git log --oneline --graph --decorate --all
* f8ac95a (HEAD -> main) feat(report): show excluded count in CLI summary
| * 7ddcec5 (origin/main, origin/HEAD) feat(report): add heading line to CLI summary
|/  
* e59f67e chore: seed focus-log-calc baseline with collaboration rules

# 看到远程新提交后再次直接推送：
$ git push origin main
To D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared.git
 ! [rejected]        main -> main (non-fast-forward)
error: failed to push some refs to 'D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared.git'
hint: Updates were rejected because the tip of your current branch is behind
hint: its remote counterpart. If you want to integrate the remote changes,
hint: use 'git pull' before pushing again.
hint: See the 'Note about fast-forwards' in 'git push --help' for details.
[exit code: 1]
```

真实碰撞发生：同一基线 `e59f67e` 上，Alice 的 `7ddcec5` 与 Bob 的 `f8ac95a` 已经分叉；Bob 的本地提交本身没问题（本地 9/9 通过），但远程 `main` 不接受非快进更新。

### 6.4 Bob 普通合并，三个文件真实冲突

`evidence/04-bob-merge-conflict.log`（完整）：

```text
$ git merge origin/main
Auto-merging README.md
CONFLICT (content): Merge conflict in README.md
Auto-merging src/report.js
CONFLICT (content): Merge conflict in src/report.js
Auto-merging tests/report.test.js
CONFLICT (content): Merge conflict in tests/report.test.js
Automatic merge failed; fix conflicts and then commit the result.
[exit code: 1]

$ git status --short
UU README.md
UU src/report.js
UU tests/report.test.js

$ grep -nE '^(<<<<<<<|=======|>>>>>>>)' README.md src/report.js tests/report.test.js
README.md:25:<<<<<<< HEAD
README.md:27:=======
README.md:30:>>>>>>> origin/main
src/report.js:16:<<<<<<< HEAD
src/report.js:18:=======
src/report.js:23:>>>>>>> origin/main
tests/report.test.js:30:<<<<<<< HEAD
tests/report.test.js:34:=======
tests/report.test.js:38:>>>>>>> origin/main

$ grep -n -A 8 '^<<<<<<<' src/report.js
16:<<<<<<< HEAD
17-  return `有效记录 ${summary.sessions} 条（剔除 ${summary.excludedSessions} 条），总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。`;
18-=======
19-  return [
20-    '专注时长统计',
21-    `有效记录 ${summary.sessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。`,
22-  ].join('\n');
23->>>>>>> origin/main
24-}
```

### 6.5 人工合并、测试通过、合并提交 `635cf0f` 与普通推送成功

`evidence/05-bob-resolve-and-push.log`：

```text
# 清除冲突标记后确认无残留：
$ grep -nE '^(<<<<<<<|=======|>>>>>>>)' README.md src/report.js tests/report.test.js
[exit code: 1]

$ node --test --test-reporter=spec
✔ loadEntries：读取 10 条源数据
✔ renderSummary：输出包含有效条数、总分钟数、平均值
✔ run：写出 summary.json 并返回契约字段
✔ renderSummary：第一行为标题「专注时长统计」
✔ renderSummary：显示被剔除的条数
✔ isValid：分钟数 >= 5 为有效记录（边界 5 计入）
✔ summarize：阈值过滤后得到 8 条有效记录、剔除 2 条
✔ summarize：总分钟数 265，平均 33.1
✔ summarize：按标签汇总 编程 200 / 英语 55 / 阅读 10
✔ summarize：空输入不除零
ℹ tests 10
ℹ pass 10
ℹ fail 0
[exit code: 0]

$ node src/report.js
专注时长统计
有效记录 8 条（剔除 2 条），总计 265 分钟，平均 33.1 分钟/条。
已写入 out\summary.json
[exit code: 0]

$ git add -- README.md src/report.js tests/report.test.js
$ git status --short
M  README.md
M  src/report.js
M  tests/report.test.js

$ git diff --name-only --diff-filter=U
[exit code: 0]

$ git commit --no-edit
[main 635cf0f] Merge remote-tracking branch 'origin/main'
[exit code: 0]

$ git log -1 --format="%h %an <%ae> %s"
635cf0f Bob <bob@example.local> Merge remote-tracking branch 'origin/main'

$ git log --oneline --graph --decorate --all
*   635cf0f (HEAD -> main) Merge remote-tracking branch 'origin/main'
|\  
| * 7ddcec5 (origin/main, origin/HEAD) feat(report): add heading line to CLI summary
* | f8ac95a feat(report): show excluded count in CLI summary
|/  
* e59f67e chore: seed focus-log-calc baseline with collaboration rules

$ git push origin main
To D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared.git
   7ddcec5..635cf0f  main -> main
[exit code: 0]

$ git status --short --branch
## main...origin/main

$ git rev-parse HEAD
635cf0f8f88cd96b81784b0eb3382b760252706c
```

### 6.6 Alice 同步与最终一致性核验

`evidence/06-alice-sync-final.log`：

```text
$ git pull --ff-only origin main
From D:/human-ai-programming-micro-experiments/experiments/week03-push-conflict/work/shared
 * branch            main       -> FETCH_HEAD
   7ddcec5..635cf0f  main       -> origin/main
Updating 7ddcec5..635cf0f
Fast-forward
 README.md            | 2 +-
 src/report.js        | 2 +-
 tests/report.test.js | 5 +++++
 3 files changed, 7 insertions(+), 2 deletions(-)
[exit code: 0]

$ git log --oneline --graph --decorate -8
*   635cf0f (HEAD -> main, origin/main, origin/HEAD) Merge remote-tracking branch 'origin/main'
|\  
| * 7ddcec5 feat(report): add heading line to CLI summary
* | f8ac95a feat(report): show excluded count in CLI summary
|/  
* e59f67e chore: seed focus-log-calc baseline with collaboration rules

$ node --test --test-reporter=spec
ℹ tests 10
ℹ pass 10
ℹ fail 0
[exit code: 0]

$ node src/report.js
专注时长统计
有效记录 8 条（剔除 2 条），总计 265 分钟，平均 33.1 分钟/条。
已写入 out\summary.json
[exit code: 0]

$ git status --short --branch
## main...origin/main

$ git rev-parse HEAD                                  # Alice 克隆
635cf0f8f88cd96b81784b0eb3382b760252706c

$ git ls-remote origin refs/heads/main               # 远程 main
635cf0f8f88cd96b81784b0eb3382b760252706c	refs/heads/main

$ git rev-parse HEAD                                  # Bob 克隆
635cf0f8f88cd96b81784b0eb3382b760252706c

$ git --git-dir=shared.git log --oneline --graph --decorate main
*   635cf0f (HEAD -> main) Merge remote-tracking branch 'origin/main'
|\  
| * 7ddcec5 feat(report): add heading line to CLI summary
* | f8ac95a feat(report): show excluded count in CLI summary
|/  
* e59f67e chore: seed focus-log-calc baseline with collaboration rules
```

最终 Alice 克隆、Bob 克隆与远程 `main` 均指向 `635cf0f8f88cd96b81784b0eb3382b760252706c`；历史图是「菱形合并」，Alice 与 Bob 的提交都保留，未被任何一方覆盖或改写。

## 七、「三不原则」执行对照

| 原则 | 本次实验中的落实与证据 | 结论 |
| --- | --- | --- |
| 1. 绝不强制推送共享分支 | 推送被拒后未使用 `--force` / `--force-with-lease`；转而 `git fetch` → `git merge origin/main` → 普通 `git push origin main`（`7ddcec5..635cf0f main -> main`，退出码 0）；历史中 Alice 的 `7ddcec5` 仍在（日志 03、04、05、06） | 遵守 |
| 2. 绝不覆盖或回退他人已推送的提交 | 冲突解决采用双方意图并集：Alice 的标题行与 Bob 的剔除条数同时保留，测试与 README 同步取并集；最终合并提交同时以 `7ddcec5` 和 `f8ac95a` 为父提交（日志 04、05、06） | 遵守 |
| 3. 绝不推送未验证或带冲突标记的代码 | 冲突状态下 `git status` 为三个 `UU`、`grep` 检出冲突标记；解决后 `grep` 零匹配（退出码 1）、`git diff --name-only --diff-filter=U` 为空、10/10 测试通过，之后才 `commit` 与 `push`（日志 04、05） | 遵守 |

## 八、结论

1. **推送是远程一致性检查，不是本地提交的简单上传**：Alice 先推送成功后，Bob 基于旧基线的本地提交在本地 9/9 通过，但直接 `git push` 仍被拒绝。未 `fetch` 时提示 `(fetch first)`；`fetch` 后再次推送明确提示 `! [rejected] main -> main (non-fast-forward)`，并指出本地分支落后于远程对应分支。
2. **不兼容修改必然表现为分叉与冲突**：同一函数、同一测试文件末尾、同一 README 输出行被两人分别修改，`git merge origin/main` 在 `README.md`、`src/report.js`、`tests/report.test.js` 同时报 `CONFLICT (content)`，三个文件出现真实冲突标记。
3. **冲突不是故障而是需要人工决策的协作节点**：Alice 要标题行、Bob 要剔除条数，两者并不互斥；人工合并取并集后功能更完整，10/10 测试通过，命令行同时输出标题行与「剔除 2 条」。
4. **三不原则给出了被拒后的正确动作边界**：不强制推送（保留远程历史）、不覆盖对方提交（保留 `7ddcec5` 并以合并提交整合）、不推送带冲突标记的未验证代码（标记清零 + 测试全绿后才提交推送）。最终三方 HEAD 一致为 `635cf0f8f88cd96b81784b0eb3382b760252706c`。
5. **合并提交完整记录协作过程**：最终历史图同时包含 Alice 的 `7ddcec5`、Bob 的 `f8ac95a`、合并提交 `635cf0f` 与公共基线 `e59f67e`，可审计、可回退，没有人被「强推抹掉」。

## 九、反思

- **为什么不能一被拒就 `--force`**：强制推送会把远程 `main` 从 `7ddcec5` 改写成 Bob 的 `f8ac95a`，Alice 已推送的提交将从分支历史中消失，其他协作者拉取时还会出现历史分叉与重复提交。本次实验里，Bob 的本地改动本身也完全合理，真正的问题是「基于旧基线的并行修改」；强推只会把冲突成本转嫁给对方。
- **fetch first 与 non-fast-forward 的区别**：两次拒绝其实是同一件事在不同本地认知状态下的提示——本地还没拿到远程新对象时，Git 只能提示先 `fetch`/`pull`；`fetch` 后本地已知远程更新，提示词变为更准确的 `non-fast-forward`，并说明当前分支落后于远程对应分支。看到两种提示都不要慌，更不要强推。
- **合并冲突需要读双方意图**：`HEAD` 一侧（Bob）与 `origin/main` 一侧（Alice）的改动都在表达真实需求。如果简单选「以我的版本为准」，会丢掉 Alice 的标题行；正确做法是读懂两侧代码、测试与文档，合成同时满足双方需求的实现，再让测试作为验收闸门。
- **推送前检查应成为肌肉记忆**：`git status --short` 看是否有 `UU`；`grep` 查 `<<<<<<<` / `=======` / `>>>>>>>`；`git diff --name-only --diff-filter=U` 确认未合并路径为空；`node --test` 全部通过；最后才 `git push`。本次三处冲突文件全部走完这套检查。
- **「三不原则」的价值在于事前声明**：把「绝不做什么」写进根 README 与演示仓库 README，等于在碰撞发生前就约定了处理冲突的边界，避免慌乱中把本地版本强推到共享分支；后续第 8 周的范围锁定还会继续复用这种「先声明不做的事」的方法。
- **局限**：两人由本地两个克隆与两套 Git 身份模拟，没有真实同伴；远程是本地裸仓库而非 GitHub；仅在 Windows 11 + Git 2.55.0 + Node 22.23.4 下实测；由于演示仓库由脚本每次重建，重跑脚本后 commit 哈希会变化（本记录引用 2026-12-22 20:59 那次运行）。
