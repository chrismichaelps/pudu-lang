---
type: module
path: "@root/test/Pudu/Repl/Session/CommandSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl, command]
aliases: [Repl Session Command Spec]
---

# Repl Session Command Spec

## Purpose and interface

Tests for REPL command parsing, submission classification, tab completion, member completion, trivia
detection, and documentation lookup. The spec checks that:

- commands parse with their full names and unambiguous abbreviations, a prefix resolves to the first
  matching command, and an unknown command keeps its name
- a line that is only whitespace or a line or block comment is a blank entry, while a doc comment is kept as source
- submissions are classified as expressions, statements, declarations, or imports by their leading token; a
  function written as a value is an expression, a named async function is a declaration
- an unfinished line (trailing operator, open block comment, doc comment awaiting its declaration) asks for more input
- completion offers commands only at the start of a line, keywords, wired-in types, prelude names, session
  declarations, filenames after load and edit, show topics, setting flags, and standard module names
- an abbreviated command completes its argument as the command it resolves to does: `:sho ` offers the show topics,
  `:s ` offers no topic (it resolves to `:search`, which takes names), and a command that takes names offers no keyword
- a misspelt command names the one command it is one slip from, and a spelling shorter than three letters or with
  no near command names none
- member completion takes the receiver before the dot and types it; a receiver that does not type offers nothing
- each standard collection carries the methods dispatch knows, and every table includes the shared conversion;
  `Int` carries its numeric methods, and a type with no table (`Bool`) offers only `toText`
- trivia detection distinguishes comments and whitespace from statements, expressions, and unclosed comments
- documentation lookup matches a name unqualified and qualified by its module

Exports the listed test functions and `commandProperties`.

## Grill Log

- **Q:** Why is a doc comment treated as source rather than blank? **A:** A doc comment is attached to the
  declaration that follows it, so dropping it at the prompt would lose the documentation the next entry needs.
- **Q:** Why is a prefix of a command resolved to the first match? **A:** Command names are chosen so the
  shortest useful abbreviation is unambiguous, and the order of the table decides the rest. The test pins the
  order so a reordering shows up as a failure.
- **Q:** Why does `:s ` offer no `:show` topic? **A:** `:s` is an abbreviation of `:search`, and the prompt runs the command an abbreviation resolves to. _Rationale:_ the test pins that an abbreviation completes like its full command, so a reordering of the vocabulary shows up as a failure.
- **Q:** Which type stands for one with no method table of its own? **A:** `Bool`. `Int` and `Float64` carry
  the built-in numeric methods, so they no longer serve as the empty case.

## Referenced by

[[00-INDEX]]
