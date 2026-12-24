---
type: module
path: "@root/website/playground/sandbox.sh"
fidelity: Active
tags: [website, playground, security]
aliases: [website playground sandbox]
---
# Playground Sandbox

Runs one program, formatting, or language-server session. The actions are `run`, `fmt`, `lsp`, and `run-native`; `run` compiles and runs the program with the words after `--` as its arguments, `fmt` writes the formatted program to standard output, `lsp` starts the language server for the runner to ask one question of, and `run-native` builds and runs a native binary, which the script accepts only under `bwrap`. Every interpreted run is `pudu run --confined`. Isolation `bwrap` adds namespaces, a read-only system, and a private `/tmp`; `confined` (a serverless function) and `none` (a developer machine) give an emptied environment and resource limits with the runtime's confinement. Exit 125 means isolation was refused.

Resolved Grill Log: the runtime's confinement is kept even under bubblewrap, so a sandbox misconfiguration never widens what a program may do.

## Grill Log

- **Q:** Can bubblewrap isolation widen what a program may do? **A:** No; the runtime's own confinement is kept even under bubblewrap, so a misconfigured sandbox cannot widen it.
- **Q:** Where do a program's arguments go on the command line? **A:** After `--`, so the script's own options and the reader's words never mix; only `run` passes them on.
- **Q:** Which isolation modes exist? **A:** bwrap, confined for a serverless function, and none for a developer machine.

## Referenced by

[[website Site]]
