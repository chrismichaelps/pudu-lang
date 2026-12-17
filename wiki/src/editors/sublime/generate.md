---
type: module
path: "@root/editors/sublime/generate.js"
fidelity: Active
tags: [editor, sublime, grammar, generator]
aliases: [Sublime Grammar Generator]
---
# Sublime Grammar Generator

A Node script that writes `editors/sublime/Pudu.tmLanguage`, the property-list form Sublime Text
reads, from the VS Code grammar `editors/vscode/syntaxes/pudu.tmLanguage.json`. With `--check` it
compares the generated text with the committed file and exits non-zero when they differ.

## Purpose

Keep one grammar. Sublime Text and VS Code colour Pudu from the same rules, and a change to the
VS Code grammar reaches Sublime when the copy is regenerated.

## Interface

- Reads `SOURCE`, the JSON grammar, and writes `TARGET`, `Pudu.tmLanguage` beside the script.
- `render()` returns the full XML: the declaration, the Apple DTD, a `plist` root, and the
  converted document, ending in a newline.
- `plist(value, depth)` converts JSON to plist: arrays to `<array>`, objects to `<dict>` with
  `<key>` entries, booleans to `<true/>` and `<false/>`, numbers to `<integer>`, and everything else
  to `<string>`. Both `&`, `<`, and `>` are escaped.
- The top-level document is `{ fileTypes: ["pudu"], ...grammar }`, so `fileTypes` appears first
  and the grammar's own keys follow. A `$schema` key is dropped.

## Behaviour

- Without `--check` the file is written.
- With `--check` the current file is read, and a mismatch prints a message naming the regeneration
  command and exits with status 1. A missing target counts as a mismatch.

## Prohibited Paths

- Never hand-edit `Pudu.tmLanguage`. The next regeneration overwrites it, and the staleness test
  fails until the two match.
- Never drop `fileTypes` from the generated document. Sublime finds the language by that key.

## Grill Log

- **Q:** Why generate the Sublime grammar instead of maintaining a second copy? **A:** A second
  grammar drifts. Generating it from the VS Code grammar means one set of rules is edited, and the
  Sublime file follows it.
- **Q:** Why a `--check` mode rather than regenerating in the test? **A:** The check leaves the
  committed file untouched and fails with the command that fixes it, so a stale copy is reported
  and not silently rewritten during a test run.

## Referenced by

[[Sublime Grammar]] · [[Grammar Copies Test]] · [[VS Code Grammar]] · [[src/_MOC]]
