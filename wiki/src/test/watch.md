---
type: module
path: "@root/test/watch.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, watch, runtime]
aliases: [Watch Script]
---

# Watch Script

## Purpose and interface

Checks the watch mode of the run command, which starts a program again when its sources, or anything under an `--also` path, change. Usage: `node test/watch.mjs <path-to-pudu>`.

The script creates a temporary project with a source file and a content file, starts the program in watch mode, and edits the files. The program reads two environment values that the watcher supplies:

- the start count, which identifies which start this is
- the list of changed paths from the previous change

The script checks that a restart happens for a change under a watched path and that the restarted program is told what changed.

## Grill Log

- **Q:** Why does the program report its start and changed paths instead of the script reading output? **A:** Each restart must identify itself, so the script can tell a restart from the first start and confirm which path triggered it.
- **Q:** Why is a relative compiler path resolved before the program runs? **A:** The program runs in its own temporary directory, so a relative path would resolve against the wrong location.

## Referenced by

[[00-INDEX]]
