---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Suggest.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: MEDIUM
coupling: 4.0
interface_stability: 0.9
tags: [module, medium]
aliases: [Repl Suggest]
---

# Repl Suggest

## Purpose

Decide what completes at the cursor of a program entry at the prompt, by asking the language server's completion engine what may be written there.

## Interface

### Signatures

```haskell
data Suggestions = Suggestions { suggestedWord :: !Text, suggestedNames :: ![Text] }
suggestionsFor :: CompletionSource -> Session -> Text -> IO Suggestions
```

`suggestionsFor` takes the line before the cursor. The completion source supplies the commands and session names. `suggestedWord` is the partial word being replaced, and `suggestedNames` is sorted and duplicate-free.

### Governance

- The entry's unfinished text is placed in the session's assembled buffer by [[Repl Session]] (`entryBuffer`), so the engine sees the entry where the grammar would place it, after the session's imports, declarations and statements.
- The engine is [[Lsp Completion]]'s `completionRepaired`, run over the [[Lsp Analysis]] of that buffer. Completion is therefore decided by the same code that completes in an editor, and the prompt cannot drift from it.
- **After a dot, only the part after the last dot is replaced, and only members are offered:** record fields, implementation methods, built-in methods, and an imported module's exports.
- A receiver whose type is unknown offers nothing.
- Nothing is evaluated. The receiver's type is known only by checking the entry, and checking runs nothing.
- The argument of `:type` and `:time` completes as an expression.
- The name after `import` and the argument of `:browse` complete from the module catalog ([[Lsp Module Catalog]]), so every module an import can reach is offered.
- Elsewhere the engine's answer is joined with the session's name pool from [[Repl Complete]].
- Quoted text offers nothing. [[Lsp Quotation]] finds whether the cursor stands in a string; an interpolation's hole completes as the expression in it, read from the assembled buffer.
- Commands, `:show` topics, `:set` flags and filename positions are not decided here; they remain with [[Repl Complete]], which needs no compiler to answer them.

### Linkage

- **Requires:** [[Repl Complete]], [[Repl Session]], [[Lsp Completion]], [[Lsp Analysis]], [[Lsp Module Catalog]], [[Lsp Quotation]].
- **Consumed by:** [[Pudu REPL]].
- **Verified by:** [[Repl Suggest Spec]].

## Algorithm

Classify the line before the cursor by the unfinished entry it ends. Where the position is a member or an import, ask the engine for the replacement range and the members or modules. Otherwise join the engine's answer with the session's name pool, sort it, and remove duplicates.

## Negative Logic (Prohibited Paths)

- No scanning of the line backwards for a receiver. The receiver is whatever the engine's parse of the assembled buffer says it is.
- No evaluation of the entry, and no names from a snapshot that carries no types.
- No completion of a member whose receiver has no checked type.

## Edge Cases

- At a continuation prompt only the current line is seen, so names bound on earlier lines of the same unfinished entry are not offered.
- A word that matches nothing yields an empty suggestion list and the typed word as the replaced word.

## Depth

DEPTH 0.40 (MEDIUM). It hides buffer assembly and the engine call behind one function, so the prompt holds no completion logic of its own.

## Grill Log

- **Q:** Why use the editor's completion engine instead of extending the prompt's own member completion? **A:** Two implementations had drifted apart, and the prompt's could not complete a named receiver. _Rationale:_ one engine answers both the editor and the prompt, so a name offered in one is offered in the other. _Rejected:_ scanning the line backwards for a receiver, which guesses at the expression the parser would read.
- **Q:** Why compile when Tab is pressed rather than answer from a snapshot of names? **A:** The receiver's type is known only by checking the entry, and checking runs nothing. A snapshot of names holds no types, so it cannot say which members a receiver has. _Rationale:_ a member list is correct only when it is derived from the checked type. _Rejected:_ a snapshot of names, which would offer members that do not apply.

## Change in this branch (#1296)

Against `origin/dev`, this module is new (119 lines). [[Repl Complete]] lost the hand-written list of standard
modules, the `:browse` module position and the member-context helper; those answers now come from this module,
which asks the engine and the module catalog. The command classification in `wantedBy` reads the command's own
parse, so `:type` and `:time` complete an expression and `:browse` completes a module.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]] · [[Repl Complete]]
