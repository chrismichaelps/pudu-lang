---
type: script
path: "@root/scripts/unicode-tables.py"
fidelity: Active
tags: [unicode, tooling, text, generated]
aliases: [Unicode Tables]
---

# Unicode Tables

## Purpose and interface

Writes the character tables of the standard library from a directory of the Unicode character database, checks the
committed modules and programs against that directory, and writes the programs that check the published cases. Two
modules are generated: [[Std Text Grapheme Table]] for [[Std Text Grapheme]], and [[Std Text Normal Table]] for
[[Std Text Normal]]. Two programs are generated: [[Uses Grapheme Cases]] and [[Uses Normal Cases]].

- `write DATA` writes the two modules, `packages/pudu/v0.1/lib/Std/Text/Grapheme/Table.pudu` and
  `packages/pudu/v0.1/lib/Std/Text/Normal/Table.pudu`. It writes no program.
- `check DATA` compares all four files, the two modules and the two programs, with what the data gives. It fails with the
  list of the files that are missing or differ from the data. It writes nothing.
- `cases DATA` writes the two programs, `test-fixtures/stdlib/UsesGraphemeCases.pudu` from the published grapheme break
  test and `test-fixtures/stdlib/UsesNormalCases.pudu` from the published normalization test. It writes no module.

`DATA` is a directory that holds the files named in `FILES`: the character data, the east asian width data, the grapheme
break property, the derived core properties, the emoji data, the published grapheme break test, the derived normalization
properties, the case folding data, and the published normalization test. All of them must be from one version of the
database. A missing file stops the script with the names of the files that are missing.

## Semantics

Grapheme tables:

- A character's class is its break property, whether it is an emoji, whether it is pictographic, its conjunct role, its
  column width, and whether it is the emoji selector.
- The column width of a character is 0 for a combining or enclosing mark, a control, a Hangul vowel or trailing jamo, and
  for a format character other than the soft hyphen and a prepend character. It is 2 for the wide and full-width classes
  of the east asian width data, and 1 for every other character, including the ambiguous class.
- The machine is built by exploring the states reachable from the start, and merging states that no sequence of classes
  tells apart. Its rows, the count of states that begin a cluster, and the columns of each state are then encoded.
- The tables are asserted to fit their encoding: at most 26 classes, 40 states, and 40 squared blocks.

Normal form tables:

- Each character with a canonical decomposition, and each with a decomposition of either kind, is listed with the whole
  chain of characters it decomposes to, so one lookup is enough.
- The combining class is listed for each character that has one. The pair table lists each character another composes
  with and the character they make, leaving out the characters of the full composition exclusion.
- The case folding table lists the changes of the statuses `C` and `F` only.
- Syllables of the Hangul script are left out, since they are computed. The generator asserts that no entry falls in the
  syllable range.
- The version is read from the name of the published grapheme break test, and both modules record it.
- Every table is written with the doc comment given for it, and each form's lists are encoded in digits of a base of 40
  with as many digits as the encoding needs: two for blocks, three for places and four for lists.

## Invariants

- The output of `write` and `cases` is deterministic for a given `DATA`, so `check` after either passes.
- Each action touches only the files it names: `write` the two modules, `cases` the two programs, and `check` none.

## Failures and negative logic

- Nothing is downloaded. The script reads the directory it is given and no other source.
- A change to the data or to the generator is seen by `check`, which covers all four files. A stale program is regenerated
  with `cases`, and a stale module with `write`.

## Dependencies and consumers

Reads the root of the repository from its own location. Its module output is read by [[Std Text Grapheme Table]],
[[Std Text Grapheme]], [[Std Text Normal Table]] and [[Std Text Normal]]. Its program output is a fixture under
`test-fixtures/stdlib`.

## Resolved Grill Log

Resolved 2026-12-25.

- **Q:** Why does the script download nothing? **A:** A directory of one version gives the same modules every time, so
  `check` is repeatable and a reviewer can rerun it with the same files. A download would tie the committed modules to
  whatever a host serves on the day. _Rejected:_ fetching the data at run time.
- **Q:** Why are states merged? **A:** States that answer every continuation alike are one state, so the stored machine
  is the smallest one for the rules. _Rejected:_ one state per prefix, which would store every prefix.
- **Q:** Why are the classes written as capital letters and the states as digits? **A:** The script writes states and
  block numbers as characters from `0` on, and classes from `A`, none of which a text literal escapes. _Rejected:_ an
  escape per entry.

## Tuple parts and array items (#1408, #1409)

`begin` no longer takes a `fresh` argument. Every cluster start is fresh, so the state that the argument selected is always the fresh one (#1407).

## Referenced by

[[Std Text Grapheme]] · [[Std Text Normal]] · [[src/scripts/_MOC]]
