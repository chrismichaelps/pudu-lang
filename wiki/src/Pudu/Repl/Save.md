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
savedModuleName :: FilePath -> Either Text Text
renderSavedModule :: Text -> Session -> IO Saved
```

`Saved` holds `savedText`, the module's text, and `savedOmitted`, the number of the session's statements
the text leaves out.

### Governance

- The saved module holds the session's imports and declarations at the top level, and its statements
  inside an exported `main` that returns `0`. Expressions entered at the prompt are not kept by the
  session, so they are not in the saved module.
- A session that declares its own `main` keeps that `main`. No second `main` is written, the session's
  statements are left out, and `savedOmitted` counts them. `:save` reports the count in its message.
- A statement that binds a name already bound by an earlier statement opens a nested block, and the
  statements that follow it are written inside that block.
- The module name is the file's own name. `savedModuleName` answers the name a file holds: the base name
  when it can name a module, and `Left` with the nearest usable name otherwise. A name can name a module
  when it starts with an upper-case ASCII letter and holds only ASCII letters, digits and `_`. A file
  whose name cannot name a module is refused, and the nearest usable name is suggested to the reader, because
  a module compiled from a file must carry the file's name.
- The nearest usable name drops every character before the first letter, drops the characters that cannot
  name a module, and capitalises the first letter that remains. `my-session` answers `Mysession`, and
  `2026day` answers `Day`. A base name with no letter answers `Session`.
- `renderSavedModule` takes the module name as text and writes it as the module header; it does not derive
  the name from a path.
- `:save` replaces an existing file at the path it is given. The file is written in full, with no merge.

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
- A session that declares its own `main` renders its declarations and imports only, with `savedOmitted`
  equal to the number of statements.

## Grill Log

- **Q:** Why does a name bound again open a nested block instead of being renamed? **A:** A file declares a
  name once in a block, so a second `let` of the same name at the same depth would be refused when the
  saved file is compiled. The nested block keeps each binding visible to the statements that read it,
  and the saved text stays the text the reader typed.
  _Rejected:_ renaming the later binding, which changes what the reader wrote and what later statements
  refer to.
- **Q:** Why does the module name come from the file's name, and why is a file refused rather than renamed
  when its name cannot name a module? **A:** A module compiled from a file must carry the file's name, so
  the saved text compiles as the file it was written to. A name the compiler cannot read as a module name
  is refused, and the reader is given the nearest usable name to save under. _Rationale:_ the name in the
  header and the name on disk stay the same, with no silent rewrite of the file's name.
  _Rejected:_ titling every saved module `Session` or deriving a name the reader did not choose.
  (refs #1296)
- **Q:** Why are expressions left out of a saved module? **A:** The session does not keep them: an
  expression is evaluated and never remembered, so there is nothing in the session to write. _Rationale:_
  a saved module holds only what the session holds, and it compiles to the same meaning. _Rejected:_
  writing each expression as a statement, which would re-run work the reader did not ask to save.
  (refs #1296)
- **Q:** Should `:save` refuse an existing file? **A:** No; it replaces the file. _Rationale:_ saving is
  how the reader writes a session out again after more entries, and a refusal would force a new name for
  every save. _Rejected:_ refusing an existing path or merging into it.
  (refs #1296)
- **Q:** What happens when the session declares its own `main`? **A:** The module keeps the reader's `main`
  and no second one is written, and the statements are left out and counted in `savedOmitted`. Two `main`
  functions in one module would not compile. _Rejected:_ renaming the reader's `main`, which changes a name
  the reader wrote and that other code may call, and refusing to save, which would leave the session with
  no saved form at all. (refs #1296)

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
