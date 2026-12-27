---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Uses.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: MEDIUM
coupling: 5.0
interface_stability: 0.9
tags: [module, medium]
aliases: [Repl Uses]
---

# Repl Uses

## Purpose

Answer `:uses <name>`: list every line of the loaded file and of the entered text that reads a name.

## Interface

### Signatures

```haskell
usesOf :: Session -> Text -> IO (Maybe [Text])
```

`usesOf` returns `Nothing` when the session has no name it can look for, and otherwise the lines that read the name, in the order a reader meets them. The module exports nothing else.

### Governance

- A line is listed only when the compiler resolves a reference in it to a symbol that carries the name. The text is never searched for the spelling, so a comment, a string, or a different symbol with the same spelling is not listed.
- The buffer is the session's assembled text from [[Repl Session]] (`inspectBuffer`), with the resolution of its compile. The compile runs nothing and changes nothing.
- A file line is shown as `path:line  text`, with the line counted in the loaded file and not in the buffer. An entered line is shown as `entered  text`.
- Lines of the loaded file come before entered lines. Each line is listed once.
- **Limits.** Fields and methods are not names the prompt resolves, so they are not looked for. A name local to one function is not looked for: a parameter or a type parameter is never looked for, and a local or a pattern binding is looked for only when an entered statement binds it.
- `Nothing` means the session holds no such name, and the caller reports it as not in scope. `Just []` means the name is in scope and no line reads it.

### Linkage

- **Requires:** [[Repl Session]] (`inspectBuffer`, `LoadedModule`, `Session`), [[Repl Evaluation]] (`sessionFunction`), [[Semantic]] (`Resolution`), [[Semantic Symbol]], [[Source]].
- **Consumed by:** [[Repl Dispatch]].
- **Verified by:** [[Repl Session Lookup Spec]].

## Algorithm

1. Take the buffer and its resolution from `inspectBuffer`. Without a resolution, answer `Nothing`.
2. Find where the entered statements begin: the synthetic function that holds them is found by its header in the buffer, and a binding that starts after that offset is one the prompt made.
3. Keep the symbols that carry the name and are reachable. A parameter and a type parameter are never reachable. A local or pattern symbol is reachable only when its span starts after the entered text begins.
4. Take the buffer line of each reference to a kept symbol, sort the lines and remove duplicates, place each one as a file line or a prompt line, and render it.

The session's imports and the loaded file's header come first in the buffer, so `placeOf` subtracts their lines before it numbers a file line.

## Negative Logic (Prohibited Paths)

- No match by spelling and no search of the file on disk: the loaded text in the buffer is the only source.
- No evaluation, no change to the session, and no answer for a field, a method, or a name local to one function.

## Edge Cases

- A name bound by an entered statement and read by a later entry is listed under each entry that reads it.
- A name that is in scope and read nowhere gives an empty list, which the dispatcher reports as `nothing uses 'name'`.
- A line outside the loaded file's own range, such as the session's imports, is not numbered as a file line and is shown as a prompt line.

## Depth

DEPTH 0.40 (MEDIUM). It hides the buffer, the reference walk, and the placement of each line behind one function; the caller only prints what it returns.

## Grill Log

- **Q:** Why list references from the compiler rather than search the text for the name? **A:** A text search lists a line that holds the spelling in a comment, a string, or a different symbol, and it cannot tell two declarations of one name apart. _Rationale:_ a line is listed only when it reads the symbol the name resolves to. _Rejected:_ a text search of the buffer.
- **Q:** Why are parameters and a function's own locals not looked for? **A:** The prompt cannot write them, so a reader who types the name at the prompt is not referring to them. _Rationale:_ the answer lists only what the reader can refer to. A local bound by an entered statement is a name the prompt can write, so it is looked for. _Rejected:_ listing the uses of every local in the file.
- **Q:** Why does the answer distinguish a name that is not in scope from a name that is unused? **A:** The reader needs to know whether to correct the spelling or to note that nothing reads the name yet. _Rationale:_ the two answers call for different actions. _Rejected:_ one message for both.
- **Q:** Why are file lines numbered in the loaded file and not in the buffer? **A:** The numbers must match `:list`, which numbers the file. _Rationale:_ a reader who jumps to a number from `:uses` finds the same line in `:list`. _Rejected:_ numbering buffer lines, which include the imports the session adds.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]] · [[Repl Dispatch]] · [[Repl Session]]
