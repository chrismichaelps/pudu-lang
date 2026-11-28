import { readFile, readdir, writeFile } from 'node:fs/promises';
import { realpathSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { join, relative } from 'node:path';

// Every explicit refusal branch the native compilation path can raise, and
// the coverage ledger area that owns it. The coverage ledger counts an area
// complete; this inventory says which refusals that area still carries, so
// "implemented" cannot quietly hide a boundary a checked program can reach.
//
// The inventory is generated from the sources, so a new refusal branch fails
// the check until the page records it and the comparison names its area.

const EMITTER_DIRECTORIES = ['packages/pudu/v0.1/src/Pudu/Backend/Emit'];
const LOWERING_DIRECTORIES = ['packages/pudu/v0.1/src/Pudu/Compiler/Lower'];
const LOWERING_FILES = ['packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs'];

const PAGE = 'wiki/architecture/NATIVE-REFUSALS.md';
const LEDGER_PAGE = 'wiki/architecture/NATIVE-EMISSION.md';
const INVENTORY_START = '<!-- native-refusals:inventory:start -->';
const INVENTORY_END = '<!-- native-refusals:inventory:end -->';
const COMPARISON_START = '<!-- native-refusals:comparison:start -->';
const COMPARISON_END = '<!-- native-refusals:comparison:end -->';

const INVENTORY_HEADER = ['Site', 'Kind', 'Branches', 'Message'];
const COMPARISON_HEADER = ['Family', 'Site', 'Coverage ledger area', 'Boundary'];

// A shared site carries a refusal for every area at once, so it names no
// single area of the coverage ledger.
const SHARED_AREA = 'All coverage areas';

// A Haskell string literal at `index`, or null when the text there is not a
// literal. Escapes are kept as written so a message reads as the source has
// it.
function literalAt(text, index) {
  if (text[index] !== '"') return null;
  let end = index + 1;
  while (end < text.length) {
    if (text[end] === '\\') {
      end += 2;
      continue;
    }
    if (text[end] === '"') return text.slice(index + 1, end);
    end += 1;
  }
  return null;
}

// The text of a call's arguments, from the opening parenthesis to its match.
// Nested parentheses and string literals are respected, so a message that
// carries a parenthesised interpolation stays whole.
function argumentsAt(text, index) {
  let at = index;
  while (at < text.length && /\s/.test(text[at])) at += 1;
  if (text[at] !== '(') return null;
  let depth = 0;
  let end = at;
  while (end < text.length) {
    const character = text[end];
    if (character === '"') {
      const literal = literalAt(text, end);
      if (literal === null) return null;
      end += literal.length + 2;
      continue;
    }
    if (character === '(') depth += 1;
    if (character === ')') {
      depth -= 1;
      if (depth === 0) return text.slice(at + 1, end);
    }
    end += 1;
  }
  return null;
}

// The first literal inside an argument list, or null when the message is a
// value the caller supplies.
function firstLiteral(argumentsText) {
  for (let at = 0; at < argumentsText.length; at += 1) {
    const literal = literalAt(argumentsText, at);
    if (literal !== null) return literal;
  }
  return null;
}

function lineOf(text, index) {
  let line = 1;
  for (let at = 0; at < index; at += 1) if (text[at] === '\n') line += 1;
  return line;
}

function isImportLine(text, index) {
  const start = text.lastIndexOf('\n', index) + 1;
  const end = text.indexOf('\n', index);
  const line = text.slice(start, end < 0 ? text.length : end);
  return /^\s*import\b/.test(line);
}

// The refusal branches in one source file. Each entry is a branch with the
// message the user would read.
export function scan(text, path, kind) {
  const branches = [];
  const take = (message, at) => {
    if (message === null) return;
    branches.push({ path, kind, message, line: lineOf(text, at) });
  };

  if (kind === 'emitter') {
    let at = text.indexOf('refused "');
    while (at >= 0) {
      take(literalAt(text, at + 'refused '.length), at);
      at = text.indexOf('refused "', at + 1);
    }
    at = text.indexOf('Left (FrameFault');
    while (at >= 0) {
      const args = argumentsAt(text, at + 'Left '.length);
      take(args === null ? null : firstLiteral(args), at);
      at = text.indexOf('Left (FrameFault', at + 1);
    }
    return branches;
  }

  for (const marker of ['halt at "', 'refuse at "']) {
    let at = text.indexOf(marker);
    while (at >= 0) {
      take(literalAt(text, at + marker.length - 1), at);
      at = text.indexOf(marker, at + 1);
    }
  }
  let at = text.indexOf('nativeRefusal');
  while (at >= 0) {
    if (isImportLine(text, at)) {
      at = text.indexOf('nativeRefusal', at + 1);
      continue;
    }
    take(messageNear(text, at), at);
    at = text.indexOf('nativeRefusal', at + 1);
  }
  return branches;
}

// The message of a refusal whose text is supplied by a caller: the first
// literal on the branch's own line or the lines that continue it. A branch
// whose message is a value carries no literal and is recorded as such.
function messageNear(text, at) {
  const lines = text.slice(at).split('\n', 4);
  for (const line of lines) {
    const literal = firstLiteral(line);
    if (literal !== null) return literal;
  }
  return '(a message supplied by the caller)';
}

// The distinct branches, grouped by site, kind and message. The count is how
// many branches share that message, so a second copy of a message is a
// change the page must record.
export function inventory(files) {
  const groups = new Map();
  for (const file of files) {
    for (const branch of scan(file.text, file.path, file.kind)) {
      const key = file.path + '|' + file.kind + '|' + branch.message;
      if (!groups.has(key)) {
        groups.set(key, { site: file.path, kind: file.kind, message: branch.message, branches: 0 });
      }
      groups.get(key).branches += 1;
    }
  }
  return [...groups.values()].sort((left, right) => {
    if (left.site !== right.site) return left.site.localeCompare(right.site);
    if (left.kind !== right.kind) return left.kind.localeCompare(right.kind);
    return left.message.localeCompare(right.message);
  });
}

function escapeCell(value) {
  return value.replace(/\|/g, '\\|');
}

export function renderInventory(entries) {
  const rows = entries.map(entry =>
    '| ' + escapeCell(entry.site) + ' | ' + escapeCell(entry.kind) + ' | ' + entry.branches + ' | ' + escapeCell(entry.message) + ' |');
  return [
    '| ' + INVENTORY_HEADER.join(' | ') + ' |',
    '| ' + INVENTORY_HEADER.map(() => '---').join(' | ') + ' |',
    ...rows,
  ].join('\n');
}

function parseTable(page, header) {
  const rows = [];
  for (const line of page.split(/\r?\n/)) {
    if (!line.startsWith('|')) continue;
    const cells = line.slice(1, line.endsWith('|') ? -1 : undefined).split('|').map(cell => cell.trim());
    if (cells.length !== header.length) continue;
    if (cells.every((cell, index) => cell === header[index])) continue;
    if (cells.every(cell => /^-+$/.test(cell))) continue;
    rows.push(cells);
  }
  return rows;
}

function sectionBetween(page, start, end) {
  const from = page.indexOf(start);
  const to = page.indexOf(end);
  if (from < 0 || to < 0 || to < from) return null;
  return page.slice(from + start.length, to);
}

// The coverage ledger's area names, read from the ledger page.
export function ledgerAreas(page) {
  const section = page.match(/^## Coverage ledger\r?\n([\s\S]*?)(?=^## )/m);
  if (!section) return [];
  return section[1]
    .split(/\r?\n/)
    .filter(line => line.startsWith('|'))
    .map(line => line.slice(1, line.endsWith('|') ? -1 : undefined).split('|')[0].trim())
    .filter(area => area.length > 0 && area !== 'Area' && !/^-+$/.test(area));
}

// The comparison the page claims: every refusal site names the ledger area
// that owns it.
export function comparison(page) {
  const section = sectionBetween(page, COMPARISON_START, COMPARISON_END);
  if (section === null) return null;
  const rows = parseTable(section, COMPARISON_HEADER);
  return rows.map(cells => ({ family: cells[0], site: cells[1], area: cells[2], boundary: cells[3] }));
}

export function audit(files, page, ledger) {
  const entries = inventory(files);
  const rendered = renderInventory(entries);
  const section = sectionBetween(page, INVENTORY_START, INVENTORY_END);
  const problems = [];

  if (section === null) {
    problems.push('the page has no refusal inventory between the inventory markers');
  } else if (!section.includes(rendered)) {
    problems.push('the recorded inventory does not match the refusal branches in the sources');
  }

  const rows = comparison(page);
  if (rows === null) {
    problems.push('the page has no refusal comparison table');
    return { entries, rows: [], problems };
  }

  const sites = new Set(entries.map(entry => entry.site));
  const classified = new Set(rows.map(row => row.site));
  for (const site of [...sites].sort()) {
    if (!classified.has(site)) problems.push('unclassified refusal site: ' + site);
  }
  for (const site of [...classified].sort()) {
    if (!sites.has(site)) problems.push('stale refusal site: ' + site);
  }

  const areas = new Set(ledgerAreas(ledger));
  for (const row of rows) {
    const named = row.area.split(';').map(area => area.trim()).filter(area => area.length > 0);
    if (named.length === 0) problems.push('a refusal family names no coverage ledger area (' + row.site + ')');
    for (const area of named) {
      if (area !== SHARED_AREA && !areas.has(area)) {
        problems.push('unknown coverage ledger area: ' + area + ' (' + row.site + ')');
      }
    }
    if (row.family.length === 0) problems.push('a refusal family has no name (' + row.site + ')');
    if (row.boundary.length === 0) problems.push('a refusal family has no boundary (' + row.site + ')');
  }

  return { entries, rows, problems };
}

async function collect(root, directory) {
  const files = [];
  async function walk(path) {
    for (const item of await readdir(path, { withFileTypes: true })) {
      const child = join(path, item.name);
      if (item.isDirectory()) await walk(child);
      else if (item.name.endsWith('.hs')) {
        files.push({
          path: relative(new URL('.', root).pathname, child),
          text: await readFile(child, 'utf8'),
        });
      }
    }
  }
  await walk(fileURLToPath(new URL(directory, root)));
  return files;
}

export async function sources(root) {
  const emitter = [];
  for (const directory of EMITTER_DIRECTORIES) {
    for (const file of await collect(root, directory)) emitter.push(Object.assign({}, file, { kind: 'emitter' }));
  }
  const lowering = [];
  for (const directory of LOWERING_DIRECTORIES) {
    for (const file of await collect(root, directory)) lowering.push(Object.assign({}, file, { kind: 'lowering' }));
  }
  for (const path of LOWERING_FILES) {
    lowering.push({ path, kind: 'lowering', text: await readFile(new URL(path, root), 'utf8') });
  }
  return [...emitter, ...lowering];
}

async function main() {
  const mode = process.argv.slice(2);
  if (mode.length !== 1 || !['--check', '--write'].includes(mode[0])) {
    throw new Error('Usage: node scripts/native-refusals.mjs --check | --write');
  }
  const root = new URL('../', import.meta.url);
  const files = await sources(root);
  const page = await readFile(new URL(PAGE, root), 'utf8');
  const ledger = await readFile(new URL(LEDGER_PAGE, root), 'utf8');

  if (mode[0] === '--write') {
    const rendered = renderInventory(inventory(files));
    const from = page.indexOf(INVENTORY_START);
    const to = page.indexOf(INVENTORY_END);
    if (from < 0 || to < 0 || to < from) {
      throw new Error('the page has no refusal inventory between the inventory markers');
    }
    const written = page.slice(0, from + INVENTORY_START.length)
      + '\n' + rendered + '\n'
      + page.slice(to);
    await writeFile(new URL(PAGE, root), written);
    console.log('the refusal inventory is written');
    return;
  }

  const result = audit(files, page, ledger);
  if (result.problems.length > 0) {
    for (const problem of result.problems) console.error(problem);
    throw new Error(result.problems.length + ' refusal audit problems');
  }
  const sites = new Set(result.entries.map(entry => entry.site));
  const branches = result.entries.reduce((total, entry) => total + entry.branches, 0);
  console.log('every refusal is classified (' + branches + ' branches in ' + result.entries.length
    + ' kinds across ' + sites.size + ' sites, ' + result.rows.length + ' families)');
}

if (process.argv[1] && realpathSync(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main().catch(error => {
    console.error(error.message);
    process.exitCode = 1;
  });
}
