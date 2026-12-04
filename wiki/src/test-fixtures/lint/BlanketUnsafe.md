---
type: module
path: "@root/test-fixtures/lint/BlanketUnsafe.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/pudu]]"
tags: [module, test, lint, fixture]
aliases: [Blanket Unsafe Lint Fixture]
---

# Blanket Unsafe Lint Fixture

## Purpose and contract

Provide one valid typed Pudu module with two grants that name no capability: an `unsafe fn`
(`blanket`) and an `unsafe { }` block inside `wide`. It also holds two grants that name a
capability and must not be flagged: `unsafe(raw) fn` (`stepped`) and `unsafe(raw) { }` inside
`named`. The live gate in [[Live Lint Gate]] requires exactly two `W7103` findings, each with rule
`blanket-unsafe` and no fix.

## Grill Log

- **Q:** Flag every `unsafe` form? **A:** No. _Rationale:_ the rule targets a grant that says
  nothing about what it needs. A named capability is the statement the rule wants, so flagging it
  would penalize the correct form.

## Referenced by

[[Pudu Lint Security]] · [[Pudu Lint]] · [[Live Lint Gate]] · [[Repository Gates]]
