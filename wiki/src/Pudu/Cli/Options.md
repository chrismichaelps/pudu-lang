---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Options.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, options]
aliases: [Cli Options]
---

# Cli Options

## Purpose and interface

One reader for the options of `pudu check`, `pudu lint` and `pudu fmt`. A command states its options
as a table from option name to `OptionForm`: `Switch` for an option that stands alone, and `Taking`
for an option that takes a value and may refuse it. `readOptions` answers the settings in the order
they were written, together with the paths.

Options and paths may come in any order. `--` ends the options, and every later argument is a path,
including one that begins with a dash. A lone `-` is a path. An unknown option is refused by name.

`-/-name` writes a long option switched off. It has no effect on the run, but its name must exist,
and a value it takes must be present and valid. An option kept on a command line for later is
therefore still checked today, and a mistake in it appears when it is written.

## Grill Log

- **Q:** Why check an option that is switched off? **A:** It is kept so that it can be switched on
  again, and an error should appear when it is written rather than then.
- **Q:** Why one table for each command and not one for all? **A:** An option means something only
  to the command that has it.

## Dependencies and consumers

[[Pudu CLI]] · [[Pudu CLI Lint]] · [[Cli Options Spec]]

## Referenced by

[[Pudu CLI]] · [[Pudu CLI Lint]] · [[Cli Options Spec]]
