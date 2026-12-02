---
type: module
path: "@root/test/Pudu/Doc/LifecycleSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, documentation, lifecycle]
aliases: [Doc Lifecycle Spec]
---

# Doc Lifecycle Spec

## Purpose and interface

Exports `testDocLifecycle`, one property registered in [[Documentation Spec]]. It compiles the
checked fixture `test-fixtures/lifecycle/Inherited.pudu` once and checks that the effective lifecycle
of each entry reaches every consumer: the documentation entry, its JSON encoding, the hover text and
the completion item.

## Governance and algorithm

The property selects the entries named `surface` and `area` from the program's documentation index.
It asserts five things about them:

| Assertion | Consumer |
|---|---|
| `surface` carries the deprecation note `area is width times height` | [[Doc Index]] (`docLifecycle`) |
| its encoding contains a `lifecycle` object beginning `{"since":"0.1.2"` | [[Doc Json]] |
| its hover contains `deprecated in 0.1.4: area is width times height · use Inherited.area` | [[Lsp Feature]] |
| its completion item has `tags` equal to `[1]` | [[Lsp Feature]] |
| the current `area` completion item has `tags` equal to `[]` | [[Lsp Feature]] |

The fixture is compiled through the ordinary program path, so the lifecycle table is built the same
way the CLI builds it. If either name is missing or appears more than once, the property fails and
reports the entries it found.

## Negative logic

- No assertion reads the lifecycle from source text. The expected values come from the compiled
  entries and their rendered output.
- A current declaration must not gain a deprecation tag. The `area` assertion checks the empty tag
  array, so a regression that tags every completion fails here.

## Gaps

- The `sortText` ordering that moves a deprecated completion last is not asserted here.
- The W3005 diagnostic tag (`tags: [2]`) is covered by [[Lsp Diagnostics]] rather than this page.
- The HTML badges in [[Doc Site]] are not exercised by this property.

## Grill Log

- **Q:** Why one property for four consumers rather than one per consumer? **A:** The consumers must
  agree on the same effective lifecycle. A single compile of one fixture makes a disagreement visible
  as one failing assertion, where separate compiles could each pass while drifting apart.
- **Q:** Why compare rendered JSON and hover text as substrings? **A:** The JSON key order and the
  summary wording are the public contract with editors. A structural comparison would accept a
  reordering the contract does not allow. _Rejected:_ decoding the JSON and comparing values only.

## Referenced by

[[Documentation Spec]] · [[Doc Index]] · [[Doc Json]] · [[Lsp Feature]] · [[Lifecycle Json]]
