---
type: module
path: "@root/editors/vscode/test/grammar-copies.test.js"
fidelity: Active
tags: [editor, vscode, sublime, grammar, test]
aliases: [Grammar Copies Test]
---
# Grammar Copies Test

A test in the VS Code extension's test folder that fails when the Sublime Text grammar is stale.
It runs the [[Sublime Grammar Generator]] in check mode through `spawnSync` with the Node
executable and asserts that the exit status is zero, printing the script's stderr on failure. It
uses the Node built-in runner, so `npm test` in `editors/vscode` picks it up with the other tests.

## Purpose

Make a changed VS Code grammar fail the test suite until the Sublime copy is regenerated, so the
two editors never colour Pudu differently by accident.

## Interface

- One test: "the Sublime Text grammar matches the VS Code grammar".
- The script path is `editors/sublime/generate.js`, resolved from the test's own directory.
- Assertion: `run.status` equals `0`, with `run.stderr` as the message.

## Behaviour

- The test spawns a child process, so the generator's file reads and its exit code are the real
  ones, not a copy of its logic.
- Output is encoded as UTF-8 so the message is readable in the test report.

## Prohibited Paths

- Never update `Pudu.tmLanguage` to make this pass without regenerating it. The test is there to
  show the copy is stale, and regeneration is the only fix.
- Never skip the test when the file is missing. A missing copy is a failure of the same kind.

## Grill Log

- **Q:** Why check through a child process rather than comparing strings in the test? **A:** The
  generator is the single definition of the output, and running it means the test cannot disagree
  with the generator's own rules.
- **Q:** Why `node:test` and not a separate runner? **A:** The extension already uses `node --test`
  for its other tests, so this adds no dependency and runs in the same `npm test` step.

## Referenced by

[[Sublime Grammar Generator]] · [[Sublime Grammar]] · [[VS Code Grammar]] · [[src/_MOC]]
