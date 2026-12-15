---
type: module
path: "@root/website/playground/examples/13-compile-time.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Compile Time]
---

# Playground Example Compile Time

## Purpose and interface

Shows compile-time evaluation and macros. Two `comptime fn` definitions compute `BUFFER_SIZE`
and `SQUARES` while compiling, so `main` starts with those constants already known. Four macros
are defined: `twice` and `squared` take an `expr`, `swap` takes two `ident` arguments and rebinds
them, and `announced` takes a `block` and wraps it in start-of-run output.

## Grill Log

- **Q:** Why does `squared!(1 + 2)` give 9 rather than 5? **A:** An `expr` argument is passed as one
  expression, so the macro multiplies the whole sum; the example's comment states this directly.
- **Q:** Why does the `held` in `main` survive `swap!` and `squared!`? **A:** Names a macro
  introduces are its own, so the `held` bound inside those macro bodies does not shadow the caller's
  `held`.

## Referenced by

website/playground/examples/12-generics · website/playground/examples/14-testing
