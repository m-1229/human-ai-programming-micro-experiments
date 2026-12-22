# 第 5 周微实验记录：AI 模块字段命名与时间戳静默不一致 · JSON Schema 契约

- **课程**：《人机协同编程与工作流基础》· 第 5 周微实验
- **主题**：两个独立由 AI 生成的模块在数据字段命名（`userId` vs `user_id`）与时间戳格式（带 `+08:00` 偏移的 ISO 8601 字符串 vs Unix 秒）上出现静默不一致，联调抛出 `TypeError` 崩溃；通过定义严格的 JSON Schema 契约排除故障
- **实验日期**：2026-12-22
- **目录**：`experiments/week05-schema-contract/`

## 一、实验目的

1. 真实复现「模块各自单元测试全绿、一联调就崩溃」的静默不一致：模块 A（采集端）由 AI 独立生成，自行选用 camelCase 字段 `userId`、`occurredAt` 与带 `+08:00` 偏移的时间戳；模块 B（统计端）由 AI 独立生成，自行假设输入为 snake_case `user_id`、`occurred_at` 且时间戳是 Unix 秒数字。
2. 记录首次联调的真实崩溃证据（完整 `TypeError` 堆栈与出错位置），而不是只描述现象。
3. **先定义严格的 JSON Schema 契约再修代码**：用 JSON Schema draft 2020-12 明确规定唯一合法的数据结构（字段名、类型、取值范围、时间戳格式，`additionalProperties: false`），并先写契约测试，确认旧实现在契约下真实失败（红基线）。
4. 让两个模块按同一契约修正，并在两端边界调用同一校验器：不符合契约时抛出字段级的 `ContractViolationError`，而不是把错误结构传到下游再炸出 `TypeError`；最后验证 5 类旧结构/非法结构全部被拒绝，测试全绿、联调跑通。
5. 演示仓库以 3 个有目的的原子提交记录「基线（故障）→ 先写契约（红）→ 修复（绿）」。

## 二、场景设定与诚实说明

- **演示项目**：`focus-log-calc` 新增活动事件采集与统计功能。`data/pings.json` 有 6 条本地时间（`+08:00`）的原始打卡记录：
  - 模块 A `src/ingest/collector.js`：把 ping 转成事件，输出 `{ userId, occurredAt, action, minutes }`，其中 `occurredAt` 直接沿用原始记录的 `2026-12-20T09:15:00+08:00`。
  - 模块 B `src/analytics/aggregator.js`：按用户与 UTC 日期汇总，入口假设 `event.user_id.trim()` 与 `event.occurred_at * 1000`（Unix 秒）。
  - 两者各自带有与自身假设一致的单元测试夹具，因此各自跑 `npm test` 都是 8/8 通过；但仓库里没有共享契约、没有联调测试，也从未在同一份数据上跑过。
- **契约的选择**：契约目标由本实验确定并写入 `docs/contracts/activity-event.schema.json`——字段统一 snake_case，`occurred_at` 统一为 UTC 秒精度 `YYYY-MM-DDTHH:mm:ssZ`，`action` 限定枚举，`minutes` 为 1–720 整数，`additionalProperties: false`。按天汇总统一按 UTC 日切分（样例中本地 `12-21 00:30+08:00` 归入 UTC `12-20`）。
- **依赖**：契约校验使用 `ajv@8.20.0`（draft 2020-12 严格模式）与 `ajv-formats@3.0.1`，版本在 `package.json` 中精确锁定并提交 `package-lock.json`；`npm install` 需要网络，本次真实安装输出为 `added 6 packages in 2s`。
- **远程与同伴**：本实验不涉及推送碰撞或同伴评审，不需要同伴交叉验证；演示仓库为本地独立仓库（位于 `work/demo-repo`，被课程仓库 `.gitignore` 忽略），未推送任何专属远程。
- **诚实说明**：两个模块与场景由复现脚本构造，用来模拟「分别由 AI 独立生成、作者只提需求未定接口」的情形，并非真实第三方 AI 的原始产物；所有 `git`、`node`、`npm` 输出均由 [`run_experiment.sh`](run_experiment.sh) 在本机真实执行后落盘到 `evidence/`，未手工改写。演示仓库提交哈希随重跑变化，本记录引用 2026-12-22 21:16 那次运行（基线 `9b65ea3`、契约 `317cc87`、修复 `cbf5c49`）。

