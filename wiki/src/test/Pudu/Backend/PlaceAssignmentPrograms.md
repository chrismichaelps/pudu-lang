---
type: module
path: "@root/test/Pudu/Backend/PlaceAssignmentPrograms.hs"
fidelity: Active
aliases: [Backend Place Assignment Programs]
---
# Backend Place Assignment Programs

Export placeAssignmentSuccessPrograms and placeAssignmentRefusalPrograms.
Successes assign fields, elements and nested elements, keep the old array
for another binding, mix field and element steps, and replace owned text
elements 300 times, including an element assigned from itself. Refusals
cover a negative index (E7004 at the root name) and an outer index out of
range after the indices and the value ran.

## Resolved Grill Log

Expectations come from the tree interpreter and are rechecked against the
compiled evaluator; healthy programs also run under counted allocation, and
ASan covers the self-assignment that retains before it releases.

## Dependencies and consumers

[[Backend Output Callable Programs]] · [[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[Pudu Test Cabal Manifest]]

## Grill Log

- **Q:** Why assign nested elements and keep the old array? **A:** An assignment into a nested place must not disturb the array it was copied from, so the old value is checked.
- **Q:** Why are assignment refusals kept? **A:** An assignment to an invalid place must refuse rather than write, so both outcomes are pinned.

## Referenced by

[[Native Place Assignment]] · [[src/Pudu/Backend/_MOC]]
