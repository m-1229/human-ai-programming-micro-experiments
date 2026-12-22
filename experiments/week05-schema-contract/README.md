# 第 5 周：字段命名与时间戳静默不一致 · JSON Schema 契约

- **课程**：《人机协同编程与工作流基础》· U2/U3 第 5 周微实验
- **实验记录**：[`REPORT.md`](REPORT.md)
- **一键复现**：`bash run_experiment.sh`（Git Bash / Linux / macOS，Node ≥ 20，需能 `npm install` 两个已锁定版本的包）

## 目录

```text
week05-schema-contract/
├── REPORT.md                 # 中文实验记录（目的、步骤、真实证据、结论、反思）
├── README.md
├── run_experiment.sh         # 在 work/demo-repo 重建演练仓库并生成 evidence/*.log
├── templates/
│   ├── baseline/             # 两个独立 AI 模块（字段/时间戳静默不一致）+ 各自单元测试
│   ├── contract/             # 严格 JSON Schema、校验器、契约测试、反例探针、依赖声明
│   └── fixed/                # 按契约修正后的采集端、统计端、测试与 README
├── evidence/                 # 本机真实执行落盘的终端日志
└── work/                     # 运行时生成（课程仓库已忽略）
```

## 一句话结论

两个各自单元测试全绿的 AI 模块（`userId` + 带 `+08:00` 偏移的 ISO 8601 vs `user_id` + Unix 秒）首次联调即抛 `TypeError: Cannot read properties of undefined (reading 'trim')`；先提交严格的 JSON Schema（draft 2020-12，`additionalProperties: false`，时间戳统一 UTC `Z` 秒精度）与契约测试形成红基线，再让两端按契约修正并在边界校验，最终 19/19 测试通过，5 类旧结构全部被字段级错误明确拒绝。
