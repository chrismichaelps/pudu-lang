---
type: module
path: "@root/test-fixtures/language/Captures.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, closures]
aliases: [Captures]
---

# Captures

## Purpose and interface

Executable fixture for what a function literal can reach after it leaves the scope where it was
written. Five literals are returned from helper functions. They reach a module constant, a module
function, an imported alias, a wired-in builtin, a name handed to them, the nearer of two shadowed
bindings, an outer literal's argument, a sequence walked through the iteration protocol, and a sum
matched inside the literal. `main` adds each literal's answer and one nested answer into a single
total.

## Grill Log

- **Q:** Does narrowing the environment a literal keeps drop a name it still needs? **A:** The
  fixture is built so that every route a literal takes to a name is used, including protocol methods
  found from the held value. A dropped name would change the total, so the file is written to catch
  that case.

## Referenced by

[[architecture/SEMANTICS]]
