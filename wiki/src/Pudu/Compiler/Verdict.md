---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Verdict.hs"
fidelity: Active
domain: "[[Compiler Pipeline]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, compiler, cache, incremental]
aliases: [Compiler Verdict]
---

# Compiler Verdict

## Purpose and interface

Answer that a file was clean before without parsing or checking it, while nothing it was judged
from has changed. A stored clean verdict is a replayable record of the inputs of a diagnostic-free
run.

Export `openVerdicts`, `cleanBefore` and `recordClean`. `openVerdicts` opens one session per
command. `cleanBefore` answers whether a file's stored clean verdict still stands. `recordClean`
stores one. Entries are kept by [[Compiler Cache]] under their own kind, beside frontends and
checked products.

## Algorithm and invariants

A verdict is keyed by its purpose, the working directory and the path as given. The purpose is
either `check`, or `lint` together with its allowed codes. The path is not resolved to a file
identity, so a verdict answers only for the spelling it was made under.

The verdict holds a digest of the surroundings: the roots that modules are searched in, and the
root and text of the manifests that govern the file. It also holds, for every module the program
reached, the module's name and the digest of its text.

Replaying resolves each recorded name through the present search roots again. A module that now
resolves to another file, or a file that newly shadows one, is therefore noticed even when no
recorded text has changed. A session reads each module once however many files reach it.

Only a program without any diagnostic or finding is recorded, warnings included. Every diagnostic
is produced fresh by the compiler reporting it. A file that cannot be read, or whose bytes are not
the text that was compiled, is a miss.

`PUDU_CACHE=off` disables the verdict store and answers nothing. Another compiler build reads none
of it, as with every other entry of [[Compiler Cache]].

## Negative logic and edge cases

A verdict never carries a finding, a token, a resolution or a rendered message. A changed purpose,
a changed working directory or a changed path is a miss. A missing or damaged entry is a miss. A
module that no longer resolves is a miss, even when its old text still exists elsewhere.

## Grill Log

- **Q:** Why record every module and not only direct imports? **A:** Leaving out one input lets a
  changed input go unnoticed. Replaying all of them gives the same verdict because the check asks
  for the same inputs again. _Rejected:_ recording direct imports only.
- **Q:** Why not keep verdicts with diagnostics? **A:** A finding is rendered from source text and
  spans, and is worth producing from the compiler that reports it. _Rejected:_ storing rendered
  findings.
- **Q:** Why resolve names instead of storing paths? **A:** A stored path cannot show that an
  earlier root now has the module. _Rejected:_ path identity as the module key.

## Linkage and referenced by

Requires [[Compiler Cache]] and [[Compiler Program]]. Consumed by [[Pudu CLI Lint]] and by the
`check` command of [[Pudu CLI]], both through [[Cli Judge]]. Specified by [[Compiler Verdict Spec]].

[[src/Pudu/Compiler/_MOC]]
