# 第 6 周：多 AI 并发污染 · 单工作区串行审查与范围锁定

- **课程**：《人机协同编程与工作流基础》· 第 6 周微实验
- **实验记录**：[`REPORT.md`](REPORT.md)
- **项目规范**：[`docs/serial-review-and-scope-lock.md`](../../docs/serial-review-and-scope-lock.md)（与 `templates/discipline/docs/collaboration/serial-review-and-scope-lock.md` 一致）
- **一键复现**：`bash run_experiment.sh`（Git Bash / Linux / macOS，Node ≥ 20，零第三方依赖）

## 目录

```text
week06-ai-concurrent-pollution/
├── REPORT.md                 # 中文实验记录（目的、步骤、真实证据、结论、反思）
├── README.md
├── run_experiment.sh         # 重建演练仓库、复现并发污染并串行重放，生成 evidence/*.log
├── templates/
│   ├── baseline/             # focus-log-calc 基线（8 条既有测试）
│   ├── session-a/            # 会话 A：新增 longestMinutes（仅有效记录）
│   ├── session-b/            # 会话 B：新增 maxMinutes（全部原始记录）+ 改名 skippedSessions
│   ├── session-c/            # 会话 C：totalMinutes → total（旧基线版本）
│   ├── session-c-rebased/    # 会话 C：在当前 main 上重做，保留 longestMinutes
│   └── discipline/           # 串行审查与范围锁定规范、三份范围清单、check-scope.js
├── evidence/                 # 真实终端日志 + 审查记录快照
└── work/                     # 运行时生成（课程仓库已忽略）
```

## 一句话结论

三个独立 AI 提案各自在隔离分支上测试全绿（A 9/9、B 9/9、C 8/8），但同一工作区并发写入后落盘成混合状态（`src/stats.js` 与 `tests/stats.test.js` 来自 B、`src/report.js` 来自 A、`tests/report.test.js` 来自 C），报告静默输出「最长一次 undefined 分钟」、测试 `8/9` 失败（`undefined !== 265`），A 与 B 合并还在 4 个文件上真实 `CONFLICT (content)`。按新规范 `git restore --worktree` 恢复后串行重放：A 通过全部五道门合入；B 与 C 的旧基线补丁因删除已合入功能、命名/口径冲突被审查门拒绝（B 归档、C 按当前 `main` 重做后合入），最终 `main` 9/9 通过。
