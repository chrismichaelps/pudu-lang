---
type: module
path: "@root/test/Pudu/Repl/SessionSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, repl]
aliases: [Repl Session Spec]
---

# Repl Session Spec

## Purpose and interface

Coordinator for the REPL session tests. It re-exports the command, context, and evaluation test groups so the
test runner can reach them through one module, and it assembles the named property list from the functions
those groups export. The list covers command parsing and classification, persistence and rejection, redefinition,
diagnostic location, inspection, description, kinds, completion, static type inspection, loaded offsets, loops,
traits, runtime errors, recursion, control transfer, iteration edges, operators, match, and interactive imports.

The list also takes in the suggestion group ([[Repl Suggest]]) and the prompt group
(`Pudu.Repl.Session.PromptSpec`). The prompt group checks, among other things, that a loaded file's imports are
found from any directory, and that a saved session is named after its file. Its checks are described in
[[Repl Session Prompt Spec]].

Exports `replProperties` and re-exports the three session test modules.

## Grill Log

- **Q:** Why does the coordinator repeat the property names instead of reading them from each group? **A:**
  The runner reports each property under its own name. Keeping the names here means a renamed test shows up
  in one place, which is where a reader looks when a named result changes.

## Referenced by

[[00-INDEX]]
