---
type: module
path: "@root/test-fixtures/stdlib/UsesVariantScope.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, pattern, scope, variant]
aliases: [Uses Variant Scope]
---

# Uses Variant Scope

## Purpose and interface

Fixture for variant resolution in patterns. Two modules each declare a variant named `Text`. This module
selects [[Std Html]]'s `Text` unqualified and imports [[Std Json]] only qualified. Its exported `main`
returns the number of held assertions.

A bare `Text` pattern must match the variant this module selected, and a qualified `Json.Text` pattern
must match the JSON variant. The fixture also checks that rendering shows which type each value is, that
the other selected variants of the same type (`Fragment`, `Trusted`, `Element`) still match unqualified,
that wired-in `Some`, `None`, `Ok`, and `Err` still match without an import, and that a generic sum keeps
its type argument through a pattern.

## Grill Log

- **Q:** Why must a pattern resolve through the module's own scope? **A:** Reading a bare name against a
  table of every loaded module's variants made the result depend on which module happened to load last,
  which is not a property of this module.
- **Q:** Does narrowing bare-name resolution drop wired-in variants? **A:** It must not. The `Some`, `Ok`,
  and `Err` checks confirm that names never imported still match.

## Referenced by

[[Std Html]] · [[Std Json]] · [[Runtime Evaluation Spec]]
