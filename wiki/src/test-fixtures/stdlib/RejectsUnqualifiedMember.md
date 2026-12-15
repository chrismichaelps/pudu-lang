---
type: module
path: "@root/test-fixtures/stdlib/RejectsUnqualifiedMember.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, rejection, diagnostics]
aliases: [Rejects Unqualified Member]
grammar: "[[grammar/pudu]]"
---

# Rejects Unqualified Member

## Purpose and interface

Diagnostic fixture for a prelude binding reached through a module. It imports `Std.Io` as `Io` and calls `Io.writeFile(path, "x")` in the function `wrong`. The file comment states that `writeFile` is a prelude binding every program can call, not an export of `Std.Io`, and that the help must not suggest the method form `value.writeFile()`, which does not exist.

## Grill Log

- **Q:** Why must the help not suggest a method call on the value? **A:** The file comment says the method form does not exist for this name, so suggesting it would send the programmer to another wrong fix. The prelude binding is the form that is valid.

## Referenced by

[[00-INDEX]]
