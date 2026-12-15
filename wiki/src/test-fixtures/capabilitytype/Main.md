---
type: module
path: "@root/test-fixtures/capabilitytype/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, unsafe, capability]
aliases: [Capability Type Main]
---

# Capability Type Main

## Purpose and interface

Executable fixture for unsafe function types. `applied` takes a function of type `unsafe(raw) fn(Int) -> Int` and
calls it twice inside its own `unsafe(raw)` region. `appliedBlanket` takes an `unsafe fn` and calls it inside an
`unsafe` region. `main` calls the stored function in a region, then both wrappers, and returns 1 when every check
holds and 0 otherwise. Its callers need no region because the wrappers hold the assumption.

## Grill Log

- **Q:** Why do the wrappers open their own region? **A:** So the assumption stays in one small place and callers
  of the wrappers need no capability, which the file's header describes as the usable form of an unsafe boundary.

## Referenced by

capabilitytype/Risky · capabilityescape/Main
