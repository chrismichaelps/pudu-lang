---
type: module
path: "@root/test/api-since.mjs"
fidelity: Active
subsystem: "[[Tooling]]"
tags: [test, api, lifecycle, since, gate]
aliases: [API Since Gate]
---
# API Since Gate

## Purpose and interface

Runs a supplied built Pudu executable with `api --json` over every `.pudu` file under `packages/pudu/v0.1/lib/Std` and `packages/pudu/v0.1/lib/Ark`, and requires that every export carries an effective `since`. Usage: `node test/api-since.mjs <pudu-executable>`. Without the executable argument it prints the usage line and exits 2. On success it prints one JSON line with the export count and the undated count, which is 0.

The gate runs in [[Repository Gates]] after the schema-2 lifecycle gate [[test/api-lifecycle]], against the same freshly built optimized executable.

## Algorithm and invariants

1. Walk both library roots recursively and collect every file that ends in `.pudu`.
2. Run `api --json` on the collected paths and parse the result as the index of [[Cli Api]].
3. Discard entries whose `kind` is `derive`. Derive strategies are documentation entries, not declarations, and they carry no `since`.
4. Every remaining entry must have a truthy `since`. An entry whose `since` is absent or empty is listed by `module.name`.
5. The assertion compares the list of undated `module.name` values with the empty list, so a failure names each undated export.

Invariants: the check reads the index the compiler produces, not the source text, so a `since` inherited from a module header is counted as present, the same as a declaration's own attribute. The gate never edits a library file.

## Failure behavior

A non-zero exit from the executable, or output that is not JSON, fails the gate through the thrown error. An undated export fails the assertion and lists each `module.name` in the message. A missing executable argument exits 2 before any file is read.

## Resolved Grill Log

- **Q:** Why check the compiler's index rather than the source text? **A:** The index is what documentation and the language server publish. It already applies module-header inheritance, so a declaration that inherits its `since` from its module passes, and the same rule the editor uses decides the result. A source scan would need its own copy of the inheritance rule.
- **Q:** Why skip derive entries? **A:** A derive strategy is a documentation entry that names a generated implementation. It has no release of its own, so requiring `since` on it would fail every derive without adding a fact a user can act on.
- **Q:** Why list every undated name rather than a count? **A:** A count tells a maintainer that the gate failed, not which declaration to date. The listed `module.name` values give the exact attribute to add.

## Referenced by

[[Repository Gates]] · [[test/api-lifecycle]] · [[architecture/API-LIFECYCLE]] · [[scripts/lifecycle-backfill]]
