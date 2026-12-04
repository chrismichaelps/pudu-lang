---
type: module
path: "@root/test-fixtures/lint/SecretLiteral.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/pudu]]"
tags: [module, test, lint, fixture]
aliases: [Secret Literal Lint Fixture]
---

# Secret Literal Lint Fixture

## Purpose and contract

Provide one valid typed Pudu module with three secret-shaped bindings written as string literals
(`API_KEY`, `csrfToken`, `signingKey`) and three that must not be flagged: `PROFILE_KEY` (a lookup
key with no credential qualifier), `key` (a bare `key` with no qualifier) and `password` (an empty
placeholder under the length floor). The live gate in [[Live Lint Gate]] requires exactly three
`W7102` findings, each with rule `secret-literal` and no fix.

## Grill Log

- **Q:** Use a fixture with only positive cases? **A:** No. _Rationale:_ the negative bindings
  pin the qualifier list and the length floor. Without them, a rule that flags every `key` would
  pass.

## Referenced by

[[Pudu Lint Security]] · [[Pudu Lint]] · [[Live Lint Gate]] · [[Repository Gates]]