## 三、契约定义（修复前先冻结）

完整 schema 见模板 [`templates/contract/docs/contracts/activity-event.schema.json`](templates/contract/docs/contracts/activity-event.schema.json)，说明见 [`templates/contract/docs/contracts/README.md`](templates/contract/docs/contracts/README.md)。要点：

| 约束 | 规则 |
| --- | --- |
| Schema 版本 | JSON Schema draft 2020-12，Ajv `strict: true` + `ajv-formats` |
| 对象封闭 | `additionalProperties: false`，只允许 `user_id`、`occurred_at`、`action`、`minutes` 四个键 |
| 必填 | 四个字段全部必填 |
| `user_id` | `string`，`^u_[0-9]{4}$` |
| `occurred_at` | `string`，`format: date-time` 且 `pattern: ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$`（UTC、秒精度、固定 `Z` 结尾） |
| `action` | `enum: ["focus", "break", "review"]` |
| `minutes` | `integer`，`minimum: 1`，`maximum: 720` |
| 两端校验 | 采集端产出每条事件时、统计端接收每条事件时都调用 `assertActivityEvent(record, source)`；失败抛 `ContractViolationError`（含字段路径与原因） |
| 变更纪律 | 改字段或格式必须同时改 schema、校验器、契约测试与两个模块，同一原子提交完成；不允许某个模块「临时兼容」两种命名 |

## 四、实验环境（真实记录）

| 项目 | 值 |
| --- | --- |
| 操作系统 | Windows 11（`MINGW64_NT-10.0-26200 3.6.9-b4195d69.x86_64`） |
| 终端 | Git Bash（`bash run_experiment.sh`） |
| Git | `git version 2.55.0.windows.3` |
| Node.js / npm | `v22.23.4` / `10.9.9` |
| 契约校验依赖 | `ajv@8.20.0`、`ajv-formats@3.0.1`（`package-lock.json` 一并提交） |

## 五、操作步骤

1. **基线：两个独立 AI 模块入库，各自自测全绿**（`evidence/01-silent-inconsistency-crash.log`）
   - 把基线模板复制到 `work/demo-repo`，初始化仓库并配置 `core.quotepath=false`、`core.autocrlf=false`。
   - 以原子提交 `9b65ea3` 提交 9 个文件（`README.md`、`package.json`、`data/pings.json`、两个模块、联调入口、两个单元测试、`.gitignore`）。
   - 运行 `npm test`：8/8 通过（模块 A 4 条 + 模块 B 4 条）。
   - 打印模块 A 第一条实际产出与模块 B 的源码假设，确认字段命名与时间戳格式不一致。
   - 运行 `node src/integrate.js`：真实崩溃，`TypeError: Cannot read properties of undefined (reading 'trim')`，退出码 1。
2. **先写契约：严格 JSON Schema + 校验器 + 契约测试，模块未改，红基线成立**（`evidence/02-schema-contract-first-red.log`）
   - 新增 `docs/contracts/activity-event.schema.json` 与 `docs/contracts/README.md`、`src/contracts/activity-event.js`、`tests/contract.test.js`、`tests/integration.test.js`、`scripts/check-legacy-payloads.js`，更新 `package.json` 并 `npm install` 生成 `package-lock.json`。
   - 打印 schema 关键片段，确认字段命名、时间戳格式与封闭对象约束已冻结。
   - 运行 `npm test`：18 条中 14 通过、4 失败（2 条契约测试 + 2 条联调测试），失败原因正是采集端输出不符合契约、统计端对旧结构仍抛 `TypeError`。
   - 以原子提交 `317cc87` 提交契约与测试（8 files changed, 413 insertions(+), 1 deletion(-)）。
