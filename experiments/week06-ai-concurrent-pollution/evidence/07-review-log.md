# 第 6 周串行审查记录

- 规范：`docs/collaboration/serial-review-and-scope-lock.md`
- 审查门：G1 范围核对（check-scope.js）/ G2 差异审阅 / G3 全量测试 / G4 静默输出核对 / G5 原子提交与交接。
- 事故事实：三个会话并发写入同一工作区后，盘面形成来自不同会话的混合版本（见课程仓库 evidence/03 的逐字节归属核对），报告输出「最长一次 undefined 分钟」，测试失败；已用 `git restore --worktree` 恢复到基线提交，各会话原提案保留在 `ai/session-*` 分支。

## 审查记录

### 会话 A — 通过并合入（78ca012）
- G1 范围核对：变更仅限 session-a.md 白名单（src/stats.js、src/report.js、tests/stats.test.js、tests/report.test.js），check-scope 退出码 0。
- G2 差异审阅：新增 longestMinutes（仅在有效记录中取最大值，无有效记录为 0），报告追加「最长一次 X 分钟」；既有字段名与口径未变。
- G3 全量测试：npm test 全部通过。
- G4 静默输出：node src/report.js 输出「最长一次 60 分钟。」，无 undefined/NaN。
- G5 原子提交：78ca012 feat(stats): add longestMinutes and show it in report。

### 会话 B — 拒绝合入（提案保留在 ai/session-b，标签 archive/session-b-rejected）
- G1 范围核对：变更路径在 session-b.md 白名单内，check-scope 退出码 0（但范围合法不等于可以合入）。
- G3 全量测试：B 自带的测试覆盖了 A 的测试，npm test 假绿；这正是不能只看测试结果的原因。
- G2 差异审阅：发现删除已合入的 longestMinutes 字段、报告「最长一次」文案及对应测试；新增 maxMinutes 对全部原始记录取最大值（与 longestMinutes 仅有效记录口径矛盾），并把 excludedSessions 改名为 skippedSessions（违反 R4 不得顺手改名）。
- G4 静默输出：node src/report.js 输出中「最长一次」消失，已合入功能回退。
- 结论：拒绝。已 git restore --worktree 恢复到 main 最新提交；提案与标签保留以便追溯。

### 会话 C（旧基线原补丁）— 拒绝，要求按 R5 重做
- G1 范围核对：路径在 session-c.md 白名单内，check-scope 退出码 0。
- G3 全量测试：C 自带测试覆盖了 A 的测试，npm test 假绿。
- G2 差异审阅：相对当前 HEAD 删除了已合入的 longestMinutes 字段、报告「最长一次」文案与对应测试——属于过期补丁整文件覆盖导致的静默回退（R5）。
- G4 静默输出：node src/report.js 输出缺少「最长一次」。
- 结论：拒绝原补丁；按当前 main 重新生成后再走五道门。

### 会话 C（在当前 main 上重做）— 通过并合入（62d31ea）
- G1 范围核对：4 个白名单文件，check-scope 退出码 0。
- G2 差异审阅：totalMinutes→total 在 stats/report/tests 内同步完成，已合入的 longestMinutes 与「最长一次」输出完整保留，无其他字段或口径变化。
- G3 全量测试：npm test 全部通过。
- G4 静默输出：node src/report.js 输出「总计 265 分钟……最长一次 60 分钟。」，无 undefined/NaN。
- G5 原子提交：62d31ea refactor(stats): rename totalMinutes to total (rebased on main)。

