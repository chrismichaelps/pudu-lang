---
type: module
path: "@root/test/api-check.mjs"
fidelity: Active
subsystem: "[[Tooling]]"
tags: [test, api, lifecycle, compatibility, gate]
aliases: [API Check Gate]
---

# API Check Gate

## Purpose and interface

Runs a supplied built Pudu executable with `api check` against a committed baseline index and a fixture module, and requires the exact report and the failing exit status that a breaking verdict produces. It is the gate for [[Lifecycle Compat]] and for the `apiCheck` rendering in [[Cli Api]], reached through the route in [[Pudu CLI]]. Usage: `node test/api-check.mjs <pudu-executable>`. Without the executable argument it prints the usage line and exits 2. On success it prints one JSON line naming the verdict and the finding count, which is `{"verdict":"breaking","findings":5}`.

The inputs are fixed paths under `test-fixtures/lifecycle/compat/`: `baseline.json` is the schema-2 index the release promised, and `Shapes.pudu` is the current module whose index is compared against it.

## Algorithm and invariants

1. Spawn the executable with `api check --baseline test-fixtures/lifecycle/compat/baseline.json test-fixtures/lifecycle/compat/Shapes.pudu`.
2. Require exit status 1. A breaking verdict exits with failure, and any other status fails the gate.
3. Split standard output on newlines after trimming it, and require exactly these six lines in order:

| Line | Meaning |
|---|---|
| `breaking	Shapes.area	signature changed` | the signature of `area` differs from the baseline |
| `minor	Shapes.circle	stabilized` | `circle` was unstable in the baseline and is stabilized now |
| `breaking	Shapes.diagonal	removed` | a stable export of the baseline is absent now |
| `minor	Shapes.perimeter	deprecated` | `perimeter` gained a `deprecated` field |
| `minor	Shapes.volume	added` | `volume` is new |
| `verdict	breaking` | the highest class of the five findings |

Invariants: the expected lines are the ones the fixture pair was written to produce, so each row exercises one rule of [[Lifecycle Compat]]. The fixture has no `since` rewrite, so the since-rewritten path is not exercised by this gate; no fixture pair covers it yet. The gate does not regenerate `baseline.json`. A change to the expected lines is made only after the semantic delta of the change is inspected.

## Failure behavior

A missing executable argument exits 2 before any process starts. An exit status other than 1 fails the first assertion, and the message includes the executable's standard error. A report that differs in any line from the expected list fails the second assertion. A missing baseline or fixture makes the command fail with a non-1 status or an empty report, so it fails the gate through one of those assertions.

## Grill Log

- **Q:** Why assert the exact lines rather than only the verdict? **A:** The verdict alone would pass if a rule stopped firing while another still raised a breaking class. Each line names one path and one rule, so a missing or reclassified finding changes the list and the gate names it.
- **Q:** Why does the fixture use a stabilization and a deprecation rather than a rewritten `since`? **A:** A rewritten `since` raises the verdict to `since-rewritten`, which would replace the breaking verdict this gate pins. The fixture keeps the breaking verdict so this gate checks the classification table. A fixture pair for the since rewrite is pending.

## Referenced by

[[Repository Gates]] · [[test/gates]] · [[Lifecycle Compat]] · [[Cli Api]] · [[test/api-since]]