3. **按契约修正两个模块：测试全绿、联调跑通**（`evidence/03-conform-modules-green.log`）
   - 采集端 `toActivityEvent` 改为输出 `user_id` / `occurred_at`（`toUtcIso` 把 `+08:00` 折算为 UTC `Z`，`toUtcIso('2026-12-21T00:30:00+08:00') === '2026-12-20T16:30:00Z'`），产出前调用 `assertActivityEvent(event, 'collector')`。
   - 统计端 `aggregate` 先对每条输入调用 `assertActivityEvent(input, 'aggregator')`，再按 `occurred_at.slice(0, 10)` 取 UTC 日期汇总；`userKeyOf` 直接对契约保证存在的 `user_id` 做 `slice(2)`。
   - 同步更新两个模块的单元测试夹具与 README；运行 `npm test`：19/19 通过（采集端 5 + 统计端 4 + 契约 8 + 联调 2）。
   - 运行 `node src/integrate.js`：正常输出三行汇总并写出 `out/activity-summary.json`。
   - 以原子提交 `cbf5c49` 提交修复（5 files changed, 67 insertions(+), 46 deletions(-)）。
4. **反向验证与历史复核**（`evidence/04-negative-guard-and-history.log`）
   - 运行 `npm run contract:probe`：5 类旧结构/非法结构全部被拒绝，并打印字段级错误；直接调用 `assertActivityEvent` 时抛 `ContractViolationError` 而非 `TypeError`。
   - 再次 `npm test`：19/19 通过；`git log --oneline --decorate` 显示 3 个原子提交，`git status` 干净。

## 六、真实终端证据

所有原始日志位于 `evidence/`，以下为直接摘录（部分超长单行或重复输出用 `...` 省略）。

### 6.1 模块各自自测全绿，首次联调真实抛出 TypeError

`evidence/01-silent-inconsistency-crash.log`（节选）：

```text
$ git commit -m "chore: add independently AI-generated collector and aggregator modules"
[main (root-commit) 9b65ea3] chore: add independently AI-generated collector and aggregator modules
 9 files changed, 230 insertions(+)

$ npm test
...
✔ aggregator：userKeyOf 去掉 u_ 前缀
✔ aggregator：dayOf 把 Unix 秒换算为 UTC 日期
✔ aggregator：同一用户同一天合并为一个桶
✔ aggregator：结果按 user_id、day_utc 升序
✔ collector：单条 ping 转为事件（userId / occurredAt）
✔ collector：uid 统一转为字符串
✔ collector：批量收集保持顺序
✔ collector：未知活动类型抛出 RangeError
ℹ tests 8
ℹ pass 8
ℹ fail 0
[exit code: 0]

$ node -e "const { collect } = require('./src/ingest/collector'); console.log(JSON.stringify(collect(require('./data/pings.json'))[0], null, 2))"
{
  "userId": "u_1042",
  "occurredAt": "2026-12-20T09:15:00+08:00",
  "action": "focus",
  "minutes": 25
}
[exit code: 0]

$ sed -n '1,28p' src/analytics/aggregator.js
...
function userKeyOf(event) {
  const rawId = event.user_id.trim();
  return rawId.slice(2);
}
function dayOf(event) {
  return new Date(event.occurred_at * 1000).toISOString().slice(0, 10);
}
...

$ node src/integrate.js
D:\human-ai-programming-micro-experiments\experiments\week05-schema-contract\work\demo-repo\src\analytics\aggregator.js:12
  const rawId = event.user_id.trim();
                              ^

TypeError: Cannot read properties of undefined (reading 'trim')
    at userKeyOf (...\work\demo-repo\src\analytics\aggregator.js:12:31)
    at aggregate (...\work\demo-repo\src\analytics\aggregator.js:31:20)
    at Object.<anonymous> (...\work\demo-repo\src\integrate.js:15:17)
...
Node.js v22.23.4
[exit code: 1]
```

