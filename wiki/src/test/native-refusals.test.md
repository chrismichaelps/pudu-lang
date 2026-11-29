---
type: module
path: "@root/test/native-refusals.test.mjs"
fidelity: Active
aliases: [Native Refusal Tests]
---
# Native Refusal Tests

## Purpose and interface

Node test runner checks [[Native Refusal Scanner]] with explicit fixture
expectations: the refusal branches it finds and the messages it records,
grouping and counting, a refusal whose message the caller supplies, the
coverage ledger areas and comparison rows it reads, the drift it names, and
the CLI's write, check and refusal of an unknown mode. CLI checks use
temporary repository-shaped copies to avoid changing the checkout.

## Resolved Grill Log

- **Q:** Merely compare the scan to itself? **A:** No; assert the recorded
  messages, the drift the audit names, and the CLI's exit status and file
  contents.
- **Q:** Need the compiler build? **A:** No; this reads the sources and the
  pages only.

## Dependencies and consumers

[[Native Refusal Scanner]] · [[Native Refusal Audit]]

## Referenced by

[[src/_MOC]] · [[Native Refusal Scanner]]
