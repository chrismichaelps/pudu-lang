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
thread, and to keep the allocation area small once a program shows a window. The collection request
is made by [[Eval Concurrent]] when a thread starts. The window request is made by [[Pudu CLI]] at the
start of a packaged program that carries the window module, and by [[Eval Webview]] before each send to
the window adapter. The native side of all three is [[pudu-collect]].

## Interface

### Signatures

```haskell
shareCollection :: IO ()
allocateSparingly :: IO ()
allocateSparinglyFromNow :: IO ()
```

All three return nothing and cannot fail.

### Allocation area

`allocateSparingly` sets the allocation area of each core to 4 MB from the next collection on. The
executable is linked with a 16 MB area, and the request changes it only while it still holds that
linked value. An area chosen on the command line is kept. The areas are handed out in chunks, and the
chunks shrink in the same proportion, so the smaller area is the same number of smaller chunks.

`allocateSparinglyFromNow` makes the same request and then runs a minor collection, so the smaller area
is in force at once. It is called before a packaged program does any other work. Memory a large area
has touched stays with the process, so the change must come before the program uses that memory.

### Idle collection

The first allocation request also sets the idle collection interval to 60 seconds, unless the command
line set one. A window program wakes for every event, and each wake would otherwise earn an idle
collection. With the interval, an idle program collects at most once a minute.

### Governance

- The collection count is half the program's cores, and never less than two. With one core the
  call does nothing.
- Repeated collection calls change nothing. Each new thread makes the call again, and the second and
  later calls leave the flags as the first call set them.
- The first `allocateSparingly` call sets the area, the chunk size and the idle interval. The area then
  no longer equals the linked value, so later calls change nothing.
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

## Window memory

A program that shows a window waits for a person most of the time, so it seldom needs the large
area a batch program is linked with. A packaged program that carries the window module asks for the
4 MB area at startup. Each send to the window adapter repeats the request, and the first change makes
later ones change nothing. A program that is not packaged with the window module and never sends to a
window makes no request.

Measured on macOS with 8 cores, for a packaged window program:

| Measure | Before | After |
| --- | --- | --- |
| Processor time at rest, over 10 seconds | 0.37 s | 0.04 s |
| Peak footprint of the packaged application | 242 MB | 193 MB |
| Time to first page | 0.55 s | 0.55 s |
| Call time | 1 ms | 1 ms |

## Grill Log

- **Q:** Why 4 MB for a windowed program? **A:** A window program spends most of its time waiting for
  input, so the linked 16 MB area is memory it holds and rarely uses. The value is the one this change
  sets; no separate measurement of the windowed value is recorded here.
- **Q:** Why ask at startup, and not only at the first send? **A:** Memory a large area has touched
  stays with the process. A packaged window program asks before it does any work, so the large area
  is never used for the program's own start.
- **Q:** Why leave a command-line area alone? **A:** The run-time system's own option is an explicit
  choice, and the same rule keeps parallel collection and the idle interval as asked.
- **Q:** Why 60 seconds between idle collections? **A:** A window program wakes for every event, and
  each wake would otherwise earn an idle collection. At rest over 10 seconds the processor time fell
  from 0.37 s to 0.04 s. No other interval is recorded.

- **Q:** Why not turn parallel collection on from the start? **A:** A program with one thread has
  little to collect at once and pays to wake the other cores. The executable starts with it off, and
  a program that starts a thread turns it on.
- **Q:** Why half the cores? **A:** With eight threads building arrays of text, one collector took
  645 ms, four took 485 ms and eight took 452 ms. Eight used 0.69 s of processor time in collection
  against 0.41 s with four. The request benchmark is unchanged with four.
- **Q:** Why not a larger allocation area instead? **A:** It gave a similar gain and raised peak
  memory from 285 MB to 630 MB.
- **Q:** Does this change what a program answers? **A:** No. It decides only which cores do
  collection and how much memory a window program holds.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Concurrent]] · [[Eval Webview]] · [[Pudu CLI]] · [[pudu-cabal]]