崩溃点非常明确：模块 B 读取 `event.user_id` 得到 `undefined`，调用 `.trim()` 抛 `TypeError`；根因是模块 A 输出的是 `userId`（且 `occurredAt` 的格式也与模块 B 假设的 Unix 秒不同）。

### 6.2 契约与契约测试先提交（模块未改），红基线真实失败

`evidence/02-schema-contract-first-red.log`（节选）：

```text
$ sed -n '1,28p' docs/contracts/activity-event.schema.json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "title": "ActivityEvent",
  ...
  "type": "object",
  "additionalProperties": false,
  "required": ["user_id", "occurred_at", "action", "minutes"],
  "properties": {
    "user_id": { "type": "string", "pattern": "^u_[0-9]{4}$" },
    "occurred_at": {
      "type": "string",
      "pattern": "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$",
      "format": "date-time"
    },
    "action": { "type": "string", "enum": ["focus", "break", "review"] },
    "minutes": { "type": "integer", "minimum": 1, "maximum": 720 }
  }
}
[exit code: 0]

$ npm install --no-audit --no-fund
added 6 packages in 2s
[exit code: 0]

$ node -e "console.log('ajv=' + require('ajv/package.json').version + ' ajv-formats=' + require('ajv-formats/package.json').version)"
ajv=8.20.0 ajv-formats=3.0.1
[exit code: 0]

$ npm test
...
✖ 契约：采集端对样例数据的全部输出都通过 schema 校验
✖ 契约：统计端收到旧结构时抛 ContractViolationError，而不是 TypeError
✖ 联调：采集端输出直接交给统计端，完整跑通并得到预期汇总
✖ 联调：按 UTC 日切分——本地 12-21 00:30+08:00 归入 UTC 12-20
ℹ tests 18
ℹ pass 14
ℹ fail 4
...
AssertionError [ERR_ASSERTION]: 第 1 条事件不符合契约: [
  {"keyword":"required","params":{"missingProperty":"user_id"},"message":"must have required property 'user_id'"},
  {"keyword":"required","params":{"missingProperty":"occurred_at"},"message":"must have required property 'occurred_at'"},
  {"keyword":"additionalProperties","params":{"additionalProperty":"userId"},"message":"must NOT have additional properties"},
  {"keyword":"additionalProperties","params":{"additionalProperty":"occurredAt"},"message":"must NOT have additional properties"}
]
AssertionError [ERR_ASSERTION]: 期望 ContractViolationError，实际为 TypeError: Cannot read properties of undefined (reading 'trim')
...
[exit code: 1]

$ git commit -m "feat(contract): define strict ActivityEvent JSON Schema and validator"
[main 317cc87] feat(contract): define strict ActivityEvent JSON Schema and validator
 8 files changed, 413 insertions(+), 1 deletion(-)
```

契约测试在模块还是旧实现时先真实失败，证明契约先于修复存在；错误信息已精确到缺失字段与多余字段。

### 6.3 按契约修正两个模块，测试全绿、联调成功

`evidence/03-conform-modules-green.log`（节选）：

