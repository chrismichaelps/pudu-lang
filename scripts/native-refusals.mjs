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
const FRAME_DIRECTORIES = ['packages/pudu/v0.1/src/Pudu/Compiler/Frame'];
const FRAME_FILES = ['packages/pudu/v0.1/src/Pudu/Compiler/Frame.hs'];

const PAGE = 'wiki/architecture/NATIVE-REFUSALS.md';
const LEDGER_PAGE = 'wiki/architecture/NATIVE-EMISSION.md';
const INVENTORY_START = '<!-- native-refusals:inventory:start -->';
const INVENTORY_END = '<!-- native-refusals:inventory:end -->';
const COMPARISON_START = '<!-- native-refusals:comparison:start -->';
const COMPARISON_END = '<!-- native-refusals:comparison:end -->';
const FINDINGS_START = '<!-- native-refusals:findings:start -->';
const FINDINGS_END = '<!-- native-refusals:findings:end -->';

const INVENTORY_HEADER = ['Site', 'Kind', 'Branches', 'Message'];
const COMPARISON_HEADER = ['Family', 'Site', 'Coverage ledger area', 'Boundary'];
const FINDINGS_HEADER = ['Coverage area', 'Refusal families', 'Finding'];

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

// The message of a refusal written as a literal or as an interpolated
// argument list: `refuse at "text"` and `refuse at ("text " <> name)` are
// both refusals, and the second names its fixed part.
function messageAt(text, index) {
  let at = index;
  while (at < text.length && /\s/.test(text[at])) at += 1;
  const literal = literalAt(text, at);
  if (literal !== null) return literal;
  const argumentsText = argumentsAt(text, at);
  return argumentsText === null ? null : firstLiteral(argumentsText);
}

function lineOf(text, index) {
  let line = 1;
  for (let at = 0; at < index; at += 1) if (text[at] === '\n') line += 1;
  return line;
}

function isImportLine(text, index) {
  const start = text.lastIndexOf('\n', index) + 1;
  const line = text.slice(start, index);
  if (/^\s*import\b/.test(line)) return true;
  // A continued import list: walk back to the last line that starts at
  // column zero and ask whether it opens an import.
  let previousEnd = start - 2;
  while (previousEnd >= 0) {
    const previousStart = text.lastIndexOf('\n', previousEnd) + 1;
    const previous = text.slice(previousStart, previousEnd + 1);
    if (previous.length > 0 && !/^\s/.test(previous)) return /^\s*import\b/.test(previous);
    previousEnd = previousStart - 2;
  }
  return false;
}

// The line a word stands on, without its newline.
function lineAt(text, index) {
  const start = text.lastIndexOf('\n', index) + 1;
  const end = text.indexOf('\n', index);
  return text.slice(start, end < 0 ? text.length : end);
}

// The helper that reports a frame fault is declared once: its type signature
// and its binding are not refusal branches, only its calls are.
function isDefinitionLine(text, index) {
  return /^\s*fault\s*(::|[A-Za-z_][A-Za-z0-9_']*(\s+[A-Za-z_][A-Za-z0-9_']*)*\s*=)/.test(lineAt(text, index));
}

// Every place a word stands on its own, so a name that ends in the marker is
// not mistaken for it.
function occurrences(text, word) {
  const found = [];
  let at = text.indexOf(word);
  while (at >= 0) {
    const before = at === 0 ? '' : text[at - 1];
    const after = text[at + word.length] ?? '';
    if (!/[A-Za-z0-9_']/.test(before) && !/[A-Za-z0-9_']/.test(after)) found.push(at);
    at = text.indexOf(word, at + 1);
  }
  return found;
}

