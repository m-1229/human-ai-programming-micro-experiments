# 第 3 周微实验：双克隆推送冲突与三不原则

本目录记录课程 U1 第 3 周微实验：模拟两人（Alice / Bob）各自克隆同一个共享仓库，同时向 `main` 推送互不兼容的修改，触发真实的 `[rejected] ... (non-fast-forward)` 报错；随后遵循本项目「协作三不原则」，通过普通合并、人工解决冲突、测试验证与普通推送完成协作，而不是强制推送或覆盖对方提交。

- 完整实验记录（目的、三不原则声明、步骤、真实证据、结论、反思）：[`REPORT.md`](REPORT.md)
- 真实终端输出日志：[`evidence/`](evidence/)
- 一键复现脚本：[`run_experiment.sh`](run_experiment.sh)
- 脚本使用的文件模板：[`templates/`](templates/)

## 目录结构

```text
week03-push-conflict/
├── run_experiment.sh          # 一键重建共享裸仓库、两个克隆并生成全部真实日志
├── templates/
│   ├── seed/                  # 演示项目基线（README 内含协作三不原则）
│   ├── alice/                 # Alice 的修改：终端汇总增加标题行
│   ├── bob/                   # Bob 的不兼容修改：汇总行显示剔除条数
│   └── resolved/              # Bob 手工合并后的最终版本（标题行 + 剔除条数）
├── evidence/                  # 6 份真实终端日志
├── work/                      # 脚本生成（已被课程仓库 .gitignore 忽略）
│   ├── shared.git/            # 本地裸仓库，充当共享远程
│   ├── seed/                  # 种子维护者工作区（推送基线）
│   ├── alice/                 # 独立克隆 1（Alice <alice@example.local>）
│   └── bob/                   # 独立克隆 2（Bob <bob@example.local>）
├── REPORT.md                  # 实验记录
└── README.md                  # 本文件
```

> 远程采用本地裸仓库 `work/shared.git`（课程规则允许本地裸仓库或 GitHub 仓库），避免在课程仓库或真实 GitHub 分支上制造冲突历史。演示仓库哈希由每次运行的时间戳决定，`REPORT.md` 引用 2026-12-22 20:59 那次运行的结果。

## 环境要求

- Git 2.55+（本次实测 `git version 2.55.0.windows.3`）
- Node.js 22+（本次实测 `v22.23.4`，内置 `node:test`，零第三方依赖）
- Bash（Git Bash / Linux / macOS）

## 一键复现

在本目录（`experiments/week03-push-conflict/`）下执行：

```bash
bash run_experiment.sh
```

脚本会清空并重建 `work/` 与 `evidence/` 下的日志，依次完成：

1. **准备**：`work/seed` 建立基线并推送到裸仓库 `work/shared.git`；克隆出 `work/alice` 与 `work/bob`，分别配置 Alice / Bob 身份。日志：`evidence/01-setup-shared-remote.log`。
2. **Alice 先推送**：修改 `src/report.js` 增加标题行并同步测试与 README，测试 9/9 通过后提交并推送成功（基线 `e59f67e` → Alice `7ddcec5`）。日志：`evidence/02-alice-push.log`。
3. **Bob 推送被拒**：在 `src/report.js` 同一行改成「显示剔除条数」，测试 9/9 通过后提交（`f8ac95a`）。直接推送先触发 `[rejected] main -> main (fetch first)`；`git fetch origin` 后再推触发 `[rejected] main -> main (non-fast-forward)`。日志：`evidence/03-bob-push-rejected.log`。
4. **真实冲突**：Bob 执行普通 `git merge origin/main`，`README.md`、`src/report.js`、`tests/report.test.js` 三个文件同时冲突，冲突标记真实写入工作区。日志：`evidence/04-bob-merge-conflict.log`。
5. **合并解决与普通推送**：手工合并双方意图（保留标题行 + 保留剔除条数），清除冲突标记，测试 10/10 通过，`git commit --no-edit` 生成合并提交 `635cf0f`，普通 `git push origin main` 成功。日志：`evidence/05-bob-resolve-and-push.log`。
6. **Alice 同步与最终核验**：Alice `git pull --ff-only origin main` 快进到 `635cf0f`，复跑测试 10/10 通过；Alice、Bob 与远程 `main` 的 HEAD 完全一致，历史中同时保留双方提交。日志：`evidence/06-alice-sync-final.log`。

## 协作三不原则（本项目绝不做的三件事）

1. **绝不强制推送共享分支**：不对 `main` 使用 `git push --force` / `--force-with-lease`，不使用 `rebase` / `reset` 改写已推送历史。
2. **绝不覆盖或回退他人已推送的提交**：不以「我的版本为准」整体覆盖远程，必须保留双方提交并逐处合并审阅。
3. **绝不推送未验证或带冲突标记的代码**：推送前确认没有 `<<<<<<<` / `=======` / `>>>>>>>` 冲突标记，且全部测试通过。
