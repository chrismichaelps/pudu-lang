---
type: module
path: "@root/test/Pudu/Compiler/VerdictSpec.hs"
fidelity: Active
tags: [module, test, cache, incremental]
aliases: [Compiler Verdict Spec]
---

# Compiler Verdict Spec

## Purpose and interface

Specify the replay contract of [[Compiler Verdict]]. The spec exercises `openVerdicts`,
`recordClean` and `cleanBefore` directly and through a complete program run, so every miss
condition is observed as an answer, not inferred from the store.

## Algorithm and invariants

A clean program is recorded once and answered from its verdict on the next run, without
parsing or checking it.

Each of the following misses, and is then recorded fresh:

- changing the file itself,
- changing a module the program reaches,
- adding a file that shadows a module the program reaches,
- changing the governing manifest,
- asking for another purpose, such as a lint with different allowed codes.

A program with a warning is never recorded, so a later run produces the warning again.

A project file above the source root is part of the verdict. Changing a `pudu.toml` or `pudu.lock`
in a directory above the file, including one above the source root, misses on the next run.

A file is compared with its own text whatever its extension: editing `Main.txt` misses although
`Main.pudu` beside it has not changed.

A project file that changes while the work is running leaves no verdict: the program may have been
judged from either text, so nothing is stored and the next run judges the file again.

Filling the cache directory past its bound on products and removing the oldest leaves a recorded
verdict standing: the next run still answers from it.

A disabled cache (`PUDU_CACHE=off`) answers nothing and records nothing.

## Negative logic and edge cases

The spec does not assert that a miss is reported as a diagnostic. A miss is only the absence of
an answer, and the compiler then runs as it would without a verdict store.

## Grill Log

- **Q:** Why must a shadowing file miss when no recorded text has changed? **A:** A verdict stores
  names and their text, not the file that resolved them. A new file that shadows a module changes
  the resolution while every stored digest still matches, so only a replay through the present
  search roots can notice it. _Rejected:_ storing resolved paths, which cannot show that an earlier
  root now holds the module.

## Linkage and referenced by

Requires [[Compiler Verdict]] and [[Compiler Cache]]. Listed in [[src/Pudu/Compiler/_MOC]].
