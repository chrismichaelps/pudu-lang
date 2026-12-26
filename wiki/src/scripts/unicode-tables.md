---
type: script
path: "@root/scripts/unicode-tables.py"
fidelity: Active
tags: [unicode, tooling, text, generated]
aliases: [Unicode Tables]
---

# Unicode Tables

## Purpose and interface

Writes the character tables of [[Std Text Grapheme]] from a directory of the Unicode character database, checks a
committed module against that directory, and writes the program that checks the published cluster boundaries.

- `write DATA` writes the module `packages/pudu/v0.1/lib/Std/Text/Grapheme/Table.pudu`, which is [[Std Text Grapheme Table]].
- `check DATA` fails with the message to run `write` when the committed module is not what the data gives. It writes nothing.
- `cases DATA` writes the test program `test-fixtures/stdlib/UsesGraphemeCases.pudu` from the published test file.

`DATA` is a directory that holds the files named in `FILES`: the character data, the east asian width data, the grapheme
break property, the derived core properties, the emoji data, and the published grapheme break test. All of them must be
from one version of the database. A missing file stops the script with the names of the files that are missing.

## Semantics

- A character's class is its break property, whether it is an emoji, whether it is pictographic, its conjunct role, its
  column width, and whether it is the emoji selector.
- The column width of a character is 0 for a combining or enclosing mark, a control, a Hangul vowel or trailing jamo, and
  for a format character other than the soft hyphen and a prepend character. It is 2 for the wide and full-width classes
  of the east asian width data, and 1 for every other character, including the ambiguous class.
- The machine is built by exploring the states reachable from the start, and merging states that no sequence of classes
  tells apart. Its rows, the count of states that begin a cluster, and the columns of each state are then encoded.
- The module records its version from the published test file's name, and every table is written with the doc comment
  given for it.
- The tables are asserted to fit their encoding: at most 26 classes, 40 states, and 40 squared blocks.

## Invariants

- The output of `write` is deterministic for a given `DATA`, so `check` after `write` passes.
- `cases` and `write` do not touch files other than the two named above.

## Failures and negative logic

- Nothing is downloaded. The script reads the directory it is given and no other source.
- `check` does not compare the cases program. A change to the published cases needs `cases` to be run again.

## Dependencies and consumers

Reads the root of the repository from its own location. Its module output is read by [[Std Text Grapheme Table]] and
[[Std Text Grapheme]]. Its cases output is a fixture under `test-fixtures/stdlib`.

## Resolved Grill Log

Resolved 2026-12-25.

- **Q:** Why does the script download nothing? **A:** A directory of one version gives the same module every time, so
  `check` is repeatable and a reviewer can rerun it with the same files. A download would tie the committed module to
  whatever a host serves on the day. _Rejected:_ fetching the data at run time.
- **Q:** Why are states merged? **A:** States that answer every continuation alike are one state, so the stored machine
  is the smallest one for the rules. _Rejected:_ one state per prefix, which would store every prefix.
- **Q:** Why are the classes written as capital letters and the states as digits? **A:** The script writes states and
  block numbers as characters from `0` on, and classes from `A`, none of which a text literal escapes. _Rejected:_ an
  escape per entry.

## Tuple parts and array items (#1408, #1409)

`begin` no longer takes a `fresh` argument. Every cluster start is fresh, so the state that the argument selected is always the fresh one (#1407).

## Referenced by

[[Std Text Grapheme]] · [[src/scripts/_MOC]]
