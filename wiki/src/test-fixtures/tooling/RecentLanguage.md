---
type: module
path: "@root/test-fixtures/tooling/RecentLanguage.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, tooling, syntax, language]
aliases: [Recent Language]
---

# Recent Language

## Purpose and interface

Fixture that exercises several recently added surface forms in one module. It has no `main`. Each
definition is checked for acceptance by the compiler.

The forms are an early `return` inside a `match` arm, a `let` with an `else` branch, the `?` propagation
operator on a `Result`, an `if let` and a `while let` over options, a set membership test with `in` against a
set literal, a module constant holding a map built with `mapOf`, and a trait over a higher-kinded parameter
`F[_]` with one implementation for `Option`.

`limitOf` reads a fixed mapping from the constant table rather than from a chain of comparisons.
`throughHigherKind` calls the trait method on `Some(7)` and adds the table entry for `high`.

## Grill Log

- **Q:** Why is the fixed mapping a module constant table? **A:** A lookup over a fixed set of keys is
  written as a constant map read by key, not as a chain of comparisons, so the mapping is data in one place.
- **Q:** Why does this module have no `main`? **A:** It is a compile-acceptance fixture for syntax. Its
  definitions are checked when the module is checked, and nothing runs it.

## Referenced by

[[Runtime Evaluation Spec]] · [[Pudu Grammar]]
