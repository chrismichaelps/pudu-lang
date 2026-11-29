import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, copyFile, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { audit, comparison, findings, familiesByArea, inventory, ledgerAreas, renderInventory, scan } from '../scripts/native-refusals.mjs';

const emitter = 'packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs';
const lowering = 'packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs';
const frame = 'packages/pudu/v0.1/src/Pudu/Compiler/Frame/Body.hs';

const ledger = [
  '## Coverage ledger',
  '',
  '| Area | State | Next obligation |',
  '| --- | --- | --- |',
  '| Scalars | Implemented | Preserve |',
  '| Collections | Implemented | Preserve |',
  '',
  '## Other',
  '',
].join('\n');

const page = (inventoryRows, comparisonRows, findingsRows = [
  '| Coverage area | Refusal families | Finding |',
  '| --- | --- | --- |',
  '| Scalars | 1 | one family |',
  '| Collections | 1 | one family |',
].join('\n')) => [
  '<!-- native-refusals:inventory:start -->',
  inventoryRows,
  '<!-- native-refusals:inventory:end -->',
  '',
  '<!-- native-refusals:comparison:start -->',
  comparisonRows,
  '<!-- native-refusals:comparison:end -->',
  '',
  '<!-- native-refusals:findings:start -->',
  findingsRows,
  '<!-- native-refusals:findings:end -->',
  '',
].join('\n');

test('finds the emitter and lowering refusal branches with their messages', () => {
  const emitterText = [
    'module Value where',
    '  refused reason = Left (FrameFault Nothing reason)',
    '  case value of',
    '    _ -> refused "a kept constant without a cell layout"',
    '  where',
    '    other = Left (FrameFault (Just at) "an invalid scalar frame slot")',
  ].join('\n');
  const loweringText = [
    'module Array where',
    '  rule = halt at "an array without a native element type" state',
    '  other = refuse at "an array projection with incompatible element layouts" state',
  ].join('\n');
  const found = scan(emitterText, emitter, 'emitter');
  assert.deepEqual(found.map(branch => branch.message), [
    'a kept constant without a cell layout',
    'an invalid scalar frame slot',
  ]);
  assert.ok(found.every(branch => branch.kind === 'emitter'));
  assert.deepEqual(scan(loweringText, lowering, 'lowering').map(branch => branch.message), [
    'an array without a native element type',
    'an array projection with incompatible element layouts',
  ]);
});

test('finds a refusal whose message is interpolated and records its fixed part', () => {
  const loweringText = [
    'module Default where',
    '  rule = refuse at ("a default of type " <> coreTypeName kind) ready',
    '  other = halt at ("a call to " <> member <> " on Bytes") after',
  ].join('\n');
  assert.deepEqual(scan(loweringText, lowering, 'lowering').map(branch => branch.message), [
    'a call to',
    'a default of type',
  ]);
});

test('finds the frame lowering faults and leaves its declarations alone', () => {
  const frameText = [
    'module Body where',
    'import Pudu.Compiler.Frame.State',
    '  ( Build, BuildState (..), Flow (..), begin, bindLocal, fault, finish',
    '  )',
    'module Pudu.Compiler.Frame.State',
    '  ( fault, freshSlot)',
    '  where',
    'fault :: Maybe Span -> Text -> Build a',
    'fault at message = Build $ \\_ -> Left (FrameFault at message)',
    '  rule = fault (Just at) "a record literal without every declared field"',
    '  other = fault Nothing "a duplicate frame block label"',
  ].join('\n');
  assert.deepEqual(scan(frameText, frame, 'frame').map(branch => branch.message), [
    'a record literal without every declared field',
    'a duplicate frame block label',
  ]);
});

test('groups branches by site, kind and message and counts the copies', () => {
  const files = [
    { path: emitter, kind: 'emitter', text: 'x = refused "a kept constant without a cell layout"' },
    { path: emitter, kind: 'emitter', text: 'y = refused "a kept constant without a cell layout"' },
    { path: emitter, kind: 'emitter', text: 'z = refused "a closure over an unknown function"' },
  ];
  const entries = inventory(files);
  assert.deepEqual(entries.map(entry => [entry.message, entry.branches]), [
    ['a closure over an unknown function', 1],
    ['a kept constant without a cell layout', 2],
  ]);
  assert.match(renderInventory(entries), /\| packages\/pudu.*Value\.hs \| emitter \| 2 \|/);
});

