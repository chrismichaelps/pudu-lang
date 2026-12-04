---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Compat.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.6
depth_status: MEDIUM
coupling: 0.5
interface_stability: 0.7
tags: [module, lifecycle, api, compatibility]
aliases: [Lifecycle Compat, API Compatibility]
---

# Lifecycle Compat

## Purpose

Classify the difference between a baseline schema-2 API index and the current one. Each difference becomes a finding with a release class: `Patch`, `Minor`, `Breaking` or `SinceRewritten`. The verdict of a comparison is the highest class present. [[Cli Api]] renders the findings for `pudu api check --baseline <index.json> <files>`. [[architecture/API-LIFECYCLE]] defines the rules in section D.10; this module implements the subset listed under Implemented rules below.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `Change` | `Patch < Minor < Breaking < SinceRewritten` | the release class of one finding, ordered by severity |
| `Finding` | record `{findingChange, findingPath, findingMessage}` | one difference: its class, the `Module.name` path of the export, and a message |
| `compareIndexes` | `Json -> Json -> [Finding]` | the findings of the current index against the baseline, sorted by path |
| `verdict` | `[Finding] -> Change` | the highest class among the findings, or `Patch` when there are none |

The two `Json` arguments are documents parsed by [[Lsp Json]]. The baseline is the first argument.

## Implemented rules

| Difference | Class | Message |
|---|---|---|
| Export present in the baseline, absent now, not unstable in the baseline | `Breaking` | `removed` |
| Export absent from the baseline, present now, not unstable now | `Minor` | `added` |
| Export unstable in the baseline and stabilized now | `Minor` | `stabilized` |
| `shape.signature` differs between baseline and current | `Breaking` | `signature changed` |
| `deprecated` absent in the baseline and present now | `Minor` | `deprecated` |
| `since` present in both and different | `SinceRewritten` | `E3112: since <old> became <new>` |

A current export that is unstable yields no finding of any class. A baseline export that is unstable and is still unstable yields no finding.

## Invariants

- Exports are keyed by `module + "." + name`. An entry whose `kind` is `derive` is skipped, so derive strategies never produce findings.
- An entry without a string `module` or `name` is not keyed and is skipped.
- A key present in both indexes is compared by `changed`. A key present in only one index is a removal or an addition.
- A stabilization is recognized only when the baseline stability is `unstable` and the current stability state is `stabilized`. The check reads `stability.state`, not a separate field.
- `since` is compared only when both indexes carry it. A baseline export without `since` that gains one produces no finding.
- `deprecated` is reported only when it appears. An existing deprecation that changes its note or release produces no finding.
- The `SinceRewritten` message begins with the code held in [[Lifecycle Constants]] (`sinceContradicted`, E3112).
- The result list is sorted by path. Findings with the same path keep their generation order, which is removal, addition, then the per-export order of `changed`.
- `verdict` of an empty list is `Patch`.

## Negative Logic (Prohibited Paths)

- Does not read source files. Every input is an index produced by `pudu api --json`.
- Does not judge a change whose export is unstable in the current index. Such a change is outside the compatibility promise.
- Does not raise `Breaking` for a removal that the release window would permit, and does not check the window. A stable removal is breaking regardless of its ledger entry.
- Does not compare members. Member lists in the index are not read by this module.
- Does not decide whether the release bump matches the verdict. That check belongs to the release process, not to this module.
- Does not fail on its own. The caller in [[Cli Api]] decides the exit status from the verdict.

## Algorithm

1. Build the export map of each index: keep entries that are not `derive`, have a `module` and a `name`, and key them by `module.name`.
2. Merge the two maps. A key in both is compared by `changed`. A key only in the baseline yields `Breaking removed` unless the baseline entry is unstable. A key only in the current index yields `Minor added` unless the current entry is unstable.
3. `changed` returns nothing when the current entry is unstable. When only the baseline is unstable, it returns `Minor stabilized` if the current state is `stabilized`, and nothing otherwise.
4. Otherwise `changed` collects, in order, the `since` rewrite, the signature change and the new deprecation. Each check contributes at most one finding.
5. Sort the findings by path and return them. `verdict` takes the maximum class over the findings, with `Patch` as the floor.

## Edge Cases

- A signature absent from both entries is equal (both `Nothing`) and produces no finding. A signature present in only one entry produces `signature changed`.
- An export whose baseline has no `stability` field is treated as stable.
- A `since` that is absent in the current index but present in the baseline produces no finding, because only a pair of values is compared.
- A baseline whose `exports` field is absent or not an array contributes no entries, so every current export is reported as added. A document that is not JSON at all is refused by [[Cli Api]] before this module runs.

## Implemented rules and pending rules

The implemented rows are the ones in the table above. The rules of D.10 that are not implemented are listed here. Each is a pending row, and none of them changes a verdict today.

| Pending rule | Class in D.10 | Why it is pending |
|---|---|---|
| Add or remove a record field, retype a field | breaking | Members are listed only when annotated, so unannotated fields are not in the index |
| Reorder record fields | encoding-visible | Field order is not in the index |
| Add, remove or reorder sum variants, change a payload | breaking, encoding-visible | Variant shapes are not in the index |
| Trait member added with or without a default, removed, or with a changed signature | breaking, minor, flagged | Trait members are listed only when annotated |
| Impl added or removed | minor, breaking | Impl entries are not in the index |
| const value change, const type change | patch, breaking | The index does not record const types or values |
| Change of a derive-read attribute (`@json("id")`, `@binary`, `@column`, `@skip`) | encoding-visible | Attribute arguments are not in the index; requires `--accept encoding` |
| Ledger window for removals: a stable removal before a later release than its `deprecated` version, with a ledger entry | breaking when unmet | The check needs the baseline release and the ledger, which this module does not read |

## Depth

Medium: one merge of two keyed maps, a fixed list of field comparisons and a maximum. It reuses [[Lsp Json]] for parsing and [[Lifecycle Constants]] for the E3112 code.

## Grill Log

- **Q:** Why diff two schema-2 indexes rather than the source of the two versions? **A:** The release artifact is the index. A library release publishes `pudu-api.json`, and a baseline is a file taken from a tag. Source for an old tag is not present in the working tree, and re-running the compiler over an old source would make the verdict depend on the compiler version that reads it. Diffing the published index compares what the release promised with what the current build exposes, and needs only the two files.
- **Q:** Why are encoding-visible changes and member-level rules not implemented yet? **A:** The index lists members only when they carry an annotation, and record and sum member shapes are not in the index. A rule over a field's type or order needs that shape, so a check written now would either miss changes or report them from annotations that are absent. These rules are recorded as pending in the table above and in [[architecture/API-LIFECYCLE]] rather than approximated.
- **Q:** Why does an unstable export produce no finding in the current index? **A:** The stability state is the author's statement that the export is outside the compatibility promise. Reporting its removal or signature change would turn the feature flag into a release blocker and defeat the purpose of unstable.

## Referenced by

[[Cli Api]] · [[Lifecycle Constants]] · [[architecture/API-LIFECYCLE]] · [[test/api-check]] · [[Pudu CLI]]
