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
pure `scan`, `inventory`, `renderInventory`, `ledgerAreas`, `comparison`,
`findings`, `familiesByArea` and `audit` functions for [[Native Refusal
Tests]].

## Contract and failure behavior

The audited sources are the frame emitter under
`packages/pudu/v0.1/src/Pudu/Backend/Emit/`, the frame lowering under
`packages/pudu/v0.1/src/Pudu/Compiler/Frame/` and `Frame.hs`, and the native
lowering under `packages/pudu/v0.1/src/Pudu/Compiler/Lower/` and `Lower.hs`. A
branch is a `refused` or `FrameFault` branch in the emitter, a `fault` or
`FrameFault` branch in the frame lowering, and a `halt`, `refuse` or
`nativeRefusal` branch in the lowering. Each branch is recorded with its
site, kind and message; branches that share a site, kind and message are
counted together.

A message is found whether it is written as a literal or interpolated, so
`refuse at "text"` and `refuse at ("text " <> name)` are both recorded; an
interpolated message is recorded by its fixed part, and a branch whose message
is a value the caller supplies is recorded as such.

`--check` fails when the page's inventory differs from the scan, when a site
with branches is not classified, when a classified site has no branches, when
a comparison row names a coverage ledger area that does not exist, when a
coverage area has no findings row, or when a findings row's family count
disagrees with the comparison table it is read from. One area name,
`All coverage areas`, marks a shared site that serves every area. `--write`
regenerates the inventory between the page's markers and leaves the comparison
and findings tables alone.

## Resolved Grill Log

- **Q:** How does the scan find a message inside an interpolated refusal?
  **A:** It reads the first string literal of the branch's own call, so a
  message that appends a name is recorded by its fixed part. A branch whose
  message is a value the caller supplies is recorded as such. _Rationale:_ a
  message that names a value is still one branch, and a scan that skipped it
  would leave a refusal the page does not account for. _Rejected:_ matching
  only literal messages, which leaves the interpolated branches invisible.
- **Q:** Which refusals are audited? **A:** The native compilation path's own
  refusals: the emitter, the frame lowering and the source lowering. The
  frame lowering belongs to it because the native compiler turns its fault
  into the same E6001 refusal the emitter's fault becomes. A runtime invariant
  abort and a toolchain failure are not refusals of a checked program.
  _Rejected:_ auditing every failure path in the runtime, which measures the
  runtime's consistency instead.
- **Q:** Is a hand-kept branch list enough? **A:** No; it drifts the first
  time a branch is added. The inventory is generated from the sources and
  the check compares the two, by equality, so a row the sources no longer
  carry fails the check as surely as a branch the page does not record.
- **Q:** May the page state how many refusal families an area carries?
  **A:** Yes, when the count is read from the comparison table and checked
  against it. _Rationale:_ a number nobody checks is a number that drifts.
  _Rejected:_ a count written by hand beside the table it summarizes.

## Dependencies and consumers

[[Native Refusal Audit]] · [[Native Emission Coverage]] · [[Native Refusal
Tests]]

## Referenced by

[[src/_MOC]] · [[Native Refusal Tests]]
