---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Save.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, repl, save]
aliases: [Repl Save]
---

# Repl Save

## Purpose

Write a prompt session as a module that runs, so that the statements typed at the prompt can be kept
as a file and compiled again.

## Interface

### Signatures

```haskell
renderSavedModule :: FilePath -> Session -> IO Text
```

### Governance

- The saved module holds the session's imports and declarations at the top level, and its statements
  inside an exported `main` that returns `0`.
- A statement that binds a name already bound by an earlier statement opens a nested block, and the
  statements that follow it are written inside that block.
- The module title is taken from the file's base name, with its non-alphanumeric characters removed and
  its first letter capitalised. A name with no such characters is titled `Session`.

### Linkage

- **Requires:** [[Repl Session]], [[Lexer]], [[Pattern]].
- **Consumed by:** [[Pudu REPL]].

## Algorithm

For each statement of the session, lex and parse it inside a block of its own, and collect the names it
leaves bound. Walk the statements in order with the set of names bound so far. A statement whose names
are disjoint from that set is written at the current depth. A statement that shares a name with the set
is written inside a new block, and the rest of the statements are written inside that block.

## Negative Logic (Prohibited Paths)

- No statement is written at a depth where a name it binds is already bound in the same block.
- No statement is evaluated while the module is rendered; the text is produced from the session's source.

## Edge Cases

- A statement that does not parse binds no names, so it is written where it stands.
- A session with no statements renders a `main` that returns `0` and nothing else.

## Grill Log

- **Q:** Why does a name bound again open a nested block instead of being renamed? **A:** A file declares a
  name once in a block, so a second `let` of the same name at the same depth would be refused when the
  saved file is compiled. The nested block keeps each binding visible to the statements that read it,
  and the saved text stays the text the reader typed.
  _Rejected:_ renaming the later binding, which changes what the reader wrote and what later statements
  refer to.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
