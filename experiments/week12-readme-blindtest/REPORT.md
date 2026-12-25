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

## 四点五、有效贡献处理记录（A6 补强）

> 本节记录「收到的评审/盲测意见如何被处理」，对应课程考核 A6「有效贡献处理」。分三块：同伴评审（SpecPick）、README 盲测、需求评审（采纳/拒绝），逐条给出「意见 → 处理 → 理由 → 引用」。

### 4.5.1 SpecPick 同伴评审的处理

- **角色说明（诚实）**：本课程为单人完成，本仓库没有「真实同伴向我提交代码并给我评审」；实际发生的是**我作为评审人（Wardell）对同学期末项目 SpecPick 做交叉评审**，对应课程「同伴互换盲测/交叉验证」要求，提前以真实同伴项目完成。
- **我提出的核心意见**（见 `experiments/cross-validation-specpick/REVIEW-CHECKLIST.md` 第 6 项）：
  1. **修复完整度计算**：指标被整体剔除时不应缩小分母，导致缺项候选被算成 100% 并被误推为第一名（第 4 项「会不会被误推为第一」实测 ☑会，属缺陷级）；
  2. **反事实目标值钳制**：极端分差下「易清洗从 3 提到 5.0001」超出 1–5 量表，百分比含义不明确。
- **总体评价**：4 分（第 7 项）。
- **处理状态（如实）**：该意见是我**写给 SpecPick 作者**的，`REVIEW-CHECKLIST.md` 末尾「作者回应（评审后填写）」三栏（采纳建议 / 不采纳及理由 / 已修复提交号）在评审完成时**留空待 SpecPick 作者回填**。本仓库不代填对方回应，亦不声称已收到采纳确认——这是「贡献处理」中「我方已输出意见、等待对方处理」的真实状态，不作编造。

### 4.5.2 README 盲测卡点 → 修复闭环（我方的贡献处理）

盲测（第 3 节）发现的 3 个卡点，全部**采纳并修复**，形成完整闭环：

| 卡点 | 意见实质 | 处理 | 修复后验证 | 引用 |
| --- | --- | --- | --- | --- |
| P1 | README 无「快速开始/git clone/如何复现」最小路径 | 采纳：新增「快速开始（如何复现实验）」章节 | 第 2 轮复现通过 | `910712f`、`evidence/03-blindtest-round2.log` |
| P2 | README 未提 `run_experiment.sh`、无可复制复现命令 | 采纳：补 clone + `run_experiment.sh` + demo 测试命令 | 同上 | 同上 |
| P3 | README 未说明运行环境（Node/bash/Python） | 采纳：补「环境要求」（git/bash/node v20+、week01 另需 python v3.11+） | 同上 | 同上 |

- **采纳理由**：盲测是用「只有 README 的陌生人」视角强制暴露的文档职责缺口——README 定位「总览」、AGENTS.md 定位「接手卡」，导致外部新用户缺少从零复现入口。这不是风格问题而是**可复现性缺陷**，故 3 条全部采纳，无一拒绝。
- **闭环证据**：修复后 `evidence/03-blindtest-round2.log` 记录 `demo 8/8 pass`、`回归 5/5 pass`，P1–P3 全部消除。

### 4.5.3 需求评审的采纳 / 拒绝及理由

| 意见来源 | 意见 | 采纳/拒绝 | 理由 | 引用 |
| --- | --- | --- | --- | --- |
| week08 需求狂欢节 | 3D 图表、云同步、多人协作三需求 | **拒绝** | 按 5 维打分（deps/server/verifiable/effort/contract）分别 3/10、0/10、0/10，均触发「任一维度 0 分即拒绝」阈值；出具 3 份技术拒绝函并锁定 `FROZEN-FEATURES-v1.0.md` | `88d71d3`、`templates/evaluate.js`、`templates/decisions/` |
| week09 MR 评审清单 | 3 条意见（调用侧与定义侧改动不兼容的语义问题等） | **采纳** | 修复后单测 14/14、回归 5/5 全绿才放行 | `49e95b7`、`c1d2a65` |
| week12 盲测卡点 | P1–P3（见上表） | **采纳** | 可复现性缺陷，全部修复 | `910712f` |

### 4.5.4 一句话结论

我方的贡献处理遵循同一原则：**凡属「可验证的缺陷」（盲测卡点、评审清单意见）一律采纳并修复到全绿；凡属「范围外的炫酷需求」按可验证打分规则拒绝并锁定边界；对他人的评审意见如实输出、等待对方回填，不代填、不编造**。

## 五、反思

- 盲测的价值在于**换视角**：写文档的人默认读者「已经知道该看 AGENTS.md」，而盲测强制退回到「只有 README 的陌生人」，立刻暴露了缺少最小复现路径的问题。这也验证了第 7 周 AGENTS.md 交接卡的一个边界——AGENTS.md 对「新会话」足够，但对「外部新用户/只拿到 README」不够。
- 许可证排查的教训：**零第三方依赖**的演示项目是刻意的（Node 内置 `node:test`），这大幅降低了合规成本；唯一引入第三方依赖的是第 1 周（演示依赖崩溃）和第 5 周（演示 Schema 校验），都用了宽松许可证，属可控。
- 局限：盲测由脚本自动执行，模拟的是「机器按文档检索 + 真实跑命令」，不是另开一个真实 AI/人类会话做阅读理解；但卡点（grep 无匹配）与复现（真实测试输出）都是真实命令结果，结论可复现、可审计。
