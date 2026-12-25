# 自选作品立项报告 —— 数据清洗工具（Data Scrubber）

## 一、目的

课程「自选作品立项」环节：从四类脚手架中选定「**零第三方依赖 · Node 内置模块 · node:test 全量可测**」这一路，落地一个真正能用的作品——数据清洗工具。产出立项文档（PRD）、最小端到端闭环、≥5 个测试用例、README 快速开始，并在 AGENTS.md 与根 README 中登记。

## 二、做了什么

1. **立项 PRD**（`project/PRD.md`）：含三不原则声明（产品语境投射）、MVP 功能清单（F1–F8，明确排除/拒绝流式处理、云端同步等重量级需求）、可验证验收契约（输入/清洗规则/输出/不变量）。
2. **实现最小端到端闭环**（`project/src/`）：
   - `clean.js`：剔空 → 去重 → 类型规范化 → 字段修剪；
   - `contract.js`：输出前契约校验（计数守恒断言），未验证不落盘；
   - `report.js`：CSV/JSON 解析（兼容 UTF-8 BOM、`\r\n`、引号内逗号）+ 序列化 + CLI 入口。
3. **9 个测试用例**（`project/tests/clean.test.js`），覆盖空值判定、剔空、去重、数字规范化、空输入兜底、契约校验、CSV BOM/引号/CRLF、CSV 往返、端到端。
4. **真实脏数据样例**（`project/data/raw-sample.csv`），跑通输入 → 处理 → 输出。

## 三、真实证据

### 3.1 测试全绿（`npm test`）

```
ℹ tests 9
ℹ pass 9
ℹ fail 0
```

### 3.2 端到端闭环（CSV）

```
$ node src/report.js data/raw-sample.csv
输入 7 行，剔除空行 1，去重 1，规范化 1 个字段，输出 5 行
已写入 out\raw-sample.clean.csv
```

输入 7 行脏数据（含 `"  Alice  "` 首尾空格、`Alice` 重复行、`"  "` 全空行、`"Dave",0,` 空 tag），清洗后输出 5 行干净数据：

| name | minutes | tag |
| --- | --- | --- |
| Alice | 40 | focus |
| Bob | 25 | focus |
| Carol | 5 | reading |
| Dave | 0 | |
| Eve | 90 | |

（`"  Alice  "` 被修剪为 `Alice` 后与第三行 `Alice` 去重，故去重 1；`"  "` 全空行被剔除。）

### 3.3 JSON 输入路径

```
$ node src/report.js /tmp/raw-sample.json
输入 4 行，剔除空行 1，去重 1，规范化 0 个字段，输出 2 行
```

完整证据见 `project/docs/evidence/01-test-green.log`。

## 四、结论

最小端到端闭环成立：真实脏数据 → 解析 → 清洗（剔空/去重/规范化/修剪）→ 契约校验 → 输出干净文件，全程零第三方依赖、全量可测。三不原则在产品层落地为「不覆盖源文件、不吞静默错误、不擅自改口径」。

## 五、反思

- **计数口径要精确**：`report.normalized` 同时计了 `trim` 和类型转换，PRD 已写明「成功规范化字段数」以涵盖两者，避免歧义。
- **数字规范化默认不启**：CLI 默认 `numericFields=[]`，只有显式传入才做类型转换，避免「顺手改口径」——这是三不原则的体现，但也意味着 CLI 单命令体验略弱，后续可在 `run()` 增加按字段名启发式识别（已列入非 MVP 待办，未越界）。
- **契约先于实现**：先写 PRD 验收契约再写代码，测试即契约的可执行化，这是前 12 周「Schema 契约」「回归测试」经验的复用。