test('records a refusal whose message the caller supplies', () => {
  const found = scan('refusal = nativeRefusal span construct', 'packages/pudu/v0.1/src/Pudu/Compiler/Lower/State.hs', 'lowering');
  assert.deepEqual(found.map(branch => branch.message), ['(a message supplied by the caller)']);
});

test('reads the coverage ledger areas, the comparison and the findings the page claims', () => {
  assert.deepEqual(ledgerAreas(ledger), ['Scalars', 'Collections']);
  const rows = comparison(page('| Site | Kind | Branches | Message |', [
    '| Family | Site | Coverage ledger area | Boundary |',
    '| --- | --- | --- | --- |',
    '| Values | ' + emitter + ' | Scalars | shape boundary |',
  ].join('\n')));
  assert.deepEqual(rows, [{ family: 'Values', site: emitter, area: 'Scalars', boundary: 'shape boundary' }]);
  const drawn = findings(page('| Site | Kind | Branches | Message |', [
    '| Family | Site | Coverage ledger area | Boundary |',
    '| --- | --- | --- | --- |',
    '| Values | ' + emitter + ' | Scalars | shape boundary |',
  ].join('\n')));
  assert.deepEqual(drawn, [
    { area: 'Scalars', families: '1', finding: 'one family' },
    { area: 'Collections', families: '1', finding: 'one family' },
  ]);
  assert.deepEqual([...familiesByArea(rows, ledgerAreas(ledger))], [['Scalars', 1], ['Collections', 0]]);
});

test('names every refusal that drift, an unclassified site and an unknown area', () => {
  const files = [
    { path: emitter, kind: 'emitter', text: 'x = refused "a kept constant without a cell layout"' },
    { path: lowering, kind: 'lowering', text: 'y = halt at "an array without a native element type" state' },
  ];
  const rows = [
    '| Family | Site | Coverage ledger area | Boundary |',
    '| --- | --- | --- | --- |',
    '| Values | ' + emitter + ' | Scalars | shape boundary |',
    '| Arrays | ' + lowering + ' | Collections | shape boundary |',
  ].join('\n');
  const good = page(renderInventory(inventory(files)), rows);
  const result = audit(files, good, ledger);
  assert.deepEqual(result.problems, []);

  const stale = audit(files, good.replace('a kept constant without a cell layout', 'a changed message'), ledger);
  assert.deepEqual(stale.problems, ['the recorded inventory does not match the refusal branches in the sources']);

  const extra = audit(files, good.replace('<!-- native-refusals:inventory:end -->',
    '| ' + emitter + ' | emitter | 1 | a branch that no longer exists |\n<!-- native-refusals:inventory:end -->'), ledger);
  assert.deepEqual(extra.problems, ['the recorded inventory does not match the refusal branches in the sources']);

  const unclassified = audit(files, good.replace('| Values | ' + emitter, '| Values | ' + lowering), ledger);
  assert.ok(unclassified.problems.includes('unclassified refusal site: ' + emitter));

  const staleSite = audit(files, good.replace('| Arrays | ' + lowering, '| Arrays | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Gone.hs'), ledger);
  assert.ok(staleSite.problems.includes('stale refusal site: packages/pudu/v0.1/src/Pudu/Compiler/Lower/Gone.hs'));

  const unknown = audit(files, good.replace('| Scalars |', '| Widgets |'), ledger);
  assert.ok(unknown.problems.includes('unknown coverage ledger area: Widgets (' + emitter + ')'));
});

