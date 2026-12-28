---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Reclaim.hs"
fidelity: Active
layer: 2
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Reclaim]
---

# Eval Vm Tagged Reclaim

## Purpose and interface

Layer 2 decision on whether a loop turn may give back the arena memory it took. It exports `Turn`, `openTurn`, and
`closeTurn`. It imports [[Eval Vm Tagged State]] for the emitter and the register table, and [[Eval Vm Tagged Isa]]
for the opcodes.

| Function | Role |
|---|---|
| `Turn` | the position of the reserved instruction, and the registers the turn writes |
| `openTurn` | reserves one instruction before a loop's head, and returns the `Turn` that holds it |
| `closeTurn` | called where a turn ends and where `continue` lands; decides from the body whether the turn may be reclaimed |

## How a turn is reclaimed

`openTurn` reserves one instruction before the loop's head. The reserved instruction is not yet known. `closeTurn`
runs where the turn ends, and where `continue` lands, so every path through the body reaches it once. It reads the
instructions of the body and decides:

- when the turn may be reclaimed, the reserved instruction becomes ARENA_MARK (74), the turn ends with ARENA_RESET
  (75), and the memory the turn took is given back at the end of each turn;
- otherwise the reserved instruction becomes a jump to the next instruction, and the turn keeps its memory.

A turn may be reclaimed only when all of the following hold:

- the body takes memory, so there is something to give back;
- the body writes into no container the turn did not make: a write to a field, an array element, a nested place, or an
  array's storage is allowed only on a register of the turn, whose storage nothing else holds (see below);
- the body reads or writes no map entry, since a map's table is built where the map stands;
- the body makes no call to the region itself, so no frame of a self-calling function outlives the turn;
- every register older than the loop that the body writes is a named register, and its kind is copied whole.

A register older than the loop is one defined before the loop head. A register written inside the body and
declared inside the body is newer than the loop and is not counted by the last rule.

## Invariants

- The decision is made once for the whole body, not per instruction, so a turn cannot be reclaimed in part.
- A reserved instruction is always replaced: either by ARENA_MARK with a reset at the end of the turn, or by a jump.
  A turn that leaves the body by `break` never reaches the reset, and the loop's own exit gives back the memory
  through the region's end.
- The decision depends only on the body's instructions, so the same body gives the same decision on every entry.

## Failures and negative logic

A body that writes into a container the turn did not make, touches a map, calls the region, or writes an older register
that is not named or not copied whole keeps its memory for the turn. The turn then costs more memory than the reclaim would, and the answer is
unchanged. A refusal is never an error and never a fallback to the evaluator.

## Why a write into a container is allowed only for the turn's own storage

A write into an array, a record field, or a nested place changes storage that may be held by a value that outlives the
turn. The check therefore sorts the container instructions by the register each one writes into. A write whose first
register was made in the turn, and whose storage no other name holds, changes only storage that ends with the turn, so
it does not block reclaim. Such a register is recognised by its number: the turn's own registers are the ones at or
above the first register the turn made. Any other write keeps the memory, as before.

The instructions that give storage to a part of a value (OWN_ITEM and OWN_FIELD) are allowed only when both their
registers are of the turn, since they read the part out of the second register and write it into the first. Map reads
and writes stay refused, because a map's table is built where the map stands.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]] and [[Eval Vm Tagged Isa]]. Consumed by [[Eval Vm Tagged Loops]], which opens a turn
before each loop head and closes it where the turn ends and where `continue` lands. The arena operations it emits are
described in [[pudu-vm-arena]] and [[pudu-vm-core]].

## Resolved Grill Log

Resolved 2026-12-25, refs #1360.

- **Q:** Why refuse every write into a container? **A:** An inner register may share storage with a container that
  outlives the turn, and the instruction alone does not say which. A write into a field, an array, or a map can
  reach storage the container still reads after the turn, so giving the memory back would free live data. The
  instruction does not record the owner of the storage, so the check cannot separate a shared write from a local
  one, and every container write is refused.
- **Q:** Why must every older register that the body writes be named and copied whole? **A:** A register older than
  the loop may hold a value whose storage sits in the arena from before the turn. A name tells the check which value
  the register is, and a whole copy of its kind means the register holds no part of a value that the turn can give
  back.
- **Q:** Why refuse a body that calls the region? **A:** A call runs a frame whose memory it may keep past the turn,
  and the check does not follow the callee. Refusing the call keeps the frame's memory until the call returns.
- **Q:** Why decide once per body rather than per instruction? **A:** A turn is given back as a whole. A partial
  decision would leave some writes of the turn reclaimed and others not, and the reset would not match the marks.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Loops]] · [[Eval Vm Tagged Text]] · [[src/Pudu/Eval/_MOC]]

## Nested place writes (#1424)

PUT_ITEM and PUT_FIELD from [[Eval Vm Tagged Isa]] are container writes, classed with SET_FIELD and ARRAY_SET by the
register they write into. OWN_ITEM and OWN_FIELD are classed as inner reads: they are allowed only when both registers
are of the turn. A turn that only reads a nested place with a VIEW or a KEEP is not refused for it.

## Resolved Grill Log (nested place writes)

Resolved 2026-12-25. Superseded for turn-made storage on 2026-12-26 by #1424.

- **Q:** Why keep the memory of a turn that writes a nested place? **A:** The write stores a value into a slot of a
  container that outlives the turn, and the check does not follow which container that is. The rule that refuses every
  container write applied at the time. Since #1424 a write whose register the turn made is allowed.

## Answer register (#1406)

A write into the answer register of a loop that returns is harmless to reclaim, as a write into a register that is not
a container is. The write is followed by a jump out of the loop, which goes past the turn's reset, so the answer is not
given back before the loop finishes. `closeTurn` takes the answer register from the state's return destination.

## Array own and array copy (#1415, #1424)

ARRAY_OWN (90) and ARRAY_COPY (69) are container writes. Since #1424 they block reclaim only when the register they write
into is not of the turn. A copy into a register the turn made does not hold memory the turn gives back to a longer-lived
name, so the turn is reclaimed.

Resolved 2026-12-26, refs #1415 and #1424.

- **Q:** Why list ARRAY_OWN with ARRAY_COPY? **A:** Both write an array or record in place. The check reads the instructions
  of the body and does not read the guard, so a write into the register the turn made is the only one it may ignore.
