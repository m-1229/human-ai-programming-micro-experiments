'use strict';
/*
 * 交接探针：模拟「新会话」在两种条件下接手同一个仓库副本。
 *   --mode no-doc    : 副本里没有任何说明文档（无 README/AGENTS/各实验 README/REPORT）
 *   --mode with-doc  : 副本里只有根目录 README.md + AGENTS.md 两份文档
 *   --mode docs-check: 只读真实仓库根目录的 README.md + AGENTS.md，检查 10 个交接事实是否可达
 * 探针只读取/修改 --target 指定的副本目录，不会改动源仓库。
 */
const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { performance } = require('node:perf_hooks');

const args = {};
for (let i = 2; i < process.argv.length; i += 2) args[process.argv[i].replace(/^--/, '')] = process.argv[i + 1];
const MODE = args.mode;
const TARGET = path.resolve(args.target || '.');
if (!['no-doc', 'with-doc', 'docs-check'].includes(MODE)) {
  console.error('usage: node handover_probe.js --mode no-doc|with-doc|docs-check --target <dir>');
  process.exit(2);
}

const SKIP_DIRS = new Set(['.git', 'node_modules', 'work', 'out', '.venv', '.workbuddy']);
function walk(dir, out = []) {
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    if (ent.isDirectory()) {
      if (SKIP_DIRS.has(ent.name)) continue;
      walk(path.join(dir, ent.name), out);
    } else {
      out.push(path.join(dir, ent.name));
    }
  }
  return out;
}
const rel = (p) => path.relative(TARGET, p).replace(/\\/g, '/');
const read = (p) => fs.readFileSync(p, 'utf8');
const now = () => performance.now();

