---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Memory.hs"
fidelity: Active
layer: 1
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Memory]
---

# Eval Vm Memory

## Purpose and interface

Layer 1 working memory of the register engines. It exports `withMemory`, which runs an action with at least a wanted
number of bytes of arena and with the size it was given. It imports only the standard foreign-memory and reference
modules. [[Eval Vm Tagged Run]] is its one consumer, and only for a region that allocates.

| Function | Role |
|---|---|
| `withMemory` | takes a kept block of at least the wanted size, or allocates one, runs the action on it, and keeps the block after the run |

## Behaviour

- Blocks kept between runs are at most 16 (`keptBlocks`), and each kept block is 4 MB or smaller (`keptBytes`). A larger
  block is freed with its run, so a single large run does not stay resident.
- A block belongs to one run at a time. Taking it removes it from the kept list, and it is put back once the run has ended.
- The largest kept block is offered first. A loop entered again therefore starts with the room its last run grew to,
  not with the 32 KiB start of [[Eval Vm Tagged Run]].
- Nothing in a block is cleared between runs, and the module makes no promise about the bytes it hands out.

## Invariants

- No two runs hold the same block at once. Taking a block is atomic, so two threads that start runs together each take
  their own block or allocate one.
- A run that ends by an exception does not put its block back. The block is then reclaimed by the garbage collector
  with its foreign pointer, so the store never holds a block that a run is still using.
- The kept list stays sorted largest first and never exceeds 16 blocks.

## Failures and negative logic

A kept block smaller than the wanted size is not given. A new block of the wanted size is allocated instead, and the
smaller one stays kept for a later run that needs it. A run that is short of room grows through
[[Eval Vm Tagged Run]] and asks again with a larger size, which the store then satisfies.

## Dependencies and consumers

Requires only the base libraries for references, lists, ordering, and foreign pointers. Consumed by
[[Eval Vm Tagged Run]] in `runCode`, for a region whose `trNeedsArena` is set. Regions that do not allocate keep using a
stack allocation. See [[Eval Vm Engine]] for the engine calls that use the arena.

## Resolved Grill Log

Resolved 2026-12-26, refs #1424.

- **Q:** Why keep memory between runs rather than allocate per run? **A:** A loop entered again allocated its 32 KiB arena
  on every entry and then grew it again when the run fell short. Measured on a four and four core machine, 200,000 turns of
  `xs = add(xs, i)` went from 120 ms to 4 ms with the change set of #1424.
- **Q:** Why at most 16 blocks of 4 MB or less? **A:** The store must not hold large memory after a program has finished
  with it. Blocks above 4 MB are freed with their run, and the count bounds what the store holds in all.
- **Q:** Why hand out the largest block first? **A:** A loop that grew its arena on its last entry needs that size again.
  Handing out a smaller block would make the run fall short and grow again.
- **Q:** Why not clear the block? **A:** Clearing up to 4 MB on each entry would cost more than many of the short runs it serves.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Vm Tagged Run]] · [[Eval Vm Engine]]