```text
$ npm test
...
✔ aggregator：同一用户同一天合并为一个桶
✔ collector：单条 ping 转为契约事件（user_id / occurred_at）
✔ collector：本地时间带 +08:00 偏移时折算为 UTC
✔ collector：无法解析的时间戳抛出 RangeError
✔ 契约：采集端对样例数据的全部输出都通过 schema 校验
✔ 契约：统计端收到旧结构时抛 ContractViolationError，而不是 TypeError
✔ 联调：采集端输出直接交给统计端，完整跑通并得到预期汇总
✔ 联调：按 UTC 日切分——本地 12-21 00:30+08:00 归入 UTC 12-20
ℹ tests 19
ℹ pass 19
ℹ fail 0
[exit code: 0]

$ node src/integrate.js
用户 | UTC 日期 | 事件数 | 分钟 | 活动分布
u_1042 | 2026-12-20 | 4 | 70 | break:1,focus:2,review:1
u_2087 | 2026-12-20 | 1 | 45 | focus:1
u_2087 | 2026-12-21 | 1 | 20 | focus:1
[exit code: 0]

$ node -e "const { collect } = require('./src/ingest/collector'); console.log(JSON.stringify(collect(require('./data/pings.json'))[0]))"
{"user_id":"u_1042","occurred_at":"2026-12-20T01:15:00Z","action":"focus","minutes":25}

$ git commit -m "fix(ingest,analytics): conform both modules to ActivityEvent contract"
[main cbf5c49] fix(ingest,analytics): conform both modules to ActivityEvent contract
 5 files changed, 67 insertions(+), 46 deletions(-)
```

### 6.4 旧结构被字段级拒绝，最终 19/19 通过

`evidence/04-negative-guard-and-history.log`（节选）：

```text
$ npm run contract:probe
[用例] 模块 A 旧输出：camelCase + 带 +08:00 偏移的 ISO 8601
  输入: {"userId":"u_1042","occurredAt":"2026-12-20T09:15:00+08:00","action":"focus","minutes":25}
  结果: 已拒绝（4 条错误）
    - / required: must have required property 'user_id'
    - / required: must have required property 'occurred_at'
    - / additionalProperties: must NOT have additional properties -> userId
    - / additionalProperties: must NOT have additional properties -> occurredAt

[用例] 模块 B 旧假设：snake_case + Unix 秒（number）
  结果: 已拒绝（1 条错误）
    - /occurred_at type: must be string

[用例] 字段名正确但时间戳带 +08:00 偏移（未折算为 UTC）
  结果: 已拒绝（1 条错误）
    - /occurred_at pattern: must match pattern "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$"

[用例] 合法事件附带未声明字段
  结果: 已拒绝（1 条错误）
    - / additionalProperties: must NOT have additional properties -> source

[用例] action 不在枚举内 / minutes 越界
  结果: 已拒绝（2 条错误）
    - /action enum: must be equal to one of the allowed values
    - /minutes minimum: must be >= 1

[异常路径] 统计端直接收到模块 A 旧输出时抛出的错误：
  ContractViolationError: [aggregator] ActivityEvent 契约校验失败: / must have required property 'user_id'; / must have required property 'occurred_at'; / must NOT have additional properties (userId); / must NOT have additional properties (occurredAt)

[汇总] 旧结构被接受的数量: 0（期望 0）
[exit code: 0]

$ npm test
ℹ tests 19
ℹ pass 19
ℹ fail 0
[exit code: 0]

$ git log --oneline --decorate
cbf5c49 (HEAD -> main) fix(ingest,analytics): conform both modules to ActivityEvent contract
317cc87 feat(contract): define strict ActivityEvent JSON Schema and validator
9b65ea3 chore: add independently AI-generated collector and aggregator modules

$ git status --short --branch
## main
```

## 七、结论

