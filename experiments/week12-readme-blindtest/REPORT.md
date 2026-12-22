# 第 12 周微实验 / A6 补强：README 无损复现盲测 + 开源许可证排查

## 一、目的

补强课程考核 A6（可验证交付与开源合规），同时作为第 12 周微实验：

1. **加 LICENSE 并排查第三方依赖许可证**：为仓库加上 MIT License；排查全部第三方依赖的许可证，确认与 MIT 主项目兼容，无 copyleft 传染性冲突。
2. **README 无损复现盲测**：把仓库新克隆到干净目录，仅按 `README.md` 操作尝试复现，真实记录卡点，修复文档直到「仅凭 README 即可无损复现」。

## 二、第一部分：LICENSE 与依赖许可证排查

### 2.1 加的 LICENSE

- 根目录新增 [`LICENSE`](../../LICENSE)（MIT 全文，1152 字节），版权行标注本课程微实验仓库。MIT 允许自由使用、复制、修改、合并、发布、再许可，仅要求保留版权与许可声明，与教学记录仓库定位一致。

### 2.2 依赖排查结果

先定位全仓库所有依赖清单文件（真实命令输出见 `evidence/01-license-audit.log`）：

- 有第三方依赖的只有两处：
  1. `experiments/week01-dependency-crash/requirements.txt`（Python，`rich==15.0.0` 及传递依赖）；
  2. `experiments/week05-schema-contract/templates/contract/package.json`（Node，`ajv@8.20.0`、`ajv-formats@3.0.1` 及传递依赖）。
- 其余 `package.json`（week02/03/04/06/10 的演示项目）均为「零第三方依赖」，只用 Node 内置 `node:test`，无需排查。

Node 依赖的 `license` 字段以本机已安装 `node_modules` 实测为准，实测输出如下：

```text
ajv 8.20.0 "MIT"
ajv-formats 3.0.1 "MIT"
fast-deep-equal 3.1.3 "MIT"
fast-uri 3.1.9 "BSD-3-Clause"
json-schema-traverse 1.0.0 "MIT"
require-from-string 2.0.2 "MIT"
```

Python 依赖许可证以 PyPI 官方元数据/项目官方仓库为准：`rich`=MIT、`markdown-it-py`=MIT、`mdurl`=MIT、`Pygments`=BSD-2-Clause。

**结论**：全部 10 个第三方包均为宽松许可证（MIT / BSD-2-Clause / BSD-3-Clause），无 GPL/LGPL/AGPL/SSPL 等 copyleft 许可证，与 MIT 主项目兼容。`Pygments`（BSD-2-Clause）与 `fast-uri`（BSD-3-Clause）要求保留版权与许可证文本，但本仓库只是**声明式锁定引用**、不重新分发其源码/二进制（`node_modules/`、`.venv/` 已被 `.gitignore` 忽略、不入库），故不触发重新分发义务。完整清单见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。

## 三、第二部分：README 无损复现盲测

### 3.1 盲测设计

模拟一个「只有 README.md、没有先验知识」的新用户：

- 把远程仓库 `git clone` 到干净目录 `work/blindtest/`（克隆的是**远程 HEAD**，即修复前未含「快速开始」章节的版本）。
- 规则：**只读 README.md**，不读 `AGENTS.md`、不读任何 `REPORT.md`、不读源码。
- 尝试按 README 复现实验，真实记录卡点。

### 3.2 第 1 轮（修复前）真实卡点

`evidence/02-blindtest-round1.log` 记录了 3 个卡点，全部命中：

| 卡点 | 现象（真实 grep 输出） |
| --- | --- |
| P1 | README 顶层没有「快速开始 / git clone / 如何复现」的最小路径，`grep -nE 'git clone|快速开始|如何复现'` 无匹配 |
| P2 | README 只字未提 `run_experiment.sh`，也没有可复制的复现命令示例，`grep -n 'run_experiment'` 无匹配 |
| P3 | README 未说明运行环境（Node 版本 / bash / Python 仅 week01 需要），`grep -niE 'node|python|bash|环境'` 仅命中「第 1 周 依赖缺失」这一处主题文字 |

**结论（第 1 轮）**：新用户只凭 README **无法复现任何实验**。README 此前把所有「如何运行」的信息都放在 `AGENTS.md` 里，README 本身定位是「总览 + 索引 + 原则」，对从零开始的复现者不友好。

### 3.3 修复文档

在 README 的「协作规范」之后、「实验索引」之前，新增 **「快速开始（如何复现实验）」** 章节（真实 diff 见 `evidence/03-blindtest-round2.log` 开头），包含：

- 环境要求（`git`、`bash`、`node` v20+，第 1 周另需 `python` v3.11+）；
- `git clone` 命令；
- 复现指定某一周实验的 `bash experiments/weekNN-*/run_experiment.sh`；
- 直接跑 demo 项目 `focus-log-calc` 测试的 `node --test --test-reporter=spec`；
- 跑回归套件的 `npm run regression`；
- 指向 `AGENTS.md` 获取更完整指令的提示。

同时在「协作规范」补充 A6 两条（里程碑、盲测与许可证）条目，更新实验索引第 11、12 周为「已完成」。

### 3.4 第 2 轮（修复后）真实复现

`evidence/03-blindtest-round2.log` 记录：用修复版 README 覆盖 clone 内旧 README 后，严格按「快速开始」章节执行，真实跑通：

```text
## 步骤 1：demo 项目测试
ℹ tests 8 / ℹ pass 8 / ℹ fail 0

## 步骤 2：回归套件
ℹ tests 5 / ℹ pass 5 / ℹ fail 0
```

**结论（第 2 轮）**：修复版 README 使新用户可无损复现（demo 8/8 绿、回归 5/5 绿）。

## 四、结论

1. **许可证合规**：仓库采用 MIT，10 个第三方依赖均为宽松许可证（MIT/BSD-2-Clause/BSD-3-Clause），无 copyleft 冲突；仅声明式引用、不分发第三方源码，不触发 BSD 的重新分发义务。
2. **盲测暴露了「文档分层断裂」**：README 定位「总览」、AGENTS.md 定位「接手卡」，导致 README 缺少从零开始的复现入口；新用户（尤其只拿到 README 的人）无法无损复现。这是文档职责划分的一个真实盲区。
3. **修复后无损复现成立**：新增「快速开始」章节后，仅凭 README 即可 clone + 复现 demo 测试与回归套件，卡点 P1–P3 全部消除。

## 五、反思

- 盲测的价值在于**换视角**：写文档的人默认读者「已经知道该看 AGENTS.md」，而盲测强制退回到「只有 README 的陌生人」，立刻暴露了缺少最小复现路径的问题。这也验证了第 7 周 AGENTS.md 交接卡的一个边界——AGENTS.md 对「新会话」足够，但对「外部新用户/只拿到 README」不够。
- 许可证排查的教训：**零第三方依赖**的演示项目是刻意的（Node 内置 `node:test`），这大幅降低了合规成本；唯一引入第三方依赖的是第 1 周（演示依赖崩溃）和第 5 周（演示 Schema 校验），都用了宽松许可证，属可控。
- 局限：盲测由脚本自动执行，模拟的是「机器按文档检索 + 真实跑命令」，不是另开一个真实 AI/人类会话做阅读理解；但卡点（grep 无匹配）与复现（真实测试输出）都是真实命令结果，结论可复现、可审计。
