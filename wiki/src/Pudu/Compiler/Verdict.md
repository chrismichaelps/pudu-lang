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

Export `openVerdicts`, `openVerdictsWith`, `cleanBefore`, `recordClean` and `pruneVerdicts`.
`openVerdicts` opens one session per command. `cleanBefore` answers whether a file's stored clean
verdict still stands, and notes the project files above it before any work. `recordClean` stores a
verdict for a program with no diagnostic. `pruneVerdicts` bounds the stored verdicts. Entries are
kept by [[Compiler Cache]] under their own kind, beside frontends and checked products.

## Algorithm and invariants

A verdict is keyed by its purpose, the working directory and the path as given. The purpose is
either `check`, or `lint` together with its allowed codes. The path is not resolved to a file
identity, so a verdict answers only for the spelling it was made under.

The file is read at the path named on the command line, whatever its extension. Its text must equal
the text recorded for it. Every other module the program reached is recorded by name and digest.

The verdict also holds a digest of the surroundings: the roots that modules are searched in, and
the `pudu.toml` and `pudu.lock` of every directory above the file. The manifest that governs the
file and the one that governs its source root can differ, so all of them are covered.

Replaying resolves each recorded name through the present search roots again. A module that now
resolves to another file, or a file that newly shadows one, is therefore noticed even when no
recorded text has changed. A session reads each module once however many files reach it.

A verdict is not used while the project itself has a diagnostic, such as a lock file naming a
package that is not installed.

`cleanBefore` notes the project files before any work. `recordClean` reads them again and stores
nothing if they changed, because the program may have been judged from either text.

Only a program without any diagnostic or finding is recorded, warnings included. Every diagnostic
is produced fresh by the compiler reporting it. A file that cannot be read, or whose bytes are not
the text that was compiled, is a miss.

`pruneVerdicts` removes the oldest stored verdicts when this session stored more than the bound.

`PUDU_CACHE=off` disables the verdict store and answers nothing. Another compiler build reads none
of it, as with every other entry of [[Compiler Cache]].

## Negative logic and edge cases

A verdict never carries a finding, a token, a resolution or a rendered message. A changed purpose,
a changed working directory or a changed path is a miss. A missing or damaged entry is a miss. A
module that no longer resolves is a miss, even when its old text still exists elsewhere. A change
to any project file in any directory above the file is a miss. A project with a diagnostic is a
miss.

A file whose path does not end in its module's name is judged, but no verdict is recorded for it. A project
file that changed between the first look and the end of the work leaves no verdict.

## Grill Log

- **Q:** Why record every module and not only direct imports? **A:** Leaving out one input lets a
  changed input go unnoticed. Replaying all of them gives the same verdict because the check asks
  for the same inputs again. _Rejected:_ recording direct imports only.
- **Q:** Why not keep verdicts with diagnostics? **A:** A finding is rendered from source text and
  spans, and is worth producing from the compiler that reports it. _Rejected:_ storing rendered
  findings.
- **Q:** Why resolve names instead of storing paths? **A:** A stored path cannot show that an
  earlier root now has the module. _Rejected:_ path identity as the module key.
- **Q:** Why every directory above the file and not only the governing manifest? **A:** The
  manifest that governs a file and the one that governs its source root can differ, and a project
  file higher up can change which packages resolve. Covering every directory above the file keeps
  the check independent of where the source root falls. _Rejected:_ the governing manifest alone.
- **Q:** Why read project files before and after the work? **A:** A program judged while a
  manifest or lock file changes may have used either text, and no single stored digest can say
  which. Reading before and after and storing only when they agree leaves no verdict in that case.
  _Rejected:_ reading the project once, after the work.
- **Q:** Why read the root at its path and not by its module name? **A:** The file named on the
  command line may have any extension, and its name need not match its module. Reading by module
  name would read a different file from the one judged. The name is used only to find the source
  root, and a mismatch between the two records nothing. _Rejected:_ resolving the root through the
  search roots by name.

## Linkage and referenced by

Requires [[Compiler Cache]] and [[Compiler Program]]. Consumed by [[Pudu CLI Lint]] and by the
`check` command of [[Pudu CLI]], both through [[Cli Judge]]. Specified by [[Compiler Verdict Spec]].

[[src/Pudu/Compiler/_MOC]]

## Shared surroundings (#1349)

- Exports added for [[Compiler Image]]: `Place`, `placeOf`, `placedPaths`, `projectBefore`, `projectNow`, `surroundingsOf` and `verdictKey`. `Verdicts` exports its `verdictCache` field.
- `placedPaths` lists the paths a module is looked for at, in search order. The verdict's module digests read the same list.
- `recordClean` reads the project files with `projectNow`, the same reader the image uses.

## An answer kept with a verdict (#1464)

- `recordAnswer` keeps a number with the verdict and `answerBefore` gives it back while the verdict stands. `recordClean` and `cleanBefore` are the same with no number to say. [[Pudu CLI Test Run]] keeps how many checks held.
- **Q:** Store the count apart? **A:** No; two entries could disagree. Resolved Grill Log: covered by `test/Pudu/Compiler/VerdictSpec.hs`.
