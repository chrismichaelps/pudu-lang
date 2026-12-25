---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_collect.c"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Runtime]]"
tags: [module, runtime, collection, gc]
aliases: [pudu-collect, Pudu Collect]
---

# pudu-collect

## Purpose and interface

Sets the run-time system's parallel collection flags from the program, so that collections run on
several cores once a program has started a thread. The only function is:

```c
void pudu_collect_together(uint32_t collectors);
```

It is called from [[Eval Collection]] through a foreign import, with the collector count that module
computed.

## Behavior

- If parallel collection is already enabled, the function returns without change. A choice made with
  the run-time system's own options is kept.
- Otherwise it sets three flags: the number of collection threads to `collectors`, the generation
  collected in parallel to `0`, and parallel collection to enabled.
- The flags are read at the start of each collection, so a change holds from the next one. A
  collection already running is not affected.
- Repeated calls set the same values again and change nothing.

## Governance

The function writes run-time system flags directly and so depends on the run-time system's
internal structure. It is the only native code that touches those flags. Any change to the flags it
sets must be matched in [[Eval Collection]], and the count passed to it must stay at least one.

## Referenced by

[[src/cbits/_MOC]] · [[Eval Collection]] · [[pudu-cabal]]
