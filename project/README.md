# Data Scrubber — 数据清洗工具

纯本地、零第三方依赖的命令行数据清洗工具（课程自选作品）。读入「脏」CSV / JSON，做**剔空 → 去重 → 类型规范化 → 字段修剪**，输出干净文件 + 清洗报告。

- 立项与契约：[`PRD.md`](PRD.md)
- 三不原则声明：见 PRD §3

## 快速开始

环境：`node` v20+（仅用内置模块，零 `npm install`）。

```bash
# 1. 进入项目
cd project

# 2. 跑测试（9 条，全绿）
npm test

# 3. 跑一个真实清洗（输入脏 CSV → 输出干净 CSV）
node src/report.js data/raw-sample.csv

# 查看输出
cat out/raw-sample.clean.csv
```

## 目录

```text
project/
├── PRD.md              # 立项文档（三不原则 / MVP 功能清单 / 验收契约）
├── README.md           # 本文件
├── package.json        # 零第三方依赖，仅 node:test
├── src/
│   ├── clean.js        # 清洗核心（剔空/去重/规范化/修剪）
│   ├── contract.js     # 验收契约校验（输出前断言，未验证不落盘）
│   └── report.js       # CLI 入口 + CSV/JSON 解析与序列化
├── tests/clean.test.js # 9 条测试用例
├── data/raw-sample.csv # 脏数据样例
└── out/                # 清洗输出（已 gitignore）
```

## 用法

```
node src/report.js <输入文件> [输出文件]
```

- 支持 `.csv` / `.json`（JSON 顶层为对象数组）。
- 默认输出 `out/<basename>.clean.<ext>`。
- 数字字段规范化需在代码里传 `numericFields`（CLI 示例见 `src/report.js` 默认规则；如需按字段名配置，可在调用处扩展）。
