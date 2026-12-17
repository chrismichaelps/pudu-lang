---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Entry.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: SHALLOW
coupling: 2.0
interface_stability: 0.95
tags: [module, entry, diagnostics, program]
aliases: [Compiler Entry]
---
# Compiler Entry

`entryName :: Text` is the name of the program entry, `"main"`. `entryRefusals :: Module -> [Diagnostic]`
is the pure check that decides whether a checked module can be executed. It returns an empty list when
the module is a program, and otherwise one diagnostic per defect at the span of the name it concerns.

| Code | Severity | Span | Condition | Message and help |
|------|----------|------|-----------|------------------|
| E2020 | error | the module name | no `main` declaration | "`<Module>` has no main function, so there is nothing to run"; help "add `fn main()`, or import `<Module>` from a module that has one" |
| E2021 | error | each `main`'s name | `main` declares one or more parameters | "main takes no parameters"; help "read command-line arguments through Std.Env" |

A parameterless `main` is a program. An `async` `main` is a program too, because the modifier does not
change its arity. Two `main` declarations are already refused as E2001 by name resolution, and a
`const main` is refused by the constant naming rule E1013, so neither is repeated here. A module with
no `main` and no other defect yields exactly one E2020; a library module is valid for `pudu check`,
`fmt`, import and publishing, so the check is never applied to a module that is only checked.

The check is applied only by commands that execute a module: `pudu run`, `pudu explain`, `pudu test`
and `pudu build` (bundle and native executable or mobile application). `pudu test` applies it per file:
a named file that fails reports its diagnostics, while a library found by walking a directory is skipped
with a SKIP line. It runs at the program layer,
after type checking and before evaluation, lowering or bundling. A native mobile static-library package
(a Library packaging with exported functions only) needs no entry and is not checked. See
[[Pudu CLI]] for how each command renders and exits on the refusals.

See [[Compiler Program]] · [[Compiler Pipeline]] · [[Diagnostic]] · [[Compiler Lower]] · [[Pudu CLI]] ·
[[architecture/SEMANTICS]].

## Grill Log

- **Q:** Why is the entry check at the program layer and not inside the checker? **A:** Whether a file has an entry is a property of the program, not of the module. Inside the checker the rule would reject every library, which must check, format and publish without a `main`.
- **Q:** Why not inside each backend? **A:** The backends drifted apart: the native build reported an unrelated E6001 about another function, and the interpreter answered unit with exit 0 and no output. One function shared by every executing command means the interpreter, the native build and the test runner cannot disagree.
- **Q:** Where does the check run relative to other work? **A:** After type checking and before evaluation, lowering or bundling. A program with errors is never run, so an entry refusal is only reached by a module whose meaning is otherwise established.
- **Q:** Why E2xxx for a missing entry? **A:** E2xxx is the names family: a program lacks a required name. E2020 names the missing `main`, and E2021 names the parameter list of a `main` that exists.
- **Q:** Why is a `main` with parameters refused rather than passed arguments? **A:** Command-line arguments are read through `Std.Env`, so the entry takes no parameters. Before this change the interpreter refused such a `main` only at run time (E7003) and the native build accepted it silently; the check now refuses it at the same point for every command.
- **Q:** Are async entries accepted? **A:** Yes. The `async` modifier does not change arity, so an async `main` with no parameters is a program.
- **Q:** Does a library need an entry for the native mobile static-library package? **A:** No. That package exports functions and has no executing entry, so the native build skips the check for it.
- **Q:** What happens to the exit status on refusal? **A:** A refusal renders on standard error and exits with status 1 before anything runs. No partial output, bundle file or native executable is written.