1. **静默不一致已真实复现**：模块 A 与模块 B 各自 8/8 单元测试全绿，但首次联调在 `src/analytics/aggregator.js:12` 真实抛出 `TypeError: Cannot read properties of undefined (reading 'trim')`（退出码 1）。根因是两处叠加的假设差异——字段命名 `userId`/`occurredAt` vs `user_id`/`occurred_at`，以及时间戳「带 `+08:00` 偏移的 ISO 8601 字符串」vs「Unix 秒数字」。即使只改字段名，`event.occurred_at * 1000` 也会得到 `NaN` 并在 `.toISOString()` 处抛 `RangeError: Invalid time value`，因此契约必须同时约束命名与格式。
2. **契约先于修复，且可执行**：严格 JSON Schema（draft 2020-12、`additionalProperties: false`、四字段必填、`user_id` 模式、`occurred_at` 固定 UTC `Z` 格式、`action` 枚举、`minutes` 1–720 整数）与契约测试先提交（`317cc87`）；在模块未改时 18 条测试中 4 条真实失败，错误信息直接指出缺失 `user_id`/`occurred_at`、多余 `userId`/`occurredAt`，证明测试确实在检查契约而非摆设。
3. **两端边界校验把「下游奇怪的 TypeError」变成「上游清晰的契约错误」**：修复后（`cbf5c49`），采集端出口与统计端入口都调用同一 `assertActivityEvent`；直接喂旧结构时统计端抛 `ContractViolationError: [aggregator] ActivityEvent 契约校验失败: / must have required property 'user_id'; ...`，而不是 `TypeError`。
4. **修复后测试全绿且联调结果符合契约**：19/19 通过（采集端 5 + 统计端 4 + 契约 8 + 联调 2）；`node src/integrate.js` 输出 3 个「用户 × UTC 日期」桶（`u_1042` 在 2026-12-20 共 4 条 70 分钟；`u_2087` 分别 45 与 20 分钟），其中本地 `2026-12-21T00:30:00+08:00` 正确折算为 `2026-12-20T16:30:00Z` 并归入 UTC 12-20。
5. **反向用例覆盖 5 类旧/非法结构**：camelCase 旧输出、Unix 秒数字、带 `+08:00` 偏移的字符串、多余字段、非法枚举与越界分钟数全部被拒绝（被接受数 0）。
6. **提交历史体现原子性**：演示仓库 3 个提交各司其职——`9b65ea3` 基线故障代码与自测、`317cc87` 契约/校验器/契约测试/依赖锁、`cbf5c49` 两模块按契约修正与测试更新；最终工作区干净。

## 八、反思

- **「每个模块都测了」不等于「模块之间对上了」**：两个 AI 模块各自的自测夹具都是按自己的假设写的，测试全绿反而掩盖了接口分歧。真正的缺口是缺少跨模块的共享契约与联调测试；契约测试（校验真实产出/输入而非手写夹具）才让分歧在提交前暴露。
- **契约要同时写清「叫什么」和「长什么样」**：如果只统一字段名，`occurred_at` 仍可能一边是 `+08:00` 字符串、一边是 Unix 秒；如果只约束类型不约束时区，同一条记录在不同时区机器上按天汇总会静默算错一天却不会崩溃。本次把 `format: date-time` 与固定 `Z` 的正则叠加、并在联调测试里专门覆盖跨 UTC 日界样例（本地 `12-21 00:30+08:00` 归入 UTC `12-20`），就是为了把「静默算错」也挡在契约外。
- **`additionalProperties: false` 很关键**：没有它，旧结构里的 `userId` 会被当作「多余字段」静默忽略，导致采集端与统计端各读各的字段还能跑出空结果；封闭对象让拼写或命名风格不一致立刻报错，并给出具体字段名。
- **严格校验有成本，需要取舍**：每批事件都跑一次 Ajv 校验会带来额外开销（本次样例只有 6 条，未测性能）。生产环境可考虑在进程边界/批次边界校验、缓存已编译校验器、或在发布流水线做 schema 兼容性检查（如 `ajv` 的 `validateSchema`/兼容性工具）；另外新增合法字段时必须同步改 schema，否则会被 `additionalProperties: false` 拒绝，这是有意的约束，需在团队约定中写明变更流程。
- **契约的治理比文件本身更重要**：本次把「先改契约再改代码、同一原子提交、禁止单侧兼容」写入 `docs/contracts/README.md`；否则下一次 AI 修改很容易再引入一个「临时兼容 userId」的补丁，让契约形同虚设。
- **局限**：两个模块与场景由脚本构造，用于模拟独立 AI 生成的产物，并非真实 AI 会话原始输出；只演示了单个事件 schema，没有覆盖事件批次/汇总结果的 schema；未做性能测量与多语言（如 Python/Java 客户端）互操作验证；演示仓库为本地独立仓库，重跑后提交哈希会变化。
