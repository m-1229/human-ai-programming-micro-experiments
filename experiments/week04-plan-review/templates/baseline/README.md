# focus-log-calc

第 4 周微实验「双分支方案评审与合并取舍」使用的演示仓库：一个零第三方依赖的专注日志统计小工具。本轮需求是在现有统计功能上新增标签排行 Top-K 接口 `topTags(entries, limit)`。

## 协作三不原则（本项目绝不做的三件事）

1. **绝不强制推送共享分支**：不对 `main` 使用 `git push --force` / `--force-with-lease`，不使用 `rebase` / `reset` 改写已推送历史。
2. **绝不覆盖或回退他人已推送的提交**：遇到推送被拒时不以「我的版本为准」整体覆盖远程，必须保留双方提交并逐处合并审阅。
3. **绝不推送未验证或带冲突标记的代码**：推送前确认工作区没有冲突标记（`<<<<<<<` / `=======` / `>>>>>>>`），且全部测试通过。

## 新需求与评审文档

- 需求与接口契约：[`docs/requirements/top-tags.md`](docs/requirements/top-tags.md)
- 预注册评审标准（先写标准、再建分支、最后测量）：[`docs/reviews/plan-review-criteria.md`](docs/reviews/plan-review-criteria.md)

候选方案分支：`feature/plan-a`（清晰优先）与 `feature/plan-b`（性能优先）。`tests/rank.contract.test.js` 是两条分支共用的验收契约，在基线提交中先为失败状态（红），实现后应转绿。

## 环境

- Node.js 22+（本次实测 v22.23.4），零第三方依赖。

## 运行与检查

```bash
node src/report.js                                      # 现有汇总功能
node --test --test-reporter=spec                       # 全部测试
node scripts/clarity-metrics.js src/rank.js            # 清晰度指标（需要实现文件存在）
node scripts/bench-rank.js --profile stress --label plan-a
node scripts/review-score.js --help                    # 评审计分脚本
```

现有功能预期终端输出：

```text
有效记录 8 条，总计 265 分钟，平均 33.1 分钟/条。
已写入 out/summary.json
```
