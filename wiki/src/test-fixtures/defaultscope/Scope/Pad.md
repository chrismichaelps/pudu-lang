---
type: module
path: "@root/test-fixtures/defaultscope/Scope/Pad.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, default, scope]
aliases: [Default Scope Pad]
---

# Default Scope Pad

## Purpose and interface

Declares a private constant `FILL` of `"."` and the exported function `pad(text: Str, fill: Str = FILL)`, which
returns `text + fill`. The default value names this module's constant, which the caller's fixture must not shadow.

## Grill Log

- **Q:** Why is the default a named constant and not a literal? **A:** It makes the default refer to a binding that
  a caller could also declare, which is the case the fixture exists to test.

## Referenced by

defaultscope/Main
