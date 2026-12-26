---
type: module
path: "@root/editors/sublime/Pudu.tmLanguage"
fidelity: Active
tags: [editor, sublime, grammar, generated]
aliases: [Sublime Grammar]
---
# Sublime Grammar

The Sublime Text syntax definition for Pudu, a property-list file generated from the VS Code
TextMate grammar by [[Sublime Grammar Generator]]. It has the same scope name, `source.pudu`,
and the same pattern repositories as the VS Code grammar, so Sublime colours code with the rules
that VS Code uses. The file is not edited by hand.

## Purpose

Colour Pudu in Sublime Text 4 with the grammar the VS Code extension uses, without a second rule
set to maintain.

## Interface

- Top-level keys: `fileTypes` (`pudu`), `name` (`Pudu`), `scopeName` (`source.pudu`), `patterns`,
  and `repository`.
- `patterns` includes the repositories in order: `comments`, `strings`, `numbers`, `derives`,
  `attributes`, `declarations`, and the remaining rules of the VS Code grammar.
- The file is 555 lines of tab-indented plist, and its structure follows the JSON source exactly.

## Behaviour

- Sublime Text selects the grammar by `fileTypes` and applies the patterns to the buffer.
- The scope names in the rules are the same scope names used by the VS Code theme, so a colour
  scheme written for TextMate scopes applies to both.
- A compound assignment operator is one token scoped `keyword.operator.assignment.compound.pudu`,
  matched before the single operators, as in the VS Code grammar.

## Prohibited Paths

- Never edit this file directly. A change belongs in `editors/vscode/syntaxes/pudu.tmLanguage.json`,
  followed by `node editors/sublime/generate.js`.
- Never commit a copy that is older than the VS Code grammar. The staleness test in
  [[Grammar Copies Test]] fails on such a copy.

## Grill Log

- **Q:** Why is this grammar a generated copy rather than a standalone Sublime file? **A:** The
  VS Code grammar is the maintained source. Two hand-kept files would disagree the first time one
  rule changed, so Sublime receives the same rules by generation.
- **Q:** Why does the file keep the VS Code key order? **A:** The generator writes keys in source
  order, so a diff of the generated file reads like the diff of the JSON it came from.

## Referenced by

[[Sublime Grammar Generator]] · [[Grammar Copies Test]] · [[Sublime Comments]] · [[VS Code Grammar]] · [[src/_MOC]]
