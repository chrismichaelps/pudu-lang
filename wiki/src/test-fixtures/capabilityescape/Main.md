---
type: module
path: "@root/test-fixtures/capabilityescape/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, unsafe, capability]
aliases: [Capability Escape Main]
---

# Capability Escape Main

## Purpose and interface

Negative fixture for the unsafe capability requirement. It imports `Risky` and attempts three uses of its unsafe
functions outside an unsafe region: storing `Risky.stepped` in a variable and calling it, passing it to a parameter
of ordinary function type, and calling the blanket form `Risky.blanket`. The checker must refuse all three. The
expected result of the fixture is a refusal, not a value.

## Grill Log

- **Q:** Why does a stored or passed unsafe function still require a region? **A:** The requirement is part of the
  function's type, so it travels with the value and cannot be dropped by assigning it to a name.

## Referenced by

capabilityescape/Risky · capabilitytype/Main
