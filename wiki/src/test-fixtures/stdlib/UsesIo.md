---
type: module
path: "@root/test-fixtures/stdlib/UsesIo.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, files]
aliases: [Uses Io]
---

# Uses Io

## Purpose and interface

Checks the input-output module on a scratch directory created for the run inside the machine's temporary directory. The scratch directory is removed at the end.

## Grill Log

- **Q:** Where do the files go? **A:** Into a directory made for this run, so the source tree is not written to and concurrent runs do not collide.

## Referenced by

[[00-INDEX]]
