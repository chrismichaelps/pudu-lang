---
type: module
path: "@root/test/Pudu/Backend/ExpressionBodyPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Expression Body Programs]
---
# Backend Expression Body Programs

Export expressionBodySuccessPrograms as named complete-source/explicit-output
triples and expressionBodyRefusalPrograms as named runtime-failure sources.
Native and counted-allocation harnesses use these same cases.

## Resolved Grill Log

Cover expression entries, scalar and owned helper results, calls through
values, generic copies, methods/trait defaults, argument effects, `return`
and `?` inside expression blocks, direct/mutual recursion, and exact runtime
failure spans. Depth probes derive from the language callDepthLimit. Successful
cleanup cases exit zero. No generated C or oracle adjustment occurs here.

## Grill Log

- **Q:** Why are expression bodies given complete sources? **A:** Each body is compiled as a whole program, so the expected output belongs to a runnable program.
- **Q:** What does an expression entry ending in `Ok(())` print? **A:** Only the line the body prints, here `entry`. A unit success reports nothing more, so the case expects exactly `entry\n` with status 0 (#1245).
- **Q:** Why are refusals named sources? **A:** A runtime failure is reported by its name, so a refusal can be traced to one body.

## Referenced by

[[Native Expression Bodies]] · [[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[src/Pudu/Backend/_MOC]]
