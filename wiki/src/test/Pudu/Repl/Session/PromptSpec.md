---
type: module
path: "@root/test/Pudu/Repl/Session/PromptSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl, prompt]
aliases: [Repl Session Prompt Spec]
---

# Repl Session Prompt Spec

## Purpose and interface

Tests for what the prompt reader does with entries it has accepted: bindings made again, the last
result, and the commands that read, list and save. The spec checks that:

- a prompt binding may be made again, and each read sees the binding current at its entry, so a function
  defined earlier keeps the value it was defined over
- a name repeated inside one prompt statement is still refused
- the last result answers to `it` without running its expression again, and is refused once its expression
  means something else in the present session
- a word of its own reads the last result, and an entry that does not name it reads nothing. A declaration
  of the word (`let it = 3`, `fn f(it: Int)`), a record label (`P{it: 1}`) or a member (`p.it`) does not read
  the last result, while `let it = it * 2` does
- when the last result can no longer be named, an entry that means something without it goes on, and any
  other entry that reads it is refused
- a saved session that binds a name again compiles, with the repeated binding in a nested block
- a saved session keeps the main it declares
- a saved module is named after its file: `savedModuleName` answers `Notes` for `work/Notes.pudu`, and the
  nearest usable name for a file whose name cannot name a module (`my-session.pudu` answers `Mysession`,
  `2026.pudu` answers `Session`, `2026day.pudu` answers `Day`), which the save refuses with that suggestion
- a loaded file's imports are found from any directory: a file loaded from one directory imports a sibling
  module, and the session then calls it, though the working directory holds no such module
- prompt commands parse beside the ones before them
- argument words keep quoted spaces and refuse an open quote
- settings with a value are set and restored
- `:list` shows a declaration with what introduces it
- waiting lines are read in order and end an open entry
- a text nested past the depth limit is refused, and the lines waiting with it are dropped

Exports `promptProperties`, a list of named properties the spec runner checks.

## Grill Log

- **Q:** Why do the entries run against retained values? **A:** The prompt keeps the values an entry produced
  so that a later entry reads what the reader saw. The test submits entries in sequence with the same
  evaluation context, as the running prompt does.
- **Q:** Why is a saved session checked by compiling it? **A:** A saved file is only useful if it compiles
  again, so the test renders the session and compiles the result rather than comparing its text.

## Referenced by

[[src/test/_MOC]] · [[Repl Session Context Spec]]
