---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Setting.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, repl, settings]
aliases: [Repl Setting]
---

# Repl Setting

## Purpose

Apply the `:set` and `:unset` commands to the settings a prompt reader keeps, so that each setting is
named in one place and a new one is a new row.

## Interface

### Signatures

```haskell
changeSetting :: IORef ReplSettings -> Text -> Bool -> IO [Text]
```

### Governance

- Every setting is a row of one constant table keyed by its name. A setting is either a switch, which
  takes the wanted state, or a valued setting, which takes the words after its name.
- `:set` and `:unset` on a switch write the wanted state. On a valued setting, `:unset` restores the
  value a session starts with, and `:set` writes the words given. Words that are missing are answered
  with a usage line.
- An unknown name is answered with the list of known settings and changes nothing.
- A `+` before a name is ignored, so `:set +t` and `:set t` write the same setting.

### Linkage

- **Requires:** [[Repl Options]], [[Repl Shell]].
- **Consumed by:** [[Repl Dispatch]], [[Pudu REPL]].

## Algorithm

Split the argument into a name and the rest of the line. Look the name up in the settings table. For a
switch, apply its change to the record. For a valued setting, apply its change to `Nothing` when unsetting,
or to the words the argument splits into when setting. A failed split is answered with its message and the
record is left as it was.

## Negative Logic (Prohibited Paths)

- No setting is changed by a name that is not a row of the table.
- No setting is written by a command that gives it no words when it needs words.

## Edge Cases

- A valued setting given an open quote in its words is answered with the split's message.
- A switch given words after its name ignores them.

## Grill Log

- **Q:** Why is every setting a row of one table rather than a branch per name? **A:** The completion list,
  the unknown-name answer and the reader's record all follow from the same names. A branch per setting would
  repeat the name in each place, and the answers would drift apart as settings are added.
  _Rejected:_ a chain of conditionals on the name, which needs a change in three places for one setting.
- **Q:** Why does `:unset` restore a value rather than clear it? **A:** A prompt setting such as the prompt
  text has a default that the reader should return to, and the default is taken from the same defaults record
  a session starts with, so the two cannot disagree.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
