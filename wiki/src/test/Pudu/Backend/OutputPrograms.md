---
type: module
path: "@root/test/Pudu/Backend/OutputPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Output Programs]
---
# Backend Output Programs

Export outputSuccessPrograms (stdout with explicit answers),
outputStreamPrograms (stdout and stderr answers), outputFailurePrograms
(entries ending in `Err`: stdout keeps prior output, stderr carries the
rendered error, exit status 1), and outputRefusalPrograms
(accepted operations reporting runtime diagnostics). Exercise stored and
nested Result values, matches, propagation, arguments, loop breaks, returns,
equality, assignments and entry reporting. A named function returns a direct
output Result. Partial writes include Unicode and NUL.

## Resolved Grill Log

Success cases lock independent byte outputs in addition to differential
comparison. Runtime failures preserve prior output and exact source spans.
The same corpus participates in counted lifetime checks where outputs are
healthy. No unsupported refusal is treated as successful native coverage.

## Grill Log

- **Q:** Why are stdout and stderr checked separately? **A:** The two streams are written independently, so a message on the wrong stream must fail the check.
- **Q:** Why are output refusals a separate list? **A:** A write that fails must refuse, which is distinct from a write that completes.
- **Q:** Why does a trailing output Result now expect only the printed line, not an `Ok(())` line? **A:** A completed `Ok(())` carries nothing for the reader, so the entry-result cases expect `entry\n`, while an explicit output Result still prints its own text.
- **Q:** Why do failed entries move to stderr with exit status 1? **A:** An `Err` from `main` is a failure, so the failure cases expect the error on stderr and status 1, and `Ok(3)` still prints on stdout with status 0 (#1245).

## Referenced by

[[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[Native Output Results]]

A large Str entry crosses the builder buffer while preserving quotes, bytes
and ownership; healthy output is checked against an explicit 20000-character
answer and counted cleanup.
