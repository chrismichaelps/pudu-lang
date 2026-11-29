---
type: module
path: "@root/src/Pudu/Compiler/Frame.hs"
fidelity: Active
aliases: [Compiler Frame Lowering]
grammar: "[[grammar/haskell]]"
---
# Compiler Frame Lowering

## Purpose and interface

Export lowerFrames :: CoreModule -> Either FrameFault FrameModule. Validate
entry/function identities and deterministic per-function slot/block products.
Run structured Core through the expression/control lowerer and close a normal
fallthrough with a return. No user code executes and no interpreter fallback.
Internal malformed Core returns a FrameFault, never a host exception. Preserve
module/function order and canonical parameter/result types. This partition does
not wire the dispatcher or claim the frame-pressure regression is fixed.
Before returning a function, check that its entry and every jump, branch and
call continuation identify a closed block; unreachable labels need no block.
Resolved Grill Log: verify every variant-switch target and its default with
the same closed-block rule as a branch.

## Invariants and failures

The contract in [[Native Execution Frames]] governs ordered effects, snapshots,
Never paths, call continuations and source provenance. The pure pass is separate
from allocation/failure policy and the future C dispatcher. No lower depth
limit, larger host stack, permanent refusal or interpreted fallback repairs
#499. The known integration regression remains red until dispatch is wired.

## Resolved Grill Log

- **Q:** May a call remain inside an emitted value expression? **A:** No; explicit suspension and a resume block are required.
- **Q:** Can a later argument re-read an earlier mutable operand? **A:** No; local reads produce snapshots before subsequent effects.
- **Q:** What does a Never path return? **A:** No payload and no continuation; subsequent instructions are not emitted.
- **Q:** Does pure control lowering choose memory-exhaustion behavior? **A:** No; that runtime boundary is resolved separately before allocator implementation.

## Dependencies and consumers

[[Pudu Core]] · [[Core Frame IR]] · [[Compiler Frame Lowering]] ·
[[Compiler Frame State]] · [[Compiler Frame Body]] · [[Native Execution Frames]]

## Grill Log

- **Q:** What does frame lowering pass on? **A:** The Core module's layouts, unchanged, to `frameModuleLayouts` (#525).

## Closures (#555)

Resolved Grill Log: closure information passes into the frame module;
`FrameCallValue` resumes like `FrameCall`.

## Referenced by

[[src/_MOC]] · [[Program Compiler Module Map]] · [[Native Frame Pressure Repair]]

## Caller failures (#631)

FrameFailCaller has no successor block, like FrameFailText.
Resolved Grill Log: label reachability treats both refusals the same way.

## Module exports (#899)

Frame lowering copies the module's export keys through unchanged.
## Owned locals in a frame (#1028)

Each frame function carries `frameFunctionDrops`: the slots that own a value
needing drop, newest first, with the glue function that drops each. The list
comes from the module's owned locals and the local-to-slot map, reversed so a
stop drops the newest binding first.

Resolved Grill Log: the drop table is part of the frame, not of the program;
a frame knows its own slots and the glue each one needs.

When a `CoreTakeLocal` becomes a `$taken` slot used as an owned call argument,
frame lowering adds that temporary to the caller's drop table with the source
local's glue. A stop before callee frame admission therefore invokes user drop
for the value still held by the temporary. Once entry accepts the transfer,
the runtime empties that slot and the callee owns the reference. A take used by
an owned receiver helper is not treated as a call transfer.
