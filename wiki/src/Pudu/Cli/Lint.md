---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Lint.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, lint]
aliases: [Pudu CLI Lint]
---

# Pudu CLI Lint

## Purpose and interface

Own `pudu lint`: path discovery, [[Pudu Lint Config]] integration, compiler-warning adaptation, source-local
suppression, human and JSON projection, atomic safe-fix persistence, and exit status. The public
library entry is `runLint`, returning a `LintRun` value instead of terminating the process so CLI
behavior can be tested without a child shell.

Accepted options are `--json`, `--fix`, and repeatable `--allow CODE`; every remaining argument is a
file or directory. Directories are traversed deterministically for `.pudu` files while tool/build
directories and symbolic links are not followed. With no path, the command reports a usage error.

## Configuration and suppression

The nearest `pudu.toml` may contain:

```toml
[lint]
allow = ["W2001", "W7101"]
```

Only registered five-character warning codes are admitted. Malformed lint configuration is a typed command
failure, never silently ignored. CLI allowances extend the project list. Source comments provide
the narrow exceptions `// pudu-lint: allow-file W7101` and
`// pudu-lint: allow-next W7101`; unknown codes or malformed directives are errors. `allow-next`
applies only to the next physical line.

## Output, fixes, and status

Human output reuses the canonical diagnostic renderer. JSON is one array of objects containing
path, scalar offsets, one-based line/column, code, severity, rule, message, help, and a nullable fix
with explicit applicability and replacement. Compiler errors remain present and prevent lint
analysis from pretending an invalid program was checked.

`--fix` writes only `Safe` edits. Each changed file is staged beside the destination and renamed
over it; after persistence the command recompiles and reports the remaining findings. Any compiler
error, configuration error, or unsuppressed finding makes the command unsuccessful. A completely
fixed run succeeds.

Compiler warnings are named by `compilerRules`, a const table from warning code to rule name. `W3005` is `deprecated-use`, `W3006` is `unstable-use` and `W3007` is `missing-since`; all three come from [[Lifecycle Use]]. A `W3007` finding is raised only in a package whose `pudu.toml` sets `[api] since = "required"`, and its allowance is set like any other warning in `[lint] allow`. A code missing from the table falls back to `compiler-` followed by its lowercase spelling. `W3008` is a known warning code, and its rule name is `unknown-receiver`.

## Grill Log

- **Q:** Lint transitive dependencies every time one root is named? **A:** No. _Rationale:_ project
  dependencies and the standard library are not owned by that source argument, and directory mode
  already names each owned file. _Accepted:_ report dependency compile errors, but adapt warnings and
  native rules only for each named root.
- **Q:** Hide malformed suppression as an ordinary comment? **A:** No. _Rationale:_ a misspelled
  exception would make CI policy appear active while doing nothing.
- **Q:** Rewrite a file that still has compiler errors? **A:** No. _Rationale:_ typed equivalence was
  not established. _Rejected:_ best-effort fixes on an invalid tree.
- **Q:** Follow directory symlinks? **A:** No. _Rationale:_ they can escape ownership or form cycles.

- **Q:** Name `W3004` for lint output? **A:** `discarded-value`. _Rationale:_ it states the finding
  without implying the value was a collection, which `W3002` already names.

## Options switched off (#1254)

The options are read through [[Cli Options]], so `-/-name` switches a long option off and still checks its name and value. `--fix` persists through [[Cli Replace]]. Resolved Grill Log: an option kept for later is validated when it is written, so an error cannot wait until it is switched on.

## Referenced by

[[Pudu CLI]] · [[Pudu Lint]] · [[Pudu CLI Lint Spec]] · [[Repository Gates]] · [[Cli Options]] · [[Cli Replace]]

## Clean verdicts (#1258)

Resolved Grill Log: lint asks for a verdict before compiling a file and records one when a file has
no finding, issue or compiler error; the allowed codes given on the command line are part of the
purpose, so a changed code set is a miss. _Rationale:_ a file linted clean under one code set says
nothing about another. _Rejected:_ recording verdicts for files with findings, which would replay
rendered output. See [[Compiler Verdict]]. Files without a verdict are compiled concurrently through [[Cli Judge]], and their results appear in the order of the files.
