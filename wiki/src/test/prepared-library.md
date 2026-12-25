---
type: module
path: "@root/test/prepared-library.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, prepare, cache, runtime]
aliases: [Prepared Library Script]
---

# Prepared Library Script

## Purpose and interface

Checks the prepare command, which stores the compiled products of a library beside the library so that a program run there afterwards compiles only itself. Usage: `node test/prepared-library.mjs <path-to-pudu>`.

The script copies a small part of the library into a temporary directory, runs a program that imports from it, and counts the products the first run stores. It then runs `pudu prepare` on the library, runs the program again, and requires the second run to store far fewer products. The script also checks these cases:

- a program prepared on its own stores no products when it runs
- a run with no usable cache directory still prints the program's output
- a library module edited after preparation is compiled from its source
- a damaged pack file is ignored and the program still runs
- a missing program and an unknown option are refused with a failure status

## Grill Log

- **Q:** Why does the test copy a small part of the library instead of all of it? **A:** Preparing the whole library takes long, and the test checks the behaviour of preparation, not its scale. The copied modules are the ones the test program needs.
- **Q:** Why does the test count stored products instead of measuring time? **A:** The count does not depend on the machine, so the result is the same on a slow runner and a fast one. A timing threshold would fail for reasons unrelated to the change.
- **Q:** Why are file permissions compared? **A:** The library is read by other users than the one who prepared it. A pack that a reader cannot open would leave the prepared library silently unused for them, so the check requires the pack to carry the same permissions as a file the preparing user creates.

## Referenced by

[[00-INDEX]]
