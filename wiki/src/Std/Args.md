---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Args.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, cli, arguments]
aliases: [Std Args]
---

# Std Args

## Purpose and interface

Command-line parsing against a declared spec, read in one pass.

- `type Arity = Flag | One | Many`; `type Opt = { long, short, arity, help, required }`.
- `type Spec = { program, about, opts, byLong, byShort }`, built by `spec`, then extended by
  `flag`, `value`, `required`, `repeated`.
- `type Args = { flags, values, lists, rest }`.
- `fromCommandLine(spec)`, `parse(spec, given)`.
- Readers: `isSet`, `valueOf`, `valueOr`, `numberOf`, `numberChecked`, `allOf`, `rest`.
- `usage(spec)` builds the help text from the same spec used for parsing.
- `type ArgsError = Unknown(Str) | MissingValue(Str) | Missing(Str) | NotANumber(Str, Str)`.

Accepted forms are `--name value`, `--name=value`, `-n value`, `-nvalue`, and `-abc` for clustered
flags. A bare `--` ends the options. A lone `-` is a value.

## Grill Log

- **Q:** Why are option names indexed once when the spec is built?
  **A:** Scanning the command line once per question costs a full pass per option. The spec indexes
  names into maps, so the command line is read in a single pass with one lookup per argument.
- **Q:** Why does `numberOf` answer nothing for both absent and non-numeric input?
  **A:** A caller with a fallback wants the fallback either way. `numberChecked` is the form that
  reports a non-numeric value as an error.
- **Q:** Why is a lone `-` a value and not an option?
  **A:** Most programs that take a file read `-` as standard input, and treating it as an option
  would remove that.

## Referenced by

[[Standard Library]]
