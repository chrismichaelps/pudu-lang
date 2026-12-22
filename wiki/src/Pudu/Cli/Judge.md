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
session's verdicts, the purpose, the files, and the work to do for one file. The answer is one
entry per file, in the order the files were given. A file whose clean verdict still stands gets
no work and answers nothing. Every other file answers the result of its work.

The session is opened by [[Compiler Verdict]] for one command. The purpose is the same value that
keys the verdict, so `check` and each `lint` code set never share a verdict.

## Algorithm and invariants

The verdicts are looked up one file after another. Each lookup is a few reads shared through the
session.

The files that have no standing verdict are worked on concurrently. At most as many run at once as
there are processors, and never more than a named bound, which limits memory. The bound exists
because each unit of work holds a whole program.

The runtime uses more than one processor only when more than one file is left to work on. A
processor count given on the command line is kept and is not raised or lowered by this module.

Each answer is evaluated by the worker that made it, so the caller receives finished results and
not deferred computations that would run later in another thread.

Output is produced only after every file has finished. The answers are returned in the order of
the files given, whichever file finished first.

## Negative logic and edge cases

A file with a standing verdict is never handed to the work. A failure in one file's work is raised
to the caller after the remaining files have finished, following [[Package Concurrent]]; no worker
outlives the call.

## Grill Log

- **Q:** Why not one program holding every file? **A:** Implementations are visible throughout a
  program, so files that are never compiled together could conflict or satisfy one another.
  _Rejected:_ a single shared program for the whole list.
- **Q:** Why print after all files finish? **A:** Output keeps the order the files were given in,
  and is the same whichever file finishes first.

## Linkage and referenced by

Requires [[Compiler Verdict]] and [[Package Concurrent]]. Used by [[Pudu CLI]] for `check` and by
[[Pudu CLI Lint]] for `lint`. Specified by [[Cli Judge Spec]].

[[src/Pudu/_MOC]]
