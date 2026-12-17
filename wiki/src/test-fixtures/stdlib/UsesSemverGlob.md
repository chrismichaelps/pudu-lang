---
type: module
path: "@root/test-fixtures/stdlib/UsesSemverGlob.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Semver Glob]
---

# Uses Semver Glob

## Purpose and interface

Executable fixture for the UsesSemverGlob surface of the standard library.

Imports:

- `import Std.Glob as Glob`
- `import Std.Option as Option`
- `import Std.Result as Result`
- `import Std.Semver as Semver`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. The three numbers are read as numbers

## Referenced by

[[Std Glob]] · [[Std Option]] · [[Std Result]] · [[Std Semver]]
