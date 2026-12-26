---
type: module
path: "@root/src/Pudu/Repl/Complete.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.9
tags: [module, medium]
aliases: [Repl Complete]
---

# Repl Complete

## Purpose

Decide what completes at the cursor when the answer follows from the text alone: a colon command, a `:show` topic, a `:set` flag, a filename, or a name from the session's pool. Program entries are decided by [[Repl Suggest]], which asks the language server's engine.

## Interface

### Signatures

```haskell
data CompletionSource = CompletionSource { sourceSessionNames :: ![Text] }
completionsFor :: CompletionSource -> Text -> Text -> [Text]
wantsFilename :: Text -> Bool
isNameCharacter :: Char -> Bool
keywordNames :: [Text]
```

### Governance

- Completion is a pure function of the text before the cursor, the word under it, and the names the session holds. It performs no IO, which is why it is testable without a terminal.
- A word that starts the line with `:` completes commands; a `:` anywhere else is ordinary text and completes nothing.
- Filenames are wanted after the commands whose argument is a path: `load`, `edit`, `save`, `script` and `cd`.
  A command is matched by its whole name or an abbreviation, through `commandNamed`, so `:sa` and `:e` also
  complete a filename once a space follows them.
- Topics are completed after `:show` (`bindings`, `declarations`, `imports`, `settings`), and flags after `:set` and `:unset`: `+t`, `+s`, `+trunc`, and the setting names `prompt`, `continuation`, `editor` and `args`.
- After `:list` and a space, the session's own names are offered and no keyword is. `:list` shows a declaration
  of the session, so a keyword is never an answer there.
- The argument of a command is chosen by the command the typed name resolves to, through one table keyed by full command name. An abbreviation completes for the command it resolves to: `:s ` completes for `:search`, so it offers the names `:search` takes and not the topics of `:show`; `:sho ` completes the topics.
- The table: `:list` offers the session's names; `:uses`, `:doc`, `:info` and `:search` offer the names a declaration stands behind (the implicit prelude's values, the wired-in and prelude types, and the session's names); `:kind` and `:instances` offer the types; `:show` offers its topics; `:set` and `:unset` offer the flags. No keyword is offered by any of these commands, since none of them answers a keyword.
- A command with no entry in the table completes from the whole name pool after its space. The path commands are the exception, since the caller answers their filenames.
- `:browse` completes no module here. The module names an import or `:browse` can reach are answered by
  [[Repl Suggest]] from the module catalog, so no hand-written list of standard modules is kept in this module.
- Program entries are not completed here. Their members, imported names and module names are answered by [[Repl Suggest]].
- The name pool is assembled rather than fixed: the closed keyword vocabulary in `keywordNames`, [[Semantic Prelude]]'s wired-in types, the implicit prelude names, and whatever the session declared or bound. A declaration made at the prompt is therefore completable on the next line.
- Results are sorted and duplicate-free, so the same prefix always offers the same list in the same order.

### Linkage

- **Requires:** [[Repl Command]], [[Semantic Prelude]], [[Token]].
- **Consumed by:** [[Pudu REPL]], [[Repl Suggest]].

## Algorithm

Classify the cursor position, then filter the appropriate candidate list by the word's prefix and sort what remains.

## Negative Logic (Prohibited Paths)

- No IO, no filesystem access, no evaluation, no ranking heuristics, and no completion of names the session cannot actually see.
- No member completion. A name after a dot is never answered from the pool, because the pool holds no types.

## Edge Cases

- An empty word offers the whole pool, which the terminal displays as a candidate list rather than inserting.
- A prefix with no match offers nothing rather than falling back to a wider search.

## Depth

DEPTH 0.40 (MEDIUM). It hides cursor classification and pool assembly behind one call, and keeps both out of the IO loop.

## Grill Log

- **Q:** Should completion query the compiler on every keystroke? **A:** No; the session's names are refreshed after each accepted entry and read from there. _Rationale:_ a Tab press must be instant, and recompiling the session to answer one is work the loop already did. _Rejected:_ compiling on every keystroke or inside this module's completion function. [[Repl Suggest]] now checks the entry when Tab is pressed, since a member list needs the receiver's checked type; this module still answers names without compiling.
- **Q:** Should a completed name get a trailing space? **A:** Only a command does. _Rationale:_ a command is followed by an argument, while a function name is usually followed by `(`, and an inserted space would have to be deleted. _Rejected:_ a space after every completion.
- **Q:** Why offer topic completions for `:show` and flag completions for `:set`? **A:** Discovering session state topics and flags directly via Tab accelerates workflow and eliminates guesswork. _Rationale:_ interactive ergonomics. _Rejected:_ leaving command arguments uncompleted.
- **Q:** Why was the hand-written list of standard library modules removed? **A:** It named 40 of several hundred modules, so `:browse <Tab>` looked complete while missing most of the library. _Rationale:_ the module catalog reads every module an import can reach, so the list now comes from the same source as the import completion in [[Repl Suggest]]. _Rejected:_ extending the hand-written list, which would drift again with each new module.
- **Q:** Why do filenames complete after abbreviated commands and after `save`, `script` and `cd`? **A:** The
  commands that take a path are one set, and the prompt accepts an abbreviation for each of them. _Rationale:_
  completion follows what the command reads, so `:sa ` offers files as `:save ` does. _Rejected:_ matching the
  typed command as a raw prefix of `load` and `edit`, which missed `save`, `script` and `cd` and offered
  nothing for `:sc` or `:c`. (refs #1296)
- **Q:** Why is the argument chosen from the resolved command rather than from the typed word? **A:** `:s` resolves to `:search`, which takes names, and `:show` takes topics. _Rationale:_ the candidates for an argument are those of the command the prompt would run, so an abbreviation offers what its full command offers. Before, `:s ` offered the `:show` topics, which `:search` does not take. _Rejected:_ matching the typed word against the `:show` spelling, which took `:s` for `:show`.
- **Q:** Why does `:list` offer only session names? **A:** `:list` answers a declaration the session holds, so
  a keyword such as `fn` is not an answer there. _Rationale:_ the candidates are what the command can show.
  _Rejected:_ the whole name pool, which offered keywords that `:list` cannot print. (refs #1296)

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]] · [[Repl Command]] · [[Semantic Prelude]] · [[Repl Suggest]]
