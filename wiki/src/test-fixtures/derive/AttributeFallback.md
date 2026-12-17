---
type: module
path: "@root/test-fixtures/derive/AttributeFallback.pudu"
fidelity: Active
aliases: [Attribute Fallback Fixture]
tags: [module, test, derive]
---
# Attribute Fallback Fixture

The module declares `min(Float)`, `max(Float)` and `label(Str)` before the derive reads them. A record derive reads `@min`, `@max` and `@label` through `attributeOr` with a negated-literal
fallback, an arithmetic fallback and a name fallback, for one field that has every attribute and
one that has none. The program answers the folded values and must compile with no diagnostics:
an effect-free fallback the attribute replaces leaves no unused statement for W3004.

## Grill Log

- **Q:** Why read attributes through attributeOr with fallbacks? **A:** A field without an attribute takes its fallback, so one derive covers both a field that has every attribute and a field that has none.
- **Q:** Why must the program compile with no diagnostics? **A:** An effect-free fallback that the attribute replaces would leave an unused statement, which W3004 reports. The replacement leaves none.

## Referenced by

[[Derive Library Spec]] · [[Derive Record Residualizer]]
