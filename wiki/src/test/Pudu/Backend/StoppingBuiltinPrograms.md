---
type: module
path: "@root/test/Pudu/Backend/StoppingBuiltinPrograms.hs"
fidelity: Active
aliases: [Backend Stopping Builtin Programs]
---
# Backend Stopping Builtin Programs

Export stoppingBuiltinSuccessPrograms (explicit stdout/stderr) and
stoppingBuiltinRefusalPrograms (runtime failures compared with the
interpreter). The healthy program renders and compares panic and
convertInteger values, stores panic in a record and returns it from a
function. Refusals cover panic after partial output inside a generic function
and a loop, multi-line and empty messages, non-text and missing arguments,
panic through a captured record field and a returned
value, and untyped convertInteger directly and through a value after its
argument prints.

## Resolved Grill Log

Expectations come from the tree interpreter and are rechecked against the
compiled evaluator on every run. 

## Dependencies and consumers

[[Backend Output Callable Programs]] · [[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[Pudu Test Cabal Manifest]]

## Grill Log

- **Q:** Why compare runtime failures with the interpreter? **A:** A stopping builtin must fail the same way in both evaluators, so the failure text is compared with the interpreter's.
- **Q:** Why are explicit stdout and stderr given? **A:** A stopping builtin writes its output before it stops, so the output up to the stop is part of the expected answer.

## Referenced by

[[Native Stopping Builtins]] · [[src/Pudu/Backend/_MOC]]
