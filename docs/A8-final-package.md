# A8 · 终期工程封包

> 课程：《人机协同编程与工作流基础》　·　封包时间：2026-12-25
> 提交总数：**35**（`git rev-list --count HEAD`）　·　跟踪文件：274（不含 `work/`、`.venv/`、`node_modules/`）

---

## 一、仓库整洁检查

| 检查项 | 结果 |
| --- | --- |
| 工作区状态 | `git status --short` 为空（干净） |
| 冲突标记 | 无 `<<<<<<<` / `=======` / `>>>>>>>` |
| 生成物泄漏 | `git ls-files` 中**无** `work/`、`out/`、`.venv/`、`node_modules/` |
| 被忽略的生成物 | 全部由 `.gitignore` 覆盖（各周 `work/`、`out/`、week01 `.venv/`、project `out/`） |
| 许可证 | 根 `LICENSE`（MIT），第三方依赖已排查（`week12` 的 `THIRD_PARTY_NOTICES.md`） |

**结论**：仓库干净、可复现、无临时/生成文件入库。

## 二、完整测试：一条命令可运行

新增聚合脚本 **`scripts/test-all.sh`**，一条命令跑通全部测试集：

```bash
bash scripts/test-all.sh
```

真实运行结果（本机，退出码 0）：

| # | 测试集 | 位置 | 结果 |
| --- | --- | --- | --- |
| 1 | focus-log-calc 单测 | `week02/templates/base` | 8/8 |
| 2 | 回归套件 | `week10/templates/baseline` | 5/5 |
| 3 | 数据清洗工具 | `project/` | 9/9 |
| 4 | week01 Python 验收 | `week01/tests`（.venv） | 5/5 |
| 5 | 契约测试 | `week05/work/demo-repo` | 19/19 |
| — | **合计** | — | **46 条，fail=0** |

完整输出已落盘：`docs/evidence/A8-test-all.log`。

> 说明：契约测试（第 5 项）需要 `ajv`/`ajv-formats` 及 `work/demo-repo` 联调环境，`test-all.sh` 优先复用已重建的 `work/`，不存在时才触发 `run_experiment.sh` 重建（会重写 week05 的 `evidence/`，属其脚本正常行为）。

## 三、关键决策说明汇总

> 把 13 周里「为什么这么做」的关键决策收敛成一张表，每条都能在对应 `REPORT.md` / `AGENTS.md` 找到证据。

| # | 决策 | 理由 | 证据 |
| --- | --- | --- | --- |
| 1 | **零第三方依赖**作为演示项目基线 | 让每个实验「一条 `node --test` 即可复现」，不引入安装/版本不确定性 | week02 基线、project PRD |
| 2 | **三不原则**（不强推/不覆盖/不推未验证）为最高纪律 | 单人仓库也坚持，防止「方便」侵蚀「可信」 | `AGENTS.md` §2、week03 |
| 3 | **证据真实、严禁编造** | 课程的「事实来源」是真实终端输出，不是描述 | 根 README 证据原则、每周 `evidence/` |
| 4 | **契约先行**（JSON Schema / 字段口径固定） | 两端独立开发时，字段命名/时间戳不一致是静默 bug 的温床 | week05 Schema、`AGENTS.md` §4 |
| 5 | **单工作区串行审查 + 范围锁定** | 多 AI 并发写同一工作区会造成归属不清的「并发污染」 | week06、`docs/serial-review-and-scope-lock.md` |
| 6 | **需求裁剪：拒绝炫酷但复杂的功能** | 3D 图表/云同步/多人协作都违背「零依赖纯本地」定位 | week08 三份拒绝函 |
| 7 | **「能合并」≠「语义正确」** | git 只见文本冲突，语义冲突靠测试 + MR 评审兜底 | week09 |
| 8 | **回归套件 + 里程碑度量替代「口头进度」** | 用「commit 号 + 测试通过率」验证完成，拒绝空口声称 | week10、week11 |
| 9 | **README 盲测** | 用「新克隆仅按 README 复现」验证文档可无损复现 | week12 |
| 10 | **技术债：宁可重构也要去 heavy 依赖** | 单文件多职责 + rich 依赖阻碍测试与复用 | week13 |
| 11 | **人管方向验收、AI 管执行证据，决策靠可验证依据** | 避免 AI 越权做产品决策 | A7 复盘 |

## 四、封包产物清单

| 类别 | 产物 | 路径 |
| --- | --- | --- |
| 总览 | 项目总览 + 实验索引 + 快速开始 | `README.md` |
| 接手卡 | 新会话接手卡 | `AGENTS.md` |
| 纪律 | 串行审查与范围锁定规范 | `docs/serial-review-and-scope-lock.md` |
| 复盘 | AI 协同工程复盘 | `docs/A7-retrospective.md` |
| 封包 | 本文件 | `docs/A8-final-package.md` |
| 聚合测试 | 一条命令跑全量 | `scripts/test-all.sh` |
| 许可证 | MIT + 第三方清单 | `LICENSE`、`week12/THIRD_PARTY_NOTICES.md` |
| 实验 | 13 周 + 交叉评审 + 自选作品 | `experiments/`、`project/` |

## 五、已知边界（诚实标注）

- 契约测试依赖联网 `npm install`（`ajv`/`ajv-formats`），其余测试集零依赖可直接跑。
- week01 的 Python 测试依赖本地 `.venv`（未入库，需按 README 重建）。
- 本仓库是「课程微实验记录仓库」，`project/` 是自选作品，二者定位不同，勿混为「产品发布」。
