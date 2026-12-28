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

Added in the video lessons work: the check also reads the fenced Pudu blocks in `website/lessons/`, and reports each one as `lessons/<file>`, so a lesson's example must compile and run like a documentation example.

## Purpose and interface

Checks that every Pudu example in the documentation and the playground is a complete program that compiles and runs as written.

The script:

- extracts each fenced `pudu` block from the documentation pages, and treats each playground example as its own program
- pairs each documentation block with the fenced `output` block that directly follows it; blank lines between the two are allowed
- records every example as a tuple of chapter, index, module name, source and expected output, where playground programs have no expected output
- takes the module name from each program and writes it to a file named for that module
- compiles and runs each program through the compiler, with a concurrency option for parallel runs
- with `--run`, compares the standard output of each example that has an `output` block with that block exactly, ignoring trailing newlines

When the printed text differs from the promised text, the example fails with `printed output differs` and the report shows both the promised and the printed text. An example without an `output` block is checked and run, but its output is not compared.

A module without a `main` is checked, and counts as run when an example of the same chapter with a `main` imports it. One that nobody imports is run by itself and fails, so an example cannot escape the check by leaving `main` out.

A suite that ends in `Test.report` is run with `pudu test`, which reads that answer. One that prints its report and ends in `Test.status` is run as a program, and its output is compared like any other.

An example that does not finish is a failure, not an exception to maintain. An example that listens for requests must ask for a flag first.

Usage: `docs-examples.py [--pudu <executable>] [--run] [--jobs N]`

## Grill Log

- **Q:** Why are playground examples held to the same rule as documentation blocks? **A:** A reader runs the playground example first, so it is the one most likely to be copied and run unchanged. Holding it to the same promise keeps the first thing a reader runs working.
- **Q:** Why is a hanging example a failure rather than skipped? **A:** A skip would let an example that never finishes stay in the documentation unnoticed, so the run treats a hang as a failed check.
- **Q:** Why is the promised output checked, not only compilation and exit status? **A:** A documentation example that compiles but prints something other than what the page shows misleads the reader as much as one that does not compile. The reader copies the code and compares the result with the page, so the page's promise is part of the example and the run enforces it.
- **Q:** Why accept a module that has no `main`? **A:** A lesson about modules shows a file other files import, and a `main` added only for the check would teach the wrong shape. The importer lays the module beside itself and runs it, so its code is still executed.
- **Q:** Why does the last call decide the command, and not the import of `Std.Test`? **A:** A lesson shows its report to the reader and answers a status, which `pudu test` reads as a suite that checked nothing.

## Referenced by

[[00-INDEX]]
