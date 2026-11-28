---
type: module
path: "@root/scripts/native-refusals.mjs"
fidelity: Active
aliases: [Native Refusal Scanner]
---
# Native Refusal Scanner

## Purpose and interface

Read the native compilation path's explicit refusal branches and compare them
with the coverage ledger. Node core APIs only. The CLI accepts `--check` or
`--write`, resolves repository files from the script location, and fails
without modifying files when the page and the sources disagree. Export the
pure `scan`, `inventory`, `renderInventory`, `ledgerAreas`, `comparison` and
`audit` functions for [[Native Refusal Tests]].

## Contract and failure behavior

The audited sources are the frame emitter under
`packages/pudu/v0.1/src/Pudu/Backend/Emit/`, the native lowering under
`packages/pudu/v0.1/src/Pudu/Compiler/Lower/` and `Lower.hs`. A branch is a
`refused` or `FrameFault` branch in the emitter and a `halt`, `refuse` or
`nativeRefusal` branch in the lowering. Each branch is recorded with its
site, kind and message; branches that share a site, kind and message are
counted together.

`--check` fails when the page's inventory differs from the scan, when a site
with branches is not classified, when a classified site has no branches, or
when a comparison row names a coverage ledger area that does not exist. One
area name, `All coverage areas`, marks a shared site that serves every area.
`--write` regenerates the inventory between the page's markers and leaves
the comparison table alone.

## Resolved Grill Log

- **Q:** How does the scan find a message inside an interpolated refusal?
  **A:** It reads the first string literal of the branch's own call, so a
  message that appends a name is recorded by its fixed part. A branch whose
  message is a value the caller supplies is recorded as such.
- **Q:** Which refusals are audited? **A:** The native compilation path's own
  refusals. A runtime invariant abort and a toolchain failure are not
  refusals of a checked program. _Rejected:_ auditing every failure path in
  the runtime, which measures the runtime's consistency instead.
- **Q:** Is a hand-kept branch list enough? **A:** No; it drifts the first
  time a branch is added. The inventory is generated from the sources and
  the check compares the two.

## Dependencies and consumers

[[Native Refusal Audit]] · [[Native Emission Coverage]] · [[Native Refusal
Tests]]

## Referenced by

[[src/_MOC]] · [[Native Refusal Tests]]
