---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Api.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 1.5
interface_stability: 0.8
tags: [module, cli, api, lifecycle]
aliases: [Cli Api, API Index]
---

# Cli Api

## Purpose

Render the exported API of the program roots as one JSON document, the output of `pudu api --json`. Schema 2 adds, to each export, its documentation shape and its effective lifecycle, and it lists the members of each exported type with their own lifecycle. Schema 1 readers keep working because `version`, `module` and `name` keep their places. [[architecture/API-LIFECYCLE]] defines the lifecycle fields; [[Lifecycle Value]] holds the values and [[Lifecycle Collect]] builds the table this module reads. The command entry point is `apiPaths` in [[Pudu CLI]], which compiles the files and calls `apiIndex` only when no program has errors.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `apiIndex` | `Text -> [ProgramResult] -> Text` | the version and the programs, rendered as one schema-2 document on one line |
| `apiCheck` | `Text -> Text -> Either Text (Text, Bool)` | the baseline text and the current text, as the findings report and whether the verdict fails |

## Compatibility output

`apiCheck` backs `pudu api check --baseline <index.json> <files>`. It parses both documents, compares them with [[Lifecycle Compat]], and returns the report and a failure flag. The report is one line per finding, in path order, then one verdict line. Each finding line is three tab-separated fields:

```
<class>	<Module.name>	<message>
verdict	<class>
```

`<class>` is one of `patch`, `minor`, `breaking` or `since-rewritten`. The verdict is the highest class present, and `patch` when there are no findings. The flag is true when the verdict is `breaking` or `since-rewritten`, and the command then exits with a failure status. A baseline or current text that is not JSON yields `Left` with `the baseline is not a JSON document` or `the current index is not a JSON document`, and the command reports that and fails before any finding is written.

## Document shape

```
{"schema":2,"version":"<version>","exports":[<export>, ...]}
```

Each export of a program root is an object with these fields, in this order:

| Field | Present | Content |
|---|---|---|
| `module` | always | the owning module's name |
| `name` | always | the exported symbol's name |
| `shape` | when the documentation index has an entry with the same module and name | that documentation entry, encoded by [[Doc Json]] |
| `since` | when declared | the release that introduced the declaration |
| `stability` | always | `{"state":"stable"}`, `{"state":"unstable","feature":...}` or `{"state":"stabilized","since":...}` |
| `deprecated` | when declared | `since` and `note` always; `useInstead` only when `@use_instead` is declared |
| `members` | always, possibly empty | one object per lifecycle entry of the owner, each with `name`, `since` (when declared), `stability` and `deprecated` (when declared) |

An exported `template` is an export like any other, with its `shape` and its lifecycle. It binds no
symbol, so its shape and lifecycle come from the documentation index entry for the template
([[Doc Index]]), matched by module and name, rather than from the resolution.

After the exports, the derive strategies of the program that are exported are appended. Each is the documentation entry of its strategy, with top-level `kind` `"derive"`.

## Invariants

- The output is a single line of JSON. Every string is written by `jsonText` ([[Lifecycle Json]]), which escapes it through [[Json Escape]], and every version is rendered by `renderVersion`. The module no longer keeps its own object, lifecycle or string helpers.
- The exports of a program are exactly the symbols of the resolution of its root. A program whose root is absent, or whose compile result is missing, contributes nothing.
- An export without a lifecycle entry is reported as unannotated: stable, with no `since` and no `deprecated`. The table key is the top-level name.
- `members` comes from the table entries keyed by the owner's name. The list is in the table's key order, which is name order within one owner.
- An export that has no documentation entry carries no `shape` field. It is never given an empty or invented shape.
- Derive strategies carry the documentation entry shape of `doc --json`. They have no `stability` and no `members`, so a reader must branch on `kind` before reading lifecycle fields.

## Coverage law

Every name a module's source exports appears in `pudu doc --json` and in `pudu api --json`. A test reads
the exported names from the source tokens of every standard library module, independently of the
parser's declaration forms, so a new module or a new declaration form is covered without editing a list.
The test compares the token-derived names with the names both commands report.

## Negative Logic (Prohibited Paths)

- Does not read `lifecycle.json` and does not consult the removal ledger. Removed names are not listed.
- Does not infer `since` from release tags. A declaration without `@since` has no `since` field.
- Does not emit tombstones or entries for declarations the resolution does not export.
- Does not run the compiler. It receives finished programs, and `apiPaths` refuses to call it when any program has errors.
- Does not emit a `kind` field on ordinary exports, because the kind is carried by `shape`.

## Algorithm

1. For each program, read its root module name. A program without a root or without a compile result yields no exports.
2. Index the documentation entries of the program whose module is the owner, keyed by name.
3. Build the lifecycle table of the root module from its header attributes, its attributes and its declarations.
4. For each resolved export symbol, emit the export: its module and name, the shape when the index has one, the top-level lifecycle, and the members of the table that belong to the export's name.
5. Append the exported derive strategies of the owner's documentation entries.
6. Join all programs' entries with commas inside the `exports` array, and prefix the schema and version.

## Edge Cases

- A type's members appear under the export of that type only. A member of a type that is not exported is not listed.
- A value export and a type export that share a name both receive the same members, because the table key is the name. The member list then repeats for both.
- A stabilized lifecycle is rendered with the stabilizing release under `stability.since`, which is separate from the top-level `since`.
- Members have no `shape` and no declaration index.

## Depth

Medium: one pure rendering pass over the resolution, the documentation index and the lifecycle table. The shape is encoded by [[Doc Json]] and the lifecycle fields by [[Lifecycle Json]], so the bytes match `pudu doc --json` for the same declaration.

## Known gap

Members are listed in name order, not declaration order, and carry no index. Declaration order and an index are the pending part of API-LIFECYCLE phase 6. Readers that depend on field or variant order must use `pudu doc --json`, which keeps source order.

## Grill Log

- **Q:** Why does the export reuse the documentation entry as its `shape` rather than encode a new signature description? **A:** The documentation index already computes each signature, its comment and its span. A second encoder would describe the same declaration twice and the two could drift. Reusing the entry means one description of a signature exists, and a consumer of `doc --json` reads the same bytes here.
- **Q:** Should the coverage test read names from the parser's declaration forms? **A:** No, from the
  source tokens. _Rationale:_ a list of declaration forms is the list that goes stale when a form is
  added, and the test would pass while the new form was missing from the output. _Rejected:_ a test
  that enumerates the parser's declaration constructors.
- **Q:** Why do `module` and `name` stay top-level rather than move under `shape`? **A:** Existing readers address an export by module and name: `scripts/api-lifecycle.py`, and the website normalizer, which keeps only module and name from this output. Moving them would break those readers for no gain, so the schema number, not the layout, marks the change.

## Referenced by

[[Pudu CLI]] · [[Cli ReleaseCatalogue]] · [[Doc Kind]] · [[architecture/API-LIFECYCLE]] · [[Doc Json]] · [[Lifecycle Json]] · [[Lifecycle Collect]] · [[Lifecycle Value]] · test/api-lifecycle · test/derive-index · [[Lifecycle Compat]] · test/api-check · [[src/Pudu/_MOC]]
