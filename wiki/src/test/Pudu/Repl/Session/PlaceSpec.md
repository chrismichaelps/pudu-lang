---
type: module
path: "@root/test/Pudu/Repl/Session/PlaceSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl, prompt]
aliases: [Repl Session Place Spec]
---

# Repl Session Place Spec

## Purpose and interface

Tests for where the prompt puts its reports and what it does with `?`, imports and templates. The spec checks that:

- a report made by an entry marks what was typed, so a mismatch in `xs.push("a")` after `let xs = [1, 2]` marks `"a"`, and a `return` at the prompt marks the entry
- a prompt entry may use `?` on `Option` or `Result`, and an entry that stops at `?` on a failure is refused with E7001 and binds nothing
- the same import typed again is accepted and changes nothing, and a different module under the same alias is refused
- `:info` shows a template as written, and a name that is not a template is answered as missing
- unsolved types shown together are named in the order they are read, and a declared parameter name is passed over

Exports `placeProperties`, a list of five named properties the spec runner checks.

## Grill Log

- **Q:** Why check marks by the text they cover rather than by line? **A:** A report that marks the wrong argument or the wrong entry is a defect that a line number would hide. The spec compares the text before and under each mark. _Rationale:_ the reader acts on the marked text. _Rejected:_ comparing line numbers.
- **Q:** Why run the entries in sequence with one evaluation context? **A:** The prompt keeps the values an entry produced for later entries. A single-entry test would not reach the propagation and import behaviour that depends on earlier entries. _Rationale:_ the spec runs the same path as the running prompt.

## Referenced by

[[src/test/_MOC]] · [[Repl Session Prompt Spec]]
