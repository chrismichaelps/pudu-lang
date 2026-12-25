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
- `type Args = { flags, values, lists, rest, switchedOff }`.
- `fromCommandLine(spec)`, `parse(spec, given)`.
- Readers: `isSet`, `valueOf`, `valueOr`, `numberOf`, `numberChecked`, `allOf`, `rest`.
- `usage(spec)` builds the help text from the same spec used for parsing.
- `type ArgsError = Unknown(Str) | MissingValue(Str) | Missing(Str) | NotANumber(Str, Str) | UnwantedValue(Str)`.

Accepted forms are `--name value`, `--name=value`, `-n value`, `-nvalue`, and `-abc` for clustered
flags. A bare `--` ends the options. A lone `-` is a value.

### Disabled options

An option is switched off in place by a `/` placed after its first dash: `-/-out x`, `-/-out=x`,
`-/o x`, `-/ox`, and `-/abc`, where the slash applies to every flag in the cluster. A disabled option
is read as if it were enabled and consumes the same arguments, so its value must still be present. A
disabled option has no effect on what the readers answer, with one exception: the value given to a
disabled value option, single or repeated, is kept in `switchedOff`, and `numberChecked` refuses it
with `NotANumber` when it is not a number. `numberChecked` never answers that value. `valueOf`, `valueOr`,
`numberOf`, `allOf`, and `isSet` ignore the field. A disabled required option is still missing. A
disabled repetition is kept in `switchedOff` like a single value, but `allOf` leaves it out, and the
other occurrences stay in place. After a bare `--`, and
as an option's value, `-/x` is ordinary text.

`--name=value` on an option that takes no value is refused with `UnwantedValue(name)`. Before this,
the value was discarded and the option was set.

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
- **Q:** Why read an option that has no effect? **A:** A disabled option is there to be switched
  back on, and its arguments must be consumed the same way whether it is on or off. _Rationale:_ the
  parser reads the disabled argument in full, so the next argument is known to be its value or not.
  _Rejected:_ skipping the disabled argument unread, which cannot know whether the next argument is
  its value.
- **Q:** Why does the parser not check that a disabled value is a number? **A:** A spec does not say
  which options are numbers. The program decides that when it asks, through `numberChecked`, so the
  refusal for a disabled value is raised there and not in `parse`. _Rationale:_ the parser has no
  type for an option, so the check belongs to the reader that knows the type. _Rejected:_ a number
  arity in the spec, which would change every declaration to name a kind the parser does not use.
- **Q:** Why one spelling for a disabled option? **A:** The option as written is kept and one character
  is inserted after its first dash. _Rationale:_ a single rule covers every form, including clusters.
  _Rejected:_ a separate prefix per form.
- **Q:** Why refuse `--flag=value`? **A:** `--verbose=false` turned the option on, because the value
  was discarded and the option was set. _Rationale:_ a value given to an option that takes none is a
  mistake the parser can name, so it is refused. _Rejected:_ discarding the value.

## Referenced by

[[Standard Library]]
