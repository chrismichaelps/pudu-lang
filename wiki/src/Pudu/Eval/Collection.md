---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Collection.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, concurrency, collection]
aliases: [Eval Collection]
---

# Eval Collection

## Purpose

Asks the run-time system to collect memory on several cores once a program has more than one
thread. The request is made by [[Eval Concurrent]] when a thread starts, and the native side of it
is [[pudu-collect]].

## Interface

### Signatures

```haskell
shareCollection :: IO ()
```

`shareCollection` is the only export. It returns nothing and cannot fail.

### Governance

- The collection count is half the program's cores, and never less than two. With one core the
  call does nothing.
- Repeated calls change nothing. Each new thread makes the call again, and the second and later
  calls leave the flags as the first call set them.
- A choice made with the run-time system's own options is kept. When parallel collection is already
  enabled on the command line, the call returns without changing the count or the generation.

## Behavior

A collection stops every thread, so threads that allocate wait for it together. With one collecting
core, every waiting thread waits for all of the collection. With several, the collection is shared.

A program with one thread has little to collect at once, and waking the other cores costs more than
the collection saves. This is why the executable starts with parallel collection off, and why the
request is made only when a second thread is started.

Measured on eight threads building arrays of text:

| Collecting cores | Wall time |
| --- | --- |
| 1 | 645 ms |
| 4 | 485 ms |
| 8 | 452 ms |

Eight collectors finish only 33 ms sooner than four, and spend 0.69 s of processor time in
collection against 0.41 s with four. The request benchmark is unchanged with four, so four is the chosen count.

A larger allocation area gave a similar gain on the same workload, but raised peak memory from
285 MB to 630 MB, so it was not chosen.

The choice affects only which cores perform the collection. It does not change what a program
answers.

## Grill Log

- **Q:** Why not turn parallel collection on from the start? **A:** A program with one thread has
  little to collect at once and pays to wake the other cores. The executable starts with it off, and
  a program that starts a thread turns it on.
- **Q:** Why half the cores? **A:** With eight threads building arrays of text, one collector took
  645 ms, four took 485 ms and eight took 452 ms. Eight used 0.69 s of processor time in collection
  against 0.41 s with four. The request benchmark is unchanged with four.
- **Q:** Why not a larger allocation area instead? **A:** It gave a similar gain and raised peak
  memory from 285 MB to 630 MB.
- **Q:** Does this change what a program answers? **A:** No. It decides only which cores do
  collection.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Concurrent]] · [[pudu-cabal]]
