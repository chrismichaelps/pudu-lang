---
type: module
path: "@root/test/docs-examples.py"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, docs, examples]
aliases: [Docs Examples Script]
---

# Docs Examples Script

## Purpose and interface

Checks that every Pudu example in the documentation and the playground is a complete program that compiles and runs as written.

The script:

- extracts each fenced `pudu` block from the documentation pages, and treats each playground example as its own program
- takes the module name from each program and writes it to a file named for that module
- compiles and runs each program through the compiler, with a concurrency option for parallel runs

An example that does not finish is a failure, not an exception to maintain. An example that listens for requests must ask for a flag first.

Usage: `docs-examples.py [--pudu <executable>] [--run] [--jobs N]`

## Grill Log

- **Q:** Why are playground examples held to the same rule as documentation blocks? **A:** A reader runs the playground example first, so it is the one most likely to be copied and run unchanged. Holding it to the same promise keeps the first thing a reader runs working.
- **Q:** Why is a hanging example a failure rather than skipped? **A:** A skip would let an example that never finishes stay in the documentation unnoticed, so the run treats a hang as a failed check.

## Referenced by

[[00-INDEX]]
