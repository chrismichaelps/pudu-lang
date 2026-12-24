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
- a word of its own reads the last result, and an entry that does not name it reads nothing
- a saved session that binds a name again compiles, with the repeated binding in a nested block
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
