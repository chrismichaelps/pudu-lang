---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Judge.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, cache, incremental, concurrency]
aliases: [Cli Judge]
---

# Cli Judge

## Purpose and interface

Judge a list of files for `pudu check` and `pudu lint`. Export `judgeFiles`, which takes the
session's verdicts, the purpose, the files, the work to do for one file, and a `present` function.
`present` is called once for each file, in the order the files were given, with the file and either
nothing or the work's answer. A file whose clean verdict still stands gets no work and is presented
with nothing. Every other file is presented with the result of its work. `judgeFiles` returns what
`present` returned for each file, in the same order.

The session is opened by [[Compiler Verdict]] for one command. The purpose is the same value that
keys the verdict, so `check` and each `lint` code set never share a verdict.

## Algorithm and invariants

The verdicts are looked up one file after another. Each lookup is a few reads shared through the
session.

The files that have no standing verdict are worked on concurrently through
[[Package Concurrent]]. At most as many run at once as there are workers, and never more than a
named bound, which limits memory. The bound exists because each unit of work holds a whole program.
A single file, or none, is worked on with one worker.

The runtime uses more than one processor only when more than one file is left to work on. A
processor count given on the command line is kept and is not raised or lowered by this module.

Each answer is evaluated by the worker that made it, so the caller receives finished results and
not deferred computations that would run later in another thread.

`present` runs in the caller as soon as a file and every file before it are settled. A long check
therefore prints as it goes. Output keeps the order the files were given, whichever file finished
first. After all files are presented, the session's stored verdicts are pruned.

## Negative logic and edge cases

A file with a standing verdict is never handed to the work. A failure in one file's work is raised
at that file, after the files before it have been presented. Those earlier files' output is not
discarded by the failure. The failure is raised in the caller, following [[Package Concurrent]].

## Grill Log

- **Q:** Why not one program holding every file? **A:** Implementations are visible throughout a
  program, so files that are never compiled together could conflict or satisfy one another.
  _Rejected:_ a single shared program for the whole list.
- **Q:** Why present as files settle instead of after all of them? **A:** A long check shows
  progress, and a failure on one file does not discard the output of the files before it. Order is
  kept by presenting only in the given order, so the output does not depend on which file finished
  first. _Rejected:_ presenting after every file finishes, which hides progress and loses earlier
  output on a failure.

## Linkage and referenced by

Requires [[Compiler Verdict]] and [[Package Concurrent]]. Used by [[Pudu CLI]] for `check` and by
[[Pudu CLI Lint]] for `lint`. Specified by [[Cli Judge Spec]].

[[src/Pudu/_MOC]]
