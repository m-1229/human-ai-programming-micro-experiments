# 第三方依赖许可证清单（Third-Party Notices）

> A6 补强第一部分：为仓库加上 MIT LICENSE，并排查所有第三方依赖的许可证兼容性。
> 本清单列出本仓库代码/演示项目所引用或锁定的全部第三方依赖及其许可证，
> 用于说明「MIT 主项目 + 第三方依赖」之间不存在许可证冲突。
> 实测命令与原始输出见 [`evidence/01-license-audit.log`](evidence/01-license-audit.log)。

## 1. 排查范围与方法

- **本仓库主体**：课程微实验记录（Markdown + 复现脚本 + 演示项目源码），无发布型二进制，采用 **MIT License**（见根 [`LICENSE`](../../LICENSE)）。
- **第三方依赖来源**（全部依赖清单文件，实测定位见证据日志第 1 节）：
  1. `experiments/week01-dependency-crash/requirements.txt` —— Python 依赖，锁定 `rich==15.0.0` 及其传递依赖；
  2. `experiments/week05-schema-contract/templates/contract/package.json` —— Node 依赖，锁定 `ajv@8.20.0`、`ajv-formats@3.0.1` 及其传递依赖。
- **其余 `package.json`**（week02/week03/week04/week06/week10 的演示项目）均为「零第三方依赖」，只用 Node 内置 `node:test`，无需排查。
- **方法**：Node 依赖以本机已安装 `node_modules/<pkg>/package.json` 的 `license` 字段实测为准；Python 依赖许可证以 PyPI 官方元数据与项目官方仓库为准（`rich`=MIT、`markdown-it-py`=MIT、`mdurl`=MIT、`Pygments`=BSD-2-Clause）。

## 2. 依赖许可证总表

### 2.1 Python（第 1 周，`requirements.txt` 锁定）

| 依赖 | 版本 | 许可证 | 是否与 MIT 兼容 |
| --- | --- | --- | --- |
| rich | 15.0.0 | MIT | 是 |
| markdown-it-py | 4.4.0 | MIT | 是 |
| mdurl | 0.1.2 | MIT | 是 |
| Pygments | 2.21.0 | BSD-2-Clause | 是 |

### 2.2 Node（第 5 周，`package.json` 锁定，`license` 字段实测）

| 依赖 | 版本 | 许可证 | 是否与 MIT 兼容 |
| --- | --- | --- | --- |
| ajv | 8.20.0 | MIT | 是 |
| ajv-formats | 3.0.1 | MIT | 是 |
| fast-deep-equal（传递） | 3.1.3 | MIT | 是 |
| fast-uri（传递） | 3.1.9 | BSD-3-Clause | 是 |
| json-schema-traverse（传递） | 1.0.0 | MIT | 是 |
| require-from-string（传递） | 2.0.2 | MIT | 是 |

## 3. 兼容性结论

1. **无 copyleft / 传染性许可证**：所有依赖均为 **MIT** 或 **BSD-2-Clause / BSD-3-Clause** 类宽松许可证，不含 GPL / LGPL / AGPL / SSPL 等要求「衍生作品同样开源」的许可证，不存在与 MIT 主项目相冲突的义务。
2. **BSD 类许可证的重新分发义务**：`Pygments`（BSD-2-Clause）与 `fast-uri`（BSD-3-Clause）要求**保留版权声明与许可证文本**。本仓库仅把依赖**锁定在依赖清单中（声明式引用）**，不随仓库重新分发这些第三方库的源码或二进制（`node_modules/`、`.venv/` 均已被 `.gitignore` 忽略、不入库），因此当前「仅引用、不分发」的用法不触发重新分发义务。
3. **建议**：若未来某一天要把演示项目打成可分发的包（如发布 wheel / npm 包 / 独立二进制），需在分发包内附带 `Pygments` 与 `fast-uri` 的版权声明与许可证原文（即本清单的「第三方声明」），并把本 `THIRD_PARTY_NOTICES.md` 一并打包。
4. **主项目自身**：MIT 许可证允许他人自由使用、复制、修改、合并、发布、再许可本仓库内容，仅要求保留版权与许可声明——与教学记录仓库的定位一致。

## 4. 改动清单（A6 第一部分）

- 新增根 [`LICENSE`](../../LICENSE)（MIT 全文，版权行标注本课程微实验仓库）。
- 新增本 `THIRD_PARTY_NOTICES.md`，汇总两处依赖树共 10 个第三方包的许可证与兼容性结论。
- 证据日志：[`evidence/01-license-audit.log`](evidence/01-license-audit.log)。
