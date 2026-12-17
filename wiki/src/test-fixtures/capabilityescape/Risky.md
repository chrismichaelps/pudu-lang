---
type: module
path: "@root/test-fixtures/capabilityescape/Risky.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, unsafe, capability]
aliases: [Capability Escape Risky]
---

# Capability Escape Risky

## Purpose and interface

Defines two exported unsafe functions. `stepped` is declared `unsafe(raw)` and adds one. `blanket` is declared with
the blanket `unsafe` form and adds two. Neither body does anything unsafe; the marking exists so callers must open
a region. Used as the subject of the capability escape checks in `Main`.

## Grill Log

- **Q:** Why declare both the named and the blanket form? **A:** The blanket form names no capability, and it must
  carry the same requirement as the named form or it becomes the easiest way to lose the requirement.

## Referenced by

capabilityescape/Main · capabilitytype/Risky
