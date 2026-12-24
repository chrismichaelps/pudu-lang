---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Usage.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, cli, help]
aliases: [CLI Usage]
---
# CLI Usage

## Purpose and interface

The one table of `pudu` commands, their forms and their options. The help screen and the help of
each command are both read from it, so they cannot disagree. [[Pudu CLI Banner]] renders the
sections; `app/Main.hs` asks this module for a command's help and for the reports of unknown
names and options.

Exports:
- `data UsageRow = UsageRow { usageCommands :: ![Text], usageForm :: !Text, usageSummary :: !Text }` — one line of help. `usageCommands` lists the names the line answers to, `usageForm` is the invocation shown, and `usageSummary` is the one-line description.
- `usageSections :: [(Text, [UsageRow])]` — the command groups of the help screen, in display order, each with a heading.
- `commandHelp :: Text -> Maybe Text` — the forms of a command, then its options. `Nothing` for a name the table does not have.
- `refusedCommand :: Text -> Text` — the message for arguments that no command takes. A known command name is answered with "the arguments fit none of its forms" and its forms. Any other name names the nearest command when one is close.
- `unknownOption :: Text -> [Text] -> Maybe Text` — the report for the first argument that starts with `-` and is not a file path. `Nothing` when every argument is acceptable.

## Behaviour

- `--help` or `-h` directly after a command prints that command's help on standard output and exits with status 0.
- After a program path, `--help` and `-h` belong to the program being run, not to `pudu`.
- A known command given no argument where one is required says so, prints its help on standard error and exits with status 1.
- A single argument ending in `.pudu` opens the prompt on that file only when the file exists. Otherwise the command prints "pudu: cannot find <file>" and exits with status 1. The same check applies after `repl`, so `pudu repl <file>` refuses a missing file with the same message and status. The help screen states this as `pudu [repl] [file]`.
- A lone `--` or `-` is not an option. It is passed through as an ordinary argument.
- Arguments that no command takes print the message from `refusedCommand` and exit with status 1. They do not print the whole help screen.

## Invariants and negative logic

- The table is the only text source for command help. No command module carries its own help string.
- Every command the table names has a `commandHelp` entry, and every form it lists appears on the help screen.
- `commandHelp` and `refusedCommand` are pure. Writing to standard output or standard error and choosing the exit status stay in `app/Main.hs`.
- `unknownOption` never reports a path. A file that exists on disk, or an argument that does not begin with `-`, is never an option error.

## Grill Log

- **Q:** Why one table instead of a help text beside each command? **A:** Two texts for one command drift apart; the table is the source of both the help screen and the per-command help.
- **Q:** Why does an unknown command no longer print the whole help screen? **A:** The message would scroll out of view. The message names the nearest command and says that `pudu help` lists all of them.
- **Q:** Why are `ios`, `android` and `plugin` not in the table? **A:** They print their own usage, which lists their subcommands. A table row would duplicate that list.

## Dependencies and consumers

Uses `Data.Text`. Consumed by [[Pudu CLI Banner]] and `app/Main.hs` ([[Pudu CLI]]). Registered in [[Pudu Cabal Manifest]].

## Referenced by

[[Pudu CLI]] · [[Pudu CLI Banner]]