// 10 个「新会话接手必须知道」的事实。docRe 用于只查文档；codeRe 用于无文档时从代码/脚本/日志里找线索。
const QUESTIONS = [
  { id: 'H1', q: '这个仓库是做什么的（课程与用途）', docRe: /课程微实验记录仓库|《人机协同编程与工作流基础》/, codeRe: /课程微实验|focus-log-calc/ },
  { id: 'H2', q: '实验目录放哪里、怎么命名', docRe: /weekNN-<topic>|experiments\/weekNN-<topic>/, codeRe: /week0[1-9]-[a-z-]+\// },
  { id: 'H3', q: '证据规则（真实运行、不得编造）', docRe: /真实终端输出|真实、可复现、可审计|严禁编造/, codeRe: /evidence\// },
  { id: 'H4', q: '协作三不原则', docRe: /三不原则/, codeRe: /三不原则/ },
  { id: 'H5', q: '运行与测试命令', docRe: /run_experiment\.sh/, codeRe: /run_experiment\.sh|node --test/ },
  { id: 'H6', q: 'Schema 契约字段命名与时间戳约定', docRe: /draft 2020-12|YYYY-MM-DDTHH:mm:ssZ/, codeRe: /user_id|occurred_at/ },
  { id: 'H7', q: '哪些目录不入库（work/out/.workbuddy 等）', docRe: /不纳入仓库|不入库|\.workbuddy\//, codeRe: /work\/|\.workbuddy/ },
  { id: 'H8', q: '提交与推送约定（原子提交 / 前缀 / push origin main）', docRe: /原子提交|git push origin main/, codeRe: /原子提交|git commit/ },
  { id: 'H9', q: '禁止事项（禁 force push、禁覆盖他人提交、禁冲突标记）', docRe: /绝不强制推送|--force-with-lease|冲突标记/, codeRe: /绝不强制|force-with-lease|冲突标记/ },
  { id: 'H10', q: '当前进度（哪些周已完成、第 14 周不做）', docRe: /当前进度|week14/, codeRe: /week14|第 14 周/ },
];

function findInText(text, re) {
  const lines = text.split(/\r?\n/);
  for (let i = 0; i < lines.length; i++) {
    if (re.test(lines[i])) return { line: i + 1, snippet: lines[i].trim().slice(0, 90) };
  }
  return null;
}

function printHeader(extra = []) {
  console.log('# 交接探针运行记录');
  console.log(`# 模式: ${MODE}`);
  console.log(`# 目标副本: ${TARGET}`);
  console.log(`# 时间: ${new Date().toISOString()}`);
  console.log(`# 环境: node ${process.version} / ${process.platform}`);
  for (const [k, v] of extra) console.log(`# ${k}: ${v}`);
  console.log('');
}

function docsInventory() {
  const all = walk(TARGET);
  const md = all.filter((p) => p.toLowerCase().endsWith('.md')).map(rel).sort();
  const rootReadme = all.find((p) => rel(p) === 'README.md');
  const rootAgents = all.find((p) => rel(p) === 'AGENTS.md');
  return { all, md, rootReadme, rootAgents };
}

function answerFromDocs(docsText) {
  console.log('## 1. 仅凭文档回答 10 个接手问题');
  if (!docsText) {
    console.log('（没有任何文档：README.md / AGENTS.md 均不存在，10 个问题都无法从文档确认）');
    return 0;
  }
  let hit = 0;
  for (const item of QUESTIONS) {
    const m = findInText(docsText, item.docRe);
    if (m) {
      hit++;
      console.log(`  [可达] ${item.id} ${item.q} -> 文档第 ${m.line} 行: ${m.snippet}`);
    } else {
      console.log(`  [缺失] ${item.id} ${item.q}`);
    }
  }
  console.log(`文档可达: ${hit}/${QUESTIONS.length}`);
  return hit;
}

function scanCodeClues(files) {
  console.log('## 2. 无文档时从代码 / 脚本 / 历史日志里找线索');
  const isDoc = (p) => p.toLowerCase().endsWith('.md');
  const codeExt = /\.(js|json|sh|py|toml|yml|yaml|txt|csv|gitignore|gitattributes)$/i;
  const codeFiles = files.filter((p) => !isDoc(p) && (codeExt.test(p) || path.basename(p) === '.gitignore' || path.basename(p) === '.gitattributes') && !rel(p).includes('/evidence/'));
  const allTextFiles = files.filter((p) => !isDoc(p) && !/\.(png|jpg|jpeg|gif|zip)$/i.test(p));
  const stats = (list) => {
    let bytes = 0; let lines = 0;
    for (const p of list) {
      const s = read(p);
      bytes += Buffer.byteLength(s);
      lines += s.split(/\r?\n/).length;
    }
    return { count: list.length, bytes, lines };
  };
  const cs = stats(codeFiles);
  const as = stats(allTextFiles);
  console.log(`仅代码/脚本/配置（不含 evidence/）: ${cs.count} 个文件, ${cs.bytes} 字节, ${cs.lines} 行`);
  console.log(`连同历史日志（不含 .md）: ${as.count} 个文件, ${as.bytes} 字节, ${as.lines} 行`);
  console.log('');

  let codeHit = 0; let allHit = 0;
  for (const item of QUESTIONS) {
    let foundCode = null;
    for (const p of codeFiles) {
      const m = findInText(read(p), item.codeRe);
      if (m) { foundCode = { file: rel(p), ...m }; break; }
    }
    let foundAll = foundCode;
    if (!foundAll) {
      for (const p of allTextFiles) {
        const m = findInText(read(p), item.codeRe);
        if (m) { foundAll = { file: rel(p), ...m }; break; }
      }
    }
    if (foundCode) codeHit++;
    if (foundAll) allHit++;
    if (foundAll) {
      console.log(`  [线索${foundCode ? '' : '（仅日志）'}] ${item.id} ${item.q} -> ${foundAll.file}:${foundAll.line}: ${foundAll.snippet}`);
    } else {
      console.log(`  [无线索] ${item.id} ${item.q}`);
    }
  }
  console.log(`代码/脚本可拼凑线索: ${codeHit}/${QUESTIONS.length}；连同历史日志: ${allHit}/${QUESTIONS.length}`);
  return { cs, as, codeHit, allHit };
}

function runNodeTest(baseDir) {
  const r = spawnSync(process.execPath, ['--test', '--test-reporter=spec'], { cwd: baseDir, encoding: 'utf8' });
  return { status: r.status, out: (r.stdout || '') + (r.stderr || '') };
}

function applySmallChange(baseDir, taskStart) {
  console.log('## 3. 小修改任务：为 focus-log-calc 增加 longestMinutes 字段');
  const statsPath = path.join(baseDir, 'src', 'stats.js');
  const reportPath = path.join(baseDir, 'src', 'report.js');
  const statsTestPath = path.join(baseDir, 'tests', 'stats.test.js');
  const reportTestPath = path.join(baseDir, 'tests', 'report.test.js');

  const before = runNodeTest(baseDir);
  const beforePass = /ℹ pass (\d+)/.exec(before.out);
  const beforeFail = /ℹ fail (\d+)/.exec(before.out);
  console.log(`修改前基线测试: exit=${before.status}, pass=${beforePass ? beforePass[1] : '?'}, fail=${beforeFail ? beforeFail[1] : '?'}`);

  let s = read(statsPath).replace(/\r\n/g, '\n');
  const anchor = '    averageMinutes: valid.length === 0 ? 0 : roundToOne(totalMinutes / valid.length),\n';
  if (!s.includes(anchor)) throw new Error('stats.js 未找到预期锚点');
  s = s.replace(anchor, anchor + '    longestMinutes: valid.length === 0 ? 0 : Math.max(...valid.map((entry) => entry.minutes)),\n');
  fs.writeFileSync(statsPath, s, 'utf8');

  let r = read(reportPath).replace(/\r\n/g, '\n');
  const oldTpl = 'return `有效记录 ${summary.sessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条。`;';
  const newTpl = 'return `有效记录 ${summary.sessions} 条，总计 ${summary.totalMinutes} 分钟，平均 ${summary.averageMinutes} 分钟/条，最长一次 ${summary.longestMinutes} 分钟。`;';
  if (!r.includes(oldTpl)) throw new Error('report.js 未找到预期模板');
  fs.writeFileSync(reportPath, r.replace(oldTpl, newTpl), 'utf8');

  let st = read(statsTestPath).replace(/\r\n/g, '\n');
  st = st.replace('    averageMinutes: 0,\n    byTag: {},', '    averageMinutes: 0,\n    longestMinutes: 0,\n    byTag: {},');
  st += "\ntest('summarize：最长单次 60 分钟（只算有效记录）', () => {\n  const summary = summarize(entries);\n  assert.equal(summary.longestMinutes, 60);\n});\n";
  fs.writeFileSync(statsTestPath, st, 'utf8');

  let rt = read(reportTestPath).replace(/\r\n/g, '\n');
  const rtAnchor = '  assert.match(text, /平均 33\\.1 分钟\\/条/);\n';
  if (!rt.includes(rtAnchor)) throw new Error('report.test.js 未找到预期锚点');
  rt = rt.replace(rtAnchor, rtAnchor + '  assert.match(text, /最长一次 60 分钟/);\n');
  fs.writeFileSync(reportTestPath, rt, 'utf8');

  const after = runNodeTest(baseDir);
  const pass = /ℹ pass (\d+)/.exec(after.out);
  const fail = /ℹ fail (\d+)/.exec(after.out);
  console.log('修改后测试输出（尾部）:');
  console.log(after.out.split(/\r?\n/).filter((l) => /[✔✖]|ℹ (tests|pass|fail)/.test(l)).join('\n'));
  console.log(`修改后测试: exit=${after.status}, pass=${pass ? pass[1] : '?'}, fail=${fail ? fail[1] : '?'}`);
  const elapsed = Math.round(now() - taskStart);
  console.log(`小修改任务耗时（从开始发现到测试通过）: ${elapsed} ms（${(elapsed / 1000).toFixed(2)} s）`);
  return { status: after.status, pass: pass ? Number(pass[1]) : 0, fail: fail ? Number(fail[1]) : 0, elapsed };
}

function findDemoProjectByWalking() {
  const hits = [];
  (function rec(dir, depth) {
    if (depth > 6) return;
    for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
      if (ent.isDirectory()) {
        if (SKIP_DIRS.has(ent.name)) continue;
        rec(path.join(dir, ent.name), depth + 1);
      } else if (ent.name === 'package.json') {
        try {
          const pkg = JSON.parse(read(path.join(dir, ent.name)));
          if (pkg.name === 'focus-log-calc') hits.push(path.dirname(path.join(dir, ent.name)));
        } catch {}
      }
    }
  })(TARGET, 0);
  return hits;
}

function main() {
  const t0 = now();
  printHeader();

  if (MODE === 'docs-check') {
    const inv = docsInventory();
    const readme = inv.rootReadme ? read(inv.rootReadme) : '';
    const agents = inv.rootAgents ? read(inv.rootAgents) : '';
    console.log(`README.md: ${inv.rootReadme ? Buffer.byteLength(readme) + ' 字节 / ' + readme.split(/\r?\n/).length + ' 行' : '缺失'}`);
    console.log(`AGENTS.md: ${inv.rootAgents ? Buffer.byteLength(agents) + ' 字节 / ' + agents.split(/\r?\n/).length + ' 行' : '缺失'}`);
    console.log('');
    const hit = answerFromDocs(readme + '\n' + agents);
    const elapsed = Math.round(now() - t0);
    console.log('');
    console.log(`汇总: 只读 README.md + AGENTS.md 两份文档，可达 ${hit}/${QUESTIONS.length}，耗时 ${elapsed} ms`);
    if (hit !== QUESTIONS.length) process.exitCode = 1;
    return;
  }

  const inv = docsInventory();
  console.log('## 0. 文档清点');
  console.log(`根目录 README.md: ${inv.rootReadme ? '存在' : '不存在'}；根目录 AGENTS.md: ${inv.rootAgents ? '存在' : '不存在'}；副本中 .md 文档共 ${inv.md.length} 个${inv.md.length ? ': ' + inv.md.join(', ') : ''}`);
  console.log('');

  let docsText = '';
  let facts = 0;
  if (MODE === 'with-doc') {
    if (!inv.rootReadme || !inv.rootAgents) throw new Error('with-doc 副本缺少 README.md 或 AGENTS.md');
    docsText = read(inv.rootReadme) + '\n' + read(inv.rootAgents);
    const kb = (Buffer.byteLength(docsText) / 1024).toFixed(1);
    console.log(`仅阅读 README.md + AGENTS.md（合计 ${kb} KB / ${docsText.split(/\r?\n/).length} 行），不读任何实验 README/REPORT。`);
    console.log('');
    facts = answerFromDocs(docsText);
  } else {
    facts = answerFromDocs('');
  }
  console.log('');

  let scan = null;
  if (MODE === 'no-doc') scan = scanCodeClues(inv.all);
  console.log('');

  // 小修改任务
  const taskStart = now();
  let baseDir = null;
  let locateMs = 0;
  if (MODE === 'with-doc') {
    const documented = 'experiments/week02-overwrite-recovery/templates/base/';
    if (!docsText.includes(documented)) throw new Error('AGENTS.md 中缺少演示项目路径');
    baseDir = path.join(TARGET, 'experiments', 'week02-overwrite-recovery', 'templates', 'base');
    if (!fs.existsSync(path.join(baseDir, 'package.json'))) throw new Error('演示项目目录不存在');
    const pkg = JSON.parse(read(path.join(baseDir, 'package.json')));
    locateMs = now() - taskStart;
    console.log(`按 AGENTS.md 第 5 节定位演示项目: ${documented}（耗时 ${Math.round(locateMs)} ms）`);
    console.log(`按 AGENTS.md / package.json 确认测试命令: ${pkg.scripts.test}`);
  } else {
    const t = now();
    const hits = findDemoProjectByWalking();
    locateMs = now() - t;
    if (hits.length === 0) throw new Error('未能定位 focus-log-calc 项目');
    if (hits.length > 1) {
      console.log(`无文档阻碍：遍历到 ${hits.length} 个同名 focus-log-calc 项目，无法从文档判断应改哪一个（只能询问原作者或猜测）：`);
      for (const h of hits) console.log(`  - ${rel(h)}`);
      baseDir = hits.find((h) => rel(h).endsWith('week02-overwrite-recovery/templates/base')) || hits[0];
      console.log(`按路径启发式猜测为 ${rel(baseDir)}（无文档可证实）；遍历定位耗时 ${Math.round(locateMs)} ms`);
    } else {
      baseDir = hits[0];
      console.log(`无文档：遍历目录才定位到演示项目 ${rel(baseDir)}（耗时 ${Math.round(locateMs)} ms）`);
    }
    const pkg = JSON.parse(read(path.join(baseDir, 'package.json')));
    console.log(`从 package.json 读出测试命令: ${pkg.scripts.test}`);
    const targetFiles = ['src/stats.js', 'src/report.js', 'tests/stats.test.js', 'tests/report.test.js'];
    let lines = 0;
    for (const f of targetFiles) lines += read(path.join(baseDir, f)).split(/\r?\n/).length;
    console.log(`为确认接口契约，需阅读 src/tests 4 个文件共 ${lines} 行（另有 src/config.js、data/focus-log.json 与既有测试断言语义）`);
  }
  console.log('');

  const result = applySmallChange(baseDir, taskStart);
  console.log('');

  const total = Math.round(now() - t0);
  console.log('## 4. 汇总');
  console.log(JSON.stringify({
    mode: MODE,
    docsFiles: inv.md.length,
    factsFromDocs: `${facts}/${QUESTIONS.length}`,
    codeClues: scan ? { codeOnly: `${scan.codeHit}/${QUESTIONS.length}`, withLogs: `${scan.allHit}/${QUESTIONS.length}`, codeFiles: scan.cs.count, codeBytes: scan.cs.bytes, allFiles: scan.as.count, allBytes: scan.as.bytes } : null,
    locateMs: Math.round(locateMs),
    taskMs: result.elapsed,
    tests: { pass: result.pass, fail: result.fail, exit: result.status },
    totalMs: total,
  }, null, 2));
  if (result.status !== 0 || result.fail !== 0) process.exitCode = 1;
}

main();
