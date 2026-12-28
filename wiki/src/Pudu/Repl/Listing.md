---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Listing.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: SHALLOW
coupling: 2.0
interface_stability: 0.85
tags: [module, shallow]
aliases: [Repl Listing]
---

# Repl Listing

## Purpose

Show the source the reader is working on, with line numbers, and the declarations within it.

## Interface

### Signatures

```haskell
listSource :: Session -> Text -> IO [Text]
```

The module answers the forms of `:list`. It has no exported data of its own beyond what `Repl Dispatch` calls.

### Governance

- `:list` shows the loaded file with line numbers.
- `:list 12` shows the lines around line 12.
- `:list name` shows the declaration of that name from the loaded file or the session.
- `:list Module.name` shows the declaration from an imported module.
- Every form reads the text that was compiled, not the file on disk, so a file edited after loading shows what is actually running.

### Linkage

- **Requires:** [[Repl Session]], [[Repl Context]].
- **Consumed by:** [[Repl Dispatch]].

## Algorithm

Take the compiled text held by the session. For a line number, print the window around it with numbers. For a name, find its declaration in the compiled text and print that declaration. For a qualified name, read the imported module's compiled text and find the declaration there.

A declaration made at the prompt has no module line. Its text is read below a one-line header (`module Entry`), and that header is not counted: the first line of the entry is line 1. Module files are read as they are. The stored entry itself does not change.

## Negative Logic (Prohibited Paths)

- No read from the disk for a loaded file; the compiled text is the only source.
- No change to the session.

## Edge Cases

- A name with no declaration reports that it is not declared, and names the places searched.
- A line number past the end of the file prints the last lines and says so.

## Depth

DEPTH 0.3 (SHALLOW by intent). Lookup and printing over text the session already holds.

## Grill Log

- **Q:** Why read the compiled text rather than the file? **A:** The reader asks what is running. _Rationale:_ a file edited after loading differs from the code the session compiled, and listing the file would show code that does not run. _Rejected:_ reading the file from disk at each `:list`.

Resolved 2026-12-24, refs #1296.

- **Q:** Why add a header to a prompt entry for reading instead of storing the entry with one? **A:** The stored entry is what `:save` writes and what the reader typed. _Rationale:_ a header in the stored text would appear in saved files and in the reader's own input, so the header is added only to the text that is read, and the line numbers skip it. _Rejected:_ storing each prompt entry with a module line, which changes the saved file.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
