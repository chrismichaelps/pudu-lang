---
type: module
path: "@root/test/Pudu/Backend/TryPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Try Programs]
---
# Backend Try Programs

Exports trySuccessPrograms (label, source, expected stdout) and
tryRefusalPrograms (label, source).

The case that uses `?` directly in the entry moved to `outputFailurePrograms` in [[Backend Output Programs]], because a failure returned from the entry is now a failing run with its error on standard error and status 1 (#1245).

Resolved Grill Log: chained `?` across functions with different success
types, `?` on Option with effects before and after it, `?` inside a loop and
inside operator and call arguments (showing what runs before the return), and
entries returning Result and Option that render the failure `?` returned. The
refusal is an overflow after a `?` passed, which reports at its own source.

## Grill Log

- **Q:** Why cover both successful and refusing try programs? **A:** A try must return the value on success and the refusal on failure, so both paths are pinned.
- **Q:** Why is each try given a label? **A:** A failing try is reported by label, so the failure points at one construct.

## Referenced by

[[Backend Module Programs]] · [[Backend Text Leak Tests]]
