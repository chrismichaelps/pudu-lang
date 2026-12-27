---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Command.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.35
depth_status: SHALLOW
coupling: 1.0
interface_stability: 0.9
tags: [module, shallow]
aliases: [Repl Command]
---

# Repl Command

## Purpose

Parse one prompt line into either a colon command from a closed vocabulary or program text.

## Interface

### Signatures

```haskell
data Command
  = Help
  | Quit
  | Load !Text
  | Reload
  | Reset
  | Browse !(Maybe Text)
  | Edit !(Maybe Text)
  | ShowType !Text
  | ShowTokens !Text
  | ShowAst !Text
  | ShowContext
  | ShowInfo !Text
  | ShowKind !Text
  | ShowInstances !Text
  | ShowSetting !Text
  | ClearSetting !Text
  | ShowState !Text
  | ShowDoc !Text
  | Search !Text
  | BeginBlock
  | EndBlock
  | Shell !Text
  | ChangeDirectory !Text
  | Script !Text
  | Define !Text
  | Undefine !Text
  | Cmd !Text
  | Main !Text
  | List !Text
  | ShowUses !Text
  | Trust
  | Untrust
  | Repeat
  | Unknown !Text
data Entry = CommandEntry !Command | SourceEntry !Text | BlankEntry
parseEntry :: Text -> Entry
commandNames :: [Text]
commandNear :: Text -> Maybe Text
commandHelp :: [(Text, Text)]
```

### Governance

- `:browse` accepts an optional target module name: `:browse` without arguments inspects what the current
  session exports or declares, while `:browse Std.Math` browses the exports of the named library module.
- `:edit` accepts an optional file path: `:edit <file>` edits the specified file, while `:edit` without
  arguments edits the currently loaded file or creates a temporary session scratchpad, triggering an
  automatic reload on exit.
- `:doc` and `:search` carry their argument untrimmed like the other inspection commands: the
  parser does not know what is documented or searchable, and inventing that knowledge here would
  put the vocabulary in two places.

- A leading `:` introduces a command; everything else is program text, and a blank line or standalone comment (`//`, `/* ... */`) is neither, parsing as `BlankEntry`. Documentation comments (`///`) remain `SourceEntry` so multiline declaration blocks can bind them.
- The vocabulary is closed and its order is priority: an abbreviation resolves to the first command it prefixes, and an exact spelling always wins over a prefix.
- An unrecognized command keeps the name that was typed so the session can report it back accurately.
- `commandNear` names the one command a spelling is one slip from, where a letter is wrong, missing or added, or two neighbours are exchanged. It applies only to a spelling of three or more letters, since shorter ones are near every command. It is a suggestion: the parser runs nothing.
- `:` alone is `Repeat`, which runs the last command again. `:!` runs a host command, `:cd` changes the working directory, `:script` and `:cmd` read lines from a file or a text, `:def` and `:undef` manage macros, `:main` runs the program's entry point with the given arguments, `:list` shows source, and `:trust` and `:untrust` manage the working directories allowed to run startup files.
- Parsing is pure and total: it never fails, never performs IO, and never interprets the command's argument.
- `commandHelp` is the single source of the help text, so a command cannot exist without being documented.
- The inspection commands (`:info`, `:kind`, `:instances`, `:uses`) and the state commands (`:set`, `:unset`, `:show`) carry their argument as untrimmed text: the parser does not know which settings or topics exist, and inventing that knowledge here would put the vocabulary in two places.

### Linkage

- **Requires:** [[grammar/haskell]].
- **Consumed by:** [[Pudu REPL]].

## Algorithm

Trim the line, detect `:{` and `:}`, treat single-line comments as blank entries, split a command from its argument at the first space, resolve the name against the priority-ordered vocabulary, and build the command value.

## Negative Logic (Prohibited Paths)

- No IO, no evaluation, no argument validation, and no command whose behaviour depends on session state.

## Edge Cases

- `:` followed by nothing is an unknown command rather than a crash; `:?` is help; an argument keeps its internal spacing.

## Depth

DEPTH 0.35 (SHALLOW by intent). It is a vocabulary and a parser for it; deepening it would move session behaviour into the wrong module.

## Grill Log

- **Q:** Should an ambiguous abbreviation be rejected? **A:** No; first match wins, by declared priority. _Rationale:_ established shortcuts must not break when a new command is added, and a rejection would break them the moment a prefix collides. _Rejected:_ ambiguity errors; alphabetical resolution, which makes shortcuts depend on spelling.
- **Q:** Why add `:edit` and optional module browsing to `:browse`? **A:** Interactive exploration requires browsing standard library modules (`:browse Std.Math`) directly from the prompt, and complex multi-function editing requires round-tripping through `$EDITOR` (`:edit`) with automatic session reload. _Rationale:_ command-level discovery and editor handoff transform the REPL into a productive environment. _Rejected:_ requiring manual file creation and separate `:load` for external edits.
- **Q:** Why parse standalone comments as `BlankEntry`? **A:** Typing a line comment (`// note`) at the interactive prompt should simply return to the prompt without triggering evaluation errors or continuation lockups. _Rationale:_ interactive commentary is expected in tutorial and scratchpad workflows; non-doc comments carry no semantic value alone. _Rejected:_ treating comments as expressions that fail to parse; allowing non-doc comments to enter continuation mode.

- **Q:** Does `:uses` in the vocabulary change an existing abbreviation? **A:** No. `:uses` is placed after `:list` and before `:main`, and every prefix of it (`:u`, `:us`, `:use`) already resolved to an earlier command or to nothing. _Rationale:_ an abbreviation keeps the command it resolved to before. _Rejected:_ placing it first, which would take `:u` from `:undo`.
- **Q:** Why suggest a near command rather than run it? **A:** A misspelt name may be a different command than the one the reader meant to type, and running a command the reader did not type changes the session. _Rationale:_ the reader retypes the name, so the command is run only as the reader wrote it. _Rejected:_ running the near command.
- **Q:** Why are the new commands added after the existing ones? **A:** Priority is the order in the vocabulary, so an established abbreviation keeps the command it resolved to before. _Rationale:_ a new command placed first would take over every prefix it shares with an old one, and a script that typed the old abbreviation would run something else. _Rejected:_ reordering the vocabulary by frequency; rejecting ambiguous abbreviations.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]] · [[Repl Dispatch]]


## Interactive boundary completion

Command parsing recognizes single-line non-doc line comments (`//`) and closed single-line block comments (`/* ... */`) as blank entries. Unclosed block comments and multiline input are passed intact to the lexical trivia classifier. Prefix/suffix comment matching must not discard intervening program text.

Resolved Grill Log: lexer tokens own syntax identity; do not infer it from textual word splitting. Existing source and compiler diagnostics remain authoritative. Closed block comment recognition preserves interactive prompt usability without evaluating trivia. No tests or reviews run.

`:env` is accepted as an alias for `:context`, `:exit` for `:quit`, and `:undo`, `:clear`, `:save <file>`, `:time <expr>`, and `:history` support interactive session rollback, screen clearing, runnable module export, single-expression profiling, and history listing.
