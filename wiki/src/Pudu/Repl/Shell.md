---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Shell.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: SHALLOW
coupling: 1.0
interface_stability: 0.85
tags: [module, shallow]
aliases: [Repl Shell]
---

# Repl Shell

## Purpose

Run host commands from the prompt, change the working directory, and split an argument line into words.

## Interface

### Signatures

```haskell
runShell :: Text -> IO [Text]
changeDirectory :: Text -> IO Text
argumentWords :: Text -> Either Text [Text]
quotedText :: Text -> Text
```

### Governance

- `:!` runs a command with the system shell and reports a non-zero exit. The text goes to the shell as typed; this module does not interpret it.
- `:cd` changes the working directory and expands a leading `~` to the home directory.
- `argumentWords` splits an argument line into words, honouring single and double quotes. An unclosed quote is an error, not a silent split.
- Only `:main` and `:set args` split words. Other commands take their argument as text.

### Linkage

- **Requires:** [[Repl Context]].
- **Consumed by:** [[Repl Dispatch]], [[Pudu REPL]].

## Algorithm

`:!` passes the argument to the system shell and reads the exit status. `:cd` expands a leading `~` and changes the directory. `argumentWords` scans the line once, toggling quote state, and splits on unquoted spaces.

## Negative Logic (Prohibited Paths)

- No expansion of variables, globs or pipes in `argumentWords`; those belong to the shell.
- `:!` never edits the session, and a failing command leaves the session unchanged.

## Edge Cases

- An unclosed quote answers an error that names the quote.
- Empty quotes produce an empty word, so `""` passes one empty argument.
- A `~` not at the start of a word is left as written.

## Depth

DEPTH 0.3 (SHALLOW by intent). Process execution and a word splitter; no session logic.

## Grill Log

- **Q:** Does `:!` interpret its argument? **A:** No, the text goes to the shell as typed. _Rationale:_ the reader expects the shell's own rules, and a second interpreter would disagree with the shell on quoting and expansion. _Rejected:_ splitting the argument into words before the shell sees it.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