test('checks the findings counts against the comparison table', () => {
  const files = [
    { path: emitter, kind: 'emitter', text: 'x = refused "a kept constant without a cell layout"' },
    { path: lowering, kind: 'lowering', text: 'y = halt at "an array without a native element type" state' },
  ];
  const rows = [
    '| Family | Site | Coverage ledger area | Boundary |',
    '| --- | --- | --- | --- |',
    '| Values | ' + emitter + ' | Scalars | shape boundary |',
    '| Arrays | ' + lowering + ' | Collections | shape boundary |',
  ].join('\n');
  const good = page(renderInventory(inventory(files)), rows);
  assert.deepEqual(audit(files, good, ledger).problems, []);

  const wrongCount = page(renderInventory(inventory(files)), rows, [
    '| Coverage area | Refusal families | Finding |',
    '| --- | --- | --- |',
    '| Scalars | 3 | one family |',
    '| Collections | 1 | one family |',
  ].join('\n'));
  assert.ok(audit(files, wrongCount, ledger).problems.includes(
    'the findings row for Scalars claims 3 refusal families, the comparison table carries 1'));

  const missing = page(renderInventory(inventory(files)), rows, [
    '| Coverage area | Refusal families | Finding |',
    '| --- | --- | --- |',
    '| Scalars | 1 | one family |',
  ].join('\n'));
  assert.ok(audit(files, missing, ledger).problems.includes('a coverage area has no findings row: Collections'));
});

test('CLI writes the inventory, checks it and refuses an unknown mode', async () => {
  const root = await mkdtemp(join(tmpdir(), 'pudu-refusals-'));
  try {
    await mkdir(join(root, 'scripts'), { recursive: true });
    await mkdir(join(root, 'packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame'), { recursive: true });
    await mkdir(join(root, 'packages/pudu/v0.1/src/Pudu/Compiler/Lower'), { recursive: true });
    await mkdir(join(root, 'packages/pudu/v0.1/src/Pudu/Compiler/Frame'), { recursive: true });
    await mkdir(join(root, 'packages/pudu/v0.1/src/Pudu/Compiler'), { recursive: true });
    await mkdir(join(root, 'wiki/architecture'), { recursive: true });
    const script = join(root, 'scripts/native-refusals.mjs');
    await copyFile(new URL('../scripts/native-refusals.mjs', import.meta.url), script);
    await writeFile(join(root, 'packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs'),
      'module Value where\n  refused "a kept constant without a cell layout"\n');
    await writeFile(join(root, 'packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs'),
      'module Array where\n  rule = halt at "an array without a native element type" state\n');
    await writeFile(join(root, 'packages/pudu/v0.1/src/Pudu/Compiler/Lower.hs'), 'module Lower where\n');
    await writeFile(join(root, 'packages/pudu/v0.1/src/Pudu/Compiler/Frame/Body.hs'),
      'module Body where\n  rule = fault (Just at) "a record literal without every declared field"\n');
    await writeFile(join(root, 'wiki/architecture/NATIVE-EMISSION.md'), ledger);
    await writeFile(join(root, 'wiki/architecture/NATIVE-REFUSALS.md'), page('PENDING', [
      '| Family | Site | Coverage ledger area | Boundary |',
      '| --- | --- | --- | --- |',
      '| Values | packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Value.hs | Scalars | shape boundary |',
      '| Arrays | packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs | Collections | shape boundary |',
      '| Frames | packages/pudu/v0.1/src/Pudu/Compiler/Frame/Body.hs | Collections | shape boundary |',
    ].join('\n'), [
      '| Coverage area | Refusal families | Finding |',
      '| --- | --- | --- |',
      '| Scalars | 1 | one family |',
      '| Collections | 2 | two families |',
    ].join('\n')));
    const run = mode => spawnSync(process.execPath, [script, mode], { cwd: tmpdir(), encoding: 'utf8' });
    assert.equal(run('--check').status, 1);
    assert.match(run('--check').stderr, /inventory does not match/);
    assert.equal(run('--write').status, 0);
    assert.equal(run('--check').status, 0);
    const written = await readFile(join(root, 'wiki/architecture/NATIVE-REFUSALS.md'), 'utf8');
    assert.match(written, /a kept constant without a cell layout/);
    assert.match(written, /a record literal without every declared field/);
    assert.equal(run('--write').status, 0);
    assert.equal(await readFile(join(root, 'wiki/architecture/NATIVE-REFUSALS.md'), 'utf8'), written);
    assert.match(run('--other').stderr, /Usage:/);
  } finally {
    await rm(root, { recursive: true, force: true });
  }
});
