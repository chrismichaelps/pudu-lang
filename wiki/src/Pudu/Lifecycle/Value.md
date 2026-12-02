---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Value.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 0.4
interface_stability: 0.8
tags: [module, lifecycle]
aliases: [Lifecycle Value]
---

# Lifecycle Value

## Purpose

Define the lifecycle value of a declaration and the rule that computes its effective value from its enclosing scopes. The module holds the data types for [[architecture/API-LIFECYCLE]], the unannotated default, and the inheritance function. It performs no reading of attributes and no diagnostics; [[Lifecycle Collect]] builds these values from source and [[Lifecycle Constants]] names the attributes.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `Stability` | sum | `Stable`, `Unstable feature`, `Stabilized version` |
| `Deprecation` | record | `deprecatedIn :: Version`, `deprecationNote :: Text` |
| `Lifecycle` | record | `lifecycleSince :: Maybe Version`, `lifecycleStability :: Stability`, `lifecycleDeprecation :: Maybe Deprecation`, `lifecycleUseInstead :: Maybe Text` |
| `LifecycleKey` | sum | `TopKey name`, `MemberKey owner member`, `ImplKey trait target` |
| `unannotated` | `Lifecycle` | no since, `Stable`, no deprecation, no replacement |
| `isUnannotated` | `Lifecycle -> Bool` | True when the value equals `unannotated` |
| `inherit` | `Lifecycle -> Lifecycle -> Lifecycle` | effective value from a parent scope and an own value |

## Invariants

- `Stable` is the absence of `@unstable`. A value cannot be both stable and unstable, so the invalid combination has no representation.
- `unannotated` is the only value with every field empty. Declarations holding it are never stored by [[Lifecycle Collect]].
- `lifecycleUseInstead` is set only from the declaration's own attribute. `inherit` never copies it.
- A `LifecycleKey` is a name within one module. Keys from different modules never meet in one map.

## Negative Logic (Prohibited Paths)

- Does not read attributes, parse versions, or emit diagnostics. Those belong to [[Lifecycle Collect]].
- Does not decide whether a replacement name resolves. That is checked by E3111 in the collector.
- Does not treat `Stabilized` as inherited. A stabilized member under an unstable parent is rejected earlier (E3109), so `inherit` never sees that pair.

## Algorithm

`inherit parent own`:

1. `lifecycleSince`: the own version when present, else the parent version.
2. `lifecycleStability`: own `Unstable` wins; else parent `Unstable` is inherited; else own value (`Stable` or `Stabilized`).
3. `lifecycleDeprecation`: the entry with the earlier `deprecatedIn` of parent and own. On equal versions the own entry wins, so the note stays the nearest one.
4. `lifecycleUseInstead`: own value only.

`isUnannotated v` is `v == unannotated`.

## Edge Cases

- A parent with a deprecation and a child without one: the child is deprecated with the parent's version and note.
- A child deprecated earlier than its parent: the child's own entry is kept.
- A child with `use_instead` under a deprecated parent: the child keeps its own replacement; the parent's replacement is not used.
- Both sides unannotated: the result is `unannotated`.

## Depth

Medium: three small records, one sum for keys, and a three-rule combiner. The combiner is pure and has no I/O, so it is tested directly with parent and own pairs.

## Grill Log

- **Q:** Why is stable the absence of `@unstable` instead of its own attribute? **A:** A separate `@stable` would allow `@stable` and `@unstable` together, and that pair would need its own diagnostic. Making stability a sum removes the pair from the type. `@stabilized` remains the only explicit way to record that a feature changed from unstable to stable.
- **Q:** Why is `use_instead` not inherited? **A:** A type's replacement is not each of its fields' replacement. If a deprecated type names `NewType`, its field `oldField` should not point at `NewType`. Inheriting the name would send users to a target that does not match the member.
- **Q:** Why are keys names within one module? **A:** Collection runs per module, and a module cannot name two declarations with the same name. Interfaces carry the map keyed the same way, so an imported lifecycle is looked up by the same key without a module qualifier.

## Referenced by

[[architecture/API-LIFECYCLE]] · [[Lifecycle Collect]] · [[Lifecycle Constants]]
