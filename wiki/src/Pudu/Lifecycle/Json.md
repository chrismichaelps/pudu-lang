---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Json.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: SHALLOW
coupling: 2.0
interface_stability: 0.8
tags: [module, lifecycle, json]
aliases: [Lifecycle Json]
---

# Lifecycle Json

## Purpose

Encode a lifecycle value as the JSON fields and the one-line summary that the API index, the
documentation JSON and the editor hover all show. The API index ([[Cli Api]]) and the documentation
JSON ([[Doc Json]]) call the same field encoder, so `pudu api --json` and `pudu doc --json` spell a
deprecation the same way for the same declaration. [[architecture/API-LIFECYCLE]] defines the
fields; [[Lifecycle Value]] holds the values.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `lifecycleFields` | `Lifecycle -> [(Text, Text)]` | the `since`, `stability` and `deprecated` fields as encoded values, in emission order |
| `lifecycleSummary` | `Lifecycle -> Text` | one line of the lifecycle for prose; empty when the lifecycle is unannotated |
| `jsonObject` | `[(Text, Text)] -> Text` | an object from encoded values, keys quoted |
| `jsonText` | `Text -> Text` | a quoted JSON string, escaped by [[Json Escape]] |

## Invariants

- `lifecycleFields` emits `since` first, only when declared; `stability` always; `deprecated` only
  when declared. Inside `deprecated`, `since` and `note` are always present and `useInstead` only
  when `@use_instead` is declared.
- Stability encodes as `{"state":"stable"}`, `{"state":"unstable","feature":...}` or
  `{"state":"stabilized","since":...}`. The stabilizing release sits under `stability.since`, which
  is separate from the top-level `since`.
- Every version is rendered by `renderVersion` before encoding.
- `jsonObject` quotes each key with `jsonText`, joins the fields with commas, and writes no spaces.
  Values are already encoded and are inserted as they are.
- `lifecycleSummary` joins its parts with ` · `, in the order `since`, stability, `deprecated`, `use`.
  An absent part is omitted, so an unannotated lifecycle yields the empty text.

## Negative Logic (Prohibited Paths)

- Does not decide whether a lifecycle is shown. Callers check for an unannotated value: the
  documentation encoder omits the `lifecycle` object for one, and the hover adds no line for one.
- Does not read files, consult the removal ledger, or infer `since` from a release tag.
- Does not escape text itself; every string goes through `jsonText`.

## Algorithm

Direct structural encoding of the three lifecycle parts, with each object assembled by `jsonObject`.
`lifecycleSummary` builds the same facts as prose and filters the empty parts out.

## Edge Cases

- A stable declaration with no `since` and no deprecation encodes only `"stability":{"state":"stable"}`.
- An unstable declaration carries its feature name, escaped like any other string.
- A deprecation without `@use_instead` has no `useInstead` key, and its summary has no `use` part.
- A stabilized declaration with a top-level `since` shows both releases, under different keys.

## Depth

SHALLOW: pure encoding over one value. The two callers hold all the policy about when to show it.

## Grill Log

- **Q:** Why one encoder for both the API index and the documentation JSON? **A:** Both describe the
  same declaration. Two encoders would let the deprecation note or a feature name drift between
  `api --json` and `doc --json`. _Rejected:_ each caller encoding its own object.
- **Q:** Why does the one-line summary live beside the JSON fields rather than in the hover? **A:**
  The summary and the fields are two renderings of the same facts, and the wording of a deprecation
  should have one home. _Rejected:_ hover-local formatting that repeats the field logic.
- **Q:** Why no JSON library? **A:** The shape is small and fixed, and it is part of the editor
  contract. This matches [[Doc Json]]. _Rejected:_ a dependency for six functions.

## Referenced by

[[Cli Api]] · [[Doc Json]] · [[Lsp Feature]] · [[Lifecycle Value]] · [[Lifecycle Constants]] ·
[[src/Pudu/_MOC]]
