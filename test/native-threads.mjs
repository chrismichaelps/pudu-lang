// Threads of a native program run at once and share values: the answers match
// the interpreter's, and a compiler that watches memory sees no race. Threads
// that wait for something else do not slow the ones that work.
import assert from 'node:assert/strict';
import {spawnSync} from 'node:child_process';
import {chmodSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {dirname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const RUNS = 5;
const PARALLEL = '#define PUDU_PARALLEL 1';
const WATCH = '-fsanitize=thread';
// Milliseconds; the crowd takes under one second when only the thread a message
// is for wakes, and over twenty when every waiting thread does.
const CROWD_LIMIT = 12000;

assert(process.argv[2], 'supply the compiler path');
const binary = resolve(process.argv[2]);
const required = process.argv.includes('--require-watch');
const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const env = {...process.env, PUDU_LIB: join(root, 'packages/pudu/v0.1/lib')};
const fixture = join(root, 'test-fixtures/native/SharedAcrossThreads.pudu');
const crowd = join(root, 'test-fixtures/native/ManyWaiting.pudu');
const work = mkdtempSync(join(tmpdir(), 'pudu-threads-'));

const run = (command, args, more = {}, timeout = 300000) => spawnSync(command, args, {env: {...env, ...more}, encoding: 'utf8', timeout});

const wrapper = (name, flags) => {
  const path = join(work, name);
  writeFileSync(path, `#!/bin/sh\nfor each in "$@"; do case "$each" in *.c) cp "$each" "${path}.kept.c";; esac; done\nexec cc -g ${flags} "$@"\n`);
  chmodSync(path, 0o755);
  return path;
};

const build = (source, name, flags = '') => {
  const compiler = wrapper(`${name}-cc`, flags);
  const built = run(binary, ['build', source, '--native', '-o', join(work, name)], {PUDU_CC: compiler});
  assert.equal(built.status, 0, built.stdout + built.stderr);
  return {program: join(work, name), source: readFileSync(`${compiler}.kept.c`, 'utf8')};
};

const written = (name, text) => {
  const path = join(work, `${name}.pudu`);
  writeFileSync(path, text);
  return path;
};

const STARTS = `  match spawnThread(fn() -> () => work()) {
    case Ok(handle) => { let _done = joinThread(handle) }
    case Err(_) => {}
  }
`;

const watchable = () => {
  const probe = join(work, 'probe.c');
  writeFileSync(probe, 'int main(void) { return 0; }\n');
  return run('cc', [WATCH, probe, '-o', join(work, 'probe')]).status === 0 && run(join(work, 'probe'), []).status === 0;
};

try {
  const expected = run(binary, ['run', fixture]);
  assert.equal(expected.status, 0, expected.stderr);

  const plain = build(fixture, 'shared');
  assert(plain.source.includes(PARALLEL), 'a program that starts threads runs them at once');
  for (let turn = 0; turn < RUNS; turn += 1) {
    const answer = run(plain.program, []);
    assert.equal(answer.status, 0, answer.stderr);
    assert.equal(answer.stdout, expected.stdout);
  }

  const alone = build(written('Alone', 'module Alone\nfn main() -> () { let _p = print("alone") }\n'), 'alone');
  assert(!alone.source.includes(PARALLEL), 'a program with one thread keeps plain counts');
  const foreign = build(written('Reaches', `module Reaches\nforeign "c" {\n  fn abs(value: Int32) -> Int32\n}\nfn work() -> () { let _r = unsafe(foreign) { abs(-1) } }\nfn main() -> () {\n${STARTS}}\n`), 'reaches');
  assert(!foreign.source.includes(PARALLEL), 'threads of a program with foreign code take turns');

  const crowdExpected = run(binary, ['run', crowd]);
  assert.equal(crowdExpected.status, 0, crowdExpected.stderr);
  // With foreign code in reach the same threads take turns.
  const turns = `${readFileSync(crowd, 'utf8')}\nforeign "c" {\n  fn abs(value: Int32) -> Int32\n}\n\nexport fn reaches() -> Int32 { unsafe(foreign) { abs(-1) } }\n`
    .replace('fn main() -> Int {', 'fn main() -> Int {\n  let _reached = reaches()');
  const together = build(crowd, 'crowd');
  assert(together.source.includes(PARALLEL), 'the waiting threads run at once');
  const inTurns = build(written('ManyWaiting', turns), 'crowd-turns');
  assert(!inTurns.source.includes(PARALLEL), 'the waiting threads take turns beside foreign code');
  for (const {program} of [together, inTurns]) {
    const answer = run(program, [], {}, CROWD_LIMIT);
    assert.equal(answer.error, undefined, `threads that wait slow the ones that work: over ${CROWD_LIMIT} ms`);
    assert.equal(answer.status, 0, answer.stderr);
    assert.equal(answer.stdout, crowdExpected.stdout);
  }

  const watched = watchable();
  assert(watched || !required, 'the C compiler cannot watch threads here');
  if (watched) {
    const {program} = build(fixture, 'watched', `${WATCH} -O1`);
    for (let turn = 0; turn < RUNS; turn += 1) {
      const answer = run(program, [], {TSAN_OPTIONS: 'halt_on_error=0 exitcode=66'});
      assert.equal(answer.status, 0, answer.stderr.slice(0, 8000));
      assert.equal(answer.stdout, expected.stdout);
    }
    const seen = run(build(crowd, 'crowd-watched', `${WATCH} -O1`).program, [], {TSAN_OPTIONS: 'halt_on_error=0 exitcode=66'});
    assert.equal(seen.status, 0, seen.stderr.slice(0, 8000));
    assert.equal(seen.stdout, crowdExpected.stdout);
  }
  console.log(`Native threads share values as the interpreter does (${watched ? 'no race seen' : 'races not watched: the C compiler cannot here'})`);
} finally {
  rmSync(work, {recursive: true, force: true});
}
