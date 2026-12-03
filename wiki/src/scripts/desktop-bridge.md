---
type: module
path: "@root/scripts/desktop-bridge.mjs"
fidelity: Active
aliases: [Desktop Bridge Generator]
tags: [module, tooling, desktop]
---
# Desktop Bridge Generator

Writes [[Std Desktop Bridge]] from [[Pudu JS Bridge]] and [[Pudu JS Bridge Declarations]], one
string per source line with backslashes, quotes, braces and tabs escaped; `--check` fails when the
committed module differs from what the sources produce.

## Invariants

- The generated Std/Desktop/Bridge.pudu is already in `pudu fmt` form, so the formatting gate and `--check` agree; a template change must keep the formatter's layout (continuation rows of a multi-line call are indented two levels).

## Grill Log

- **Q:** Format the generated module after writing it? **A:** No: the generator emits the formatted shape itself, so `--check` compares one canonical text and formatting the file can never make it stale. _Rejected:_ running the formatter as a post-step.

## Referenced by

[[Desktop Webview Gate]] · [[Desktop Webview CI]]
