---
type: module
path: "@root/website/playground/examples/01-hello.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Hello]
---

# Playground Example Hello

## Purpose and interface

The first playground example: a module, an import of `Std.Io`, a constant, a function taking a
`Str` and returning one, and a `main` whose `Int` result is the exit status. It writes one greeting
per name in an array literal and returns `0`.

## Grill Log

- **Q:** Why does each write bind its result to a `_`-prefixed name? **A:** The writes are
  effects whose result is not used; the prefix keeps the example free of unused-binding warnings
  while showing the statement form.

## Referenced by

website/playground/examples/02-functions
