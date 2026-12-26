---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Lookup.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Repl Lookup]
---

# Repl Lookup

## Purpose

Answer `:doc`, `:info` and `:instances` from everything a session has loaded: the session's own module, the modules it imports, and the names the compiler provides. A reader asks about a name once and receives the declaration, documentation, or implementations that the session can actually reach by that name.

## Interface

### Signatures

```haskell
data SessionWorld = SessionWorld
  { worldSession :: !(Maybe Module)
  , worldModules :: ![(Text, Module)]
  , worldDocs :: !DocIndex
  }
documented :: SessionWorld -> Text -> [Text]
informed :: SessionWorld -> Text -> [Text]
instancesOf :: SessionWorld -> Text -> [Text]
writtenModule :: SessionWorld -> Text -> Maybe Text
```

The module exports `SessionWorld (..)`, so a caller reads its three fields by name: `worldSession` is the session's own module, `worldModules` the loaded modules with their names, and `worldDocs` the documentation index. `documented` answers `:doc`, `informed` answers `:info`, `instancesOf` answers `:instances`, and `writtenModule` reports the module a written name names, when it names one.

The inputs come from [[Repl Session]], which assembles a `SessionWorld` with `inspectWorld`. Rendering of declarations and implementations reuses [[Repl Describe]].

### Governance

- A name written `alias.name` or `Module.Path.name` is looked up in the module that the alias or the path names. The alias is the one the session's imports declare. A qualified name never falls through to another module.
- A full module path that the session has not imported is compiled for the answer and is not added to the session. The session's imports, declarations and statements are unchanged after the answer.
- A plain name is looked up in two places only: the session's own module, and the imports that list that name by name. A module imported whole does not contribute its plain names, because the session cannot write those names without a qualifier.
- A name the compiler provides, such as `print`, answers with the type the checker gives it. Provided names are not declared in any loaded module, so they are reported from the compiler's own tables.
- A provided type, such as `Option`, answers with its cases and its built-in methods. The cases come from the checker's constructor table and the methods from the evaluator's method table, so both answers match what a program can call.
- `instancesOf` lists the implementations of every loaded module, and each entry names the module it comes from. An implementation counts only in a program that loads its module, so the list follows the session's imports and does not include modules the session has never loaded.
- For a provided type with no parameters, the answer also carries the markers `Copy`, `Send` and `Sync` when the compiler grants them to that type. A type that is not granted a marker is not listed under it.
- Every answer is produced from the same loaded modules and the same compiler tables that submission uses. A lookup never runs the program and never changes the session.

### Linkage

- **Requires:** [[Repl Session]], [[Repl Describe]], [[Syntax Tree]], [[Syntax Name]], [[Name Resolution]], [[Eval Context]].
- **Consumed by:** [[Repl Dispatch]].

## Algorithm

Split the written name at its last dot. A qualified name resolves its prefix to a module from the session's imports or from a compile of a full module path that is not imported yet, then searches that module's declarations. A plain name searches the session's module first and then the whole-name imports that list it. When neither finds the name, the compiler's provided tables are consulted in the order constructors, effects and markers, then the evaluator's method table for the built-in methods of a provided type. `instancesOf` walks the loaded modules in import order and renders each implementation through [[Repl Describe]].

## Negative Logic (Prohibited Paths)

- No search of every loaded module for a plain name. A module's private imports would answer for names the session cannot write.
- No answer from a module that is not loaded and not named by the written path.
- No listing of an implementation from a module the session has not loaded, even when the module exists on disk.
- No change to the session. A full module path compiled for an answer is discarded after the answer.
- No marker reported for a provided type that the compiler does not grant it.

## Edge Cases

- A qualified name whose alias is unknown is reported as unknown; the lookup does not guess the module.
- A name both declared in the session and provided by the compiler answers with the session's declaration, matching the shadowing that submission applies.
- A full module path that does not exist reports the module as not found, with the path as written.
- A provided type with parameters lists its cases and methods but no markers, because a marker grant depends on the arguments the type receives.
- A module imported with a name list shows only the names it lists to a plain-name lookup, and all of its implementations to `instancesOf` when it is loaded.

## Depth

DEPTH 0.50 (MEDIUM). Three lookups share one resolution order over the session's modules and the compiler's provided tables; the qualification rule carries most of the logic.

## Grill Log

- **Q:** Where do provided names come from? **A:** The checker's own tables of constructors, effects and markers, and the evaluator's method table. _Rationale:_ a builtin added later is described without another edit to the prompt, because the answer reads the same tables the checker and evaluator read. _Rejected:_ a hand-written list of builtin names in the prompt, which would fall behind each new builtin.
- **Q:** Why not search every loaded module for a plain name? **A:** A module's private imports would answer for names the session cannot write. _Rationale:_ the answer must describe what the reader can call. A name reachable only through another module's private import is not something the session can use, so reporting it would describe a program the reader cannot write. _Rejected:_ a search over all loaded modules for a plain name.
- **Q:** Why show traits only from loaded modules? **A:** An implementation counts only in a program that loads its module; importing Std.Order makes its implementations appear. _Rationale:_ `:instances` answers "what applies here", and an implementation in a module the session has not loaded does not apply to any entry the session accepts. _Rejected:_ listing every implementation in the standard library, which would name implementations that no entry can reach.
- **Q:** Should a qualified name fall back to a plain-name search when the alias is unknown? **A:** No. _Rationale:_ the qualifier is the reader's statement of which module the name belongs to; a fallback would answer for a different name in a different module. _Rejected:_ a fallback search in the session module.
- **Q:** Should a full module path that is not imported be added to the session? **A:** No. _Rationale:_ an answer must not change what later entries compile against. The module is compiled for the answer and then released. _Rejected:_ importing it implicitly, which would alter the session after a question.

Resolved Grill Log (#1277): the session world keeps its own text and each loaded module's text, and `:info` answers a template from those texts. _Rationale:_ a checked template no longer shows what was written. _Rejected:_ reading templates from the checked tree.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]] · [[Repl Describe]] · [[Repl Session]] · [[Repl Dispatch]]
