---
type: module
path: "@root/test/Pudu/Type/CheckSpec.hs"
fidelity: Active
tags: [module, test]
aliases: [Type Test Coordinator]
---

# Type Test Coordinator

## Purpose and interface

Register primitive, pattern, control-flow, generic, trait, system, and bitwise operator checker properties. The exported property list is consumed by `test/Main.hs`.

The constructor-namespace regression compiles complete module graphs with Std.Json and
same-named local variants, preserving imported nominal identity and instantiated payloads.

## Algorithm and invariants

Register [[Type Check Derive Spec]] contract, source, scoped-bound and substitution
properties beside the existing definition-checking fixtures.

Import each selected focused test explicitly and expose a stable descriptive label. Every
registered property executes through the same structured diagnostic or evaluator test harness;
adding a helper to an unused secondary property list is insufficient registration.

## Negative logic

No implementation semantics or broad exception suppression belong in the coordinator.

## Grill Log

- **Q:** Trust an unused per-file property list? **A:** No; the executable runner consumes this
  coordinator, so each new regression must be listed here. _Rejected:_ silently skipped tests.
- **Q:** Where does the bitwise operator property register? **A:** Beside the system properties, in this coordinator, as the `bitwiseProperties` list from [[Type Check Bitwise Spec]]. _Rationale:_ the same executable runner consumes it, so a property outside this list would never run. _Rejected:_ a separate runner for operator properties.

## Referenced by

[[src/Pudu/_MOC]] · [[Type Check Pattern Spec]]

Resolved Grill Log (#542): register testAlternativeBindings explicitly in the
typeProperties coordinator; exporting a leaf property list alone does not
make Main execute it. The targeted run must contain its actual test label.
