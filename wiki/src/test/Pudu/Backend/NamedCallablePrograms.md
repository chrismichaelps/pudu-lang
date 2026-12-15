---
type: module
path: "@root/test/Pudu/Backend/NamedCallablePrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Named Callable Programs]
---
# Backend Named Callable Programs

Export namedCallableSuccessPrograms as named source/output triples and
namedCallableRefusalPrograms as source pairs. Existing conformance and counted
allocation harnesses own execution. The full owned-value corpus includes the
success list as well as its dedicated focused property.

## Resolved Grill Log

Use the shared callDepthLimit for boundary recursion through named values,
repeat the accepted call to verify depth restoration, and compare the first
excessive call's exact diagnostic span. Include zero/multiple/owned arguments,
mixed lambda/named values, rendering, equality and owned returns. Every success
has an independent stdout answer and exits zero. No oracle adjustment.

## Grill Log

- **Q:** Why are named callables given source and output as a triple? **A:** Each named callable has its own expected output, so the source, label and output stay together.
- **Q:** Why are counted conformance programs included? **A:** The counted run checks the number of allocations, so a callable that allocates more than expected fails.

## Referenced by

[[Native Named Callable Dispatch]] · [[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[src/Pudu/Backend/_MOC]]