// The refusal branches in one source file. Each entry is a branch with the
// message the user would read.
export function scan(text, path, kind) {
  const branches = [];
  const take = (message, at) => {
    if (message === null) return;
    branches.push({ path, kind, message: message.trimEnd(), line: lineOf(text, at) });
  };

  if (kind === 'emitter' || kind === 'frame') {
    if (kind === 'emitter') {
      for (const at of occurrences(text, 'refused')) {
        take(literalAt(text, at + 'refused '.length), at);
      }
    }
    for (const at of occurrences(text, 'Left (FrameFault')) {
      take(messageAt(text, at + 'Left '.length), at);
    }
    if (kind === 'frame') {
      // The frame lowering reports its own faults with `fault (Just at)
      // "message"`, whose message sits beside the span rather than inside the
      // call's first argument.
      for (const at of occurrences(text, 'fault')) {
        if (isImportLine(text, at) || isDefinitionLine(text, at)) continue;
        // A name in an export or import list is not a call.
        let after = at + 'fault'.length;
        while (after < text.length && /\s/.test(text[after])) after += 1;
        if (',)]'.includes(text[after] ?? '')) continue;
        take(messageNear(text, at), at);
      }
    }
    return branches;
  }

  for (const marker of ['halt at', 'refuse at']) {
    for (const at of occurrences(text, marker)) {
      take(messageAt(text, at + marker.length), at);
    }
  }
  for (const at of occurrences(text, 'nativeRefusal')) {
    if (isImportLine(text, at)) continue;
    take(messageNear(text, at), at);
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

// The findings the page draws from the comparison: one row per ledger area,
// with the number of refusal families that area carries.
export function findings(page) {
  const section = sectionBetween(page, FINDINGS_START, FINDINGS_END);
  if (section === null) return null;
  const rows = parseTable(section, FINDINGS_HEADER);
  return rows.map(cells => ({ area: cells[0], families: cells[1], finding: cells[2] }));
}

// The areas a comparison row names, in the order the row names them.
function areasOf(row) {
  return row.area.split(';').map(area => area.trim()).filter(area => area.length > 0);
}

// How many refusal families each ledger area carries, counted from the
// comparison table.
export function familiesByArea(rows, areas) {
  const counts = new Map(areas.map(area => [area, 0]));
  for (const row of rows) {
    for (const area of areasOf(row)) {
      if (area === SHARED_AREA) continue;
      if (counts.has(area)) counts.set(area, counts.get(area) + 1);
    }
  }
  return counts;
}

export function audit(files, page, ledger) {
  const entries = inventory(files);
  const rendered = renderInventory(entries);
  const section = sectionBetween(page, INVENTORY_START, INVENTORY_END);
  const problems = [];

  if (section === null) {
    problems.push('the page has no refusal inventory between the inventory markers');
  } else if (section.trim() !== rendered.trim()) {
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
    const named = areasOf(row);
    if (named.length === 0) problems.push('a refusal family names no coverage ledger area (' + row.site + ')');
    for (const area of named) {
      if (area !== SHARED_AREA && !areas.has(area)) {
        problems.push('unknown coverage ledger area: ' + area + ' (' + row.site + ')');
      }
    }
    if (row.family.length === 0) problems.push('a refusal family has no name (' + row.site + ')');
    if (row.boundary.length === 0) problems.push('a refusal family has no boundary (' + row.site + ')');
  }

  // The findings table states how many refusal families each area carries;
  // that count is read from the comparison table, so the two cannot drift.
  const drawn = findings(page);
  if (drawn === null) {
    problems.push('the page has no findings table between the findings markers');
  } else {
    const counts = familiesByArea(rows, ledgerAreas(ledger));
    for (const area of ledgerAreas(ledger)) {
      const row = drawn.find(entry => entry.area === area);
      if (!row) {
        problems.push('a coverage area has no findings row: ' + area);
        continue;
      }
      if (row.families !== String(counts.get(area) ?? 0)) {
        problems.push('the findings row for ' + area + ' claims ' + row.families
          + ' refusal families, the comparison table carries ' + (counts.get(area) ?? 0));
      }
      if (row.finding.length === 0) problems.push('a findings row has no finding (' + area + ')');
    }
    for (const row of drawn) {
      if (!areas.has(row.area)) problems.push('a findings row names an unknown coverage area: ' + row.area);
    }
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
  lowering.push(...await readFiles(root, LOWERING_FILES, 'lowering'));
  const frame = [];
  for (const directory of FRAME_DIRECTORIES) {
    for (const file of await collect(root, directory)) frame.push(Object.assign({}, file, { kind: 'frame' }));
  }
  frame.push(...await readFiles(root, FRAME_FILES, 'frame'));
  return [...emitter, ...lowering, ...frame];
}

// The named source files, read when they are there. A file that is not there
// carries no branches; the page's inventory then disagrees with the scan, and
// the check says so.
async function readFiles(root, paths, kind) {
  const files = [];
  for (const path of paths) {
    try {
      files.push({ path, kind, text: await readFile(new URL(path, root), 'utf8') });
    } catch (error) {
      if (error.code !== 'ENOENT') throw error;
    }
  }
  return files;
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
