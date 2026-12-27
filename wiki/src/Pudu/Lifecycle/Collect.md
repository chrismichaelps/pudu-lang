---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Collect.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.8
depth_status: DEEP
coupling: 0.7
interface_stability: 0.7
tags: [module, lifecycle]
aliases: [Lifecycle Collect]
---

# Lifecycle Collect

## Purpose

Read the lifecycle attributes of one module and return the effective lifecycle of every declaration that carries or inherits one. The collector runs in the checker beside attribute admission, after the module's attributes are resolved to their declaring modules. It is the only place that turns attribute syntax into [[Lifecycle Value]] data and the only place that emits E3107 through E3111. Top-level constants are covered alongside functions, types, traits, impls, macros and foreign libraries; a constant takes lifecycle the same way a function does.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `Exports` | `type Exports = Map Text (Set Text)` | exported top-level names of each module a `@use_instead` path may name, keyed by module name |
| `collectWith` | `Monad m => Say m -> ModuleName -> Exports -> [Located Attribute] -> [Located Declaration] -> m (Map LifecycleKey Lifecycle)` | sparse map of declarations and members that carry or inherit lifecycle; diagnostics go to the reporter `Say`, so the checker reports them and other callers may pass their own |
| `lifecycleTable` | `ModuleName -> [Located Attribute] -> [Located Declaration] -> Map LifecycleKey Lifecycle` | the same collection with diagnostics discarded; used for loaded modules, whose diagnostics belong to their own check |
| `Say` | `type Say m = Text -> Span -> Text -> Maybe Text -> m ()` | reporter taking a code, span, message and optional help |
| `exportedNames` | `ModuleName -> [Located Declaration] -> Set Text` | exported top-level names of one module, the entries that an `Exports` map holds for it |

## Invariants

- Inheritance folds top-down in three steps: module header, then declaration, then member. Each step calls [[Lifecycle Value]] `inherit` with the enclosing value as parent.
- The map is sparse. A declaration whose effective value is `unannotated` has no entry.
- Attribute readers are selected by name through a const table keyed by the five lifecycle names in [[Lifecycle Constants]]. An unknown name is never read here.
- `@use_instead` also sets `lifecycleUseInstead` on the declaration, so [[Lifecycle Use]] can name the replacement in its W3005 help. The header value clears it, since a module has no replacement.
- Each declaration is read once. Diagnostics name the attribute and the declaration, so a repeated attribute is reported at its second occurrence.

## Negative Logic (Prohibited Paths)

- Does not resolve imports or read interfaces itself. The `Exports` argument carries the exported names of this module and every loaded interface, built by [[Type Check]] (`lifecycleExports`). E3111 checks only that a target is exported there; the target's deprecation or instability is read from its own module's lifecycle, so an imported target's status is not judged here.
- Does not admit or reject attributes by declaration kind. That is decided before collection, through the owner test in [[Lifecycle Constants]]; collection assumes the attribute is admitted.
- Does not store values for unannotated declarations.
- Foreign libraries contribute their functions and types as top-level entries. Each foreign function and each foreign type is a top-level shape with the library's visibility and no attributes of its own, so it inherits the module header value and is listed by `exportedNames` when the library is exported. The library's own name keeps the attributes written on the foreign block. This lets [[Lifecycle Use]] and the missing-`since` check (W3007) see a foreign declaration the same way as a Pudu one.

## Algorithm

1. Build the reader table: `since`, `unstable`, `stabilized`, `deprecated`, `use_instead`, each a function from an attribute's arguments to a partial value plus diagnostics.
2. For the module header, read its attributes into a header lifecycle. Start from `unannotated`.
3. For each declaration (constant, function, template, type, trait, impl, macro, foreign library), read its attributes and `inherit` them over the header value. A template takes lifecycle like an exported declaration, so the documentation index can show it with its lifecycle ([[Doc Index]]).
4. For each member (trait member, impl method, field, variant), read its attributes and `inherit` them over the declaration value.
5. Keep the result only when it is not `unannotated`.
6. Run the checks: version syntax (E3107), ordering (E3108), conflicts (E3109), placement (E3110), replacement targets (E3111).

Version arguments are parsed as `MAJOR.MINOR.PATCH`. The E3108 ordering checks compare parsed versions: `deprecated` before `since` is rejected, `stabilized` must not be earlier than `since`, and a member's `since` must not be earlier than its parent's.

## Edge Cases

- `@unstable` with `@stabilized` on one declaration: E3109. The two are contradictory and no value is stored.
- The same lifecycle attribute twice on one declaration: E3109 at the second occurrence.
- `@use_instead` without `@deprecated`: E3109. A replacement without a deprecation has no meaning.
- `@stabilized` under an unstable parent: E3109. The child would contradict the inherited instability.
- Lifecycle on a private declaration, or any lifecycle attribute other than `@since` on an impl: E3110.
- `@use_instead` naming nothing exported in this module or an imported module: E3111. Naming the declaration itself, or a deprecated or unstable local declaration, is also E3111.
- A `@use_instead` target may be unstable only under the same feature as the declaration it replaces. An unstable target under a stable declaration, or under a different feature, is E3111, as is a deprecated local target. Constants are covered by this rule like every other declaration.

## Depth

Deep: the collector owns the attribute table, three-level inheritance, version ordering and five diagnostic codes. It is kept to one pass per module so each declaration and member is visited once, with no second traversal for checks.

## Marks on copied members

`shapeOf` keeps on a type's members only the lifecycle marks written within that declaration or sharing its origin, through `ownMarks`. A member copied from another declaration does not carry that declaration's marks.

## Grill Log

- **Q:** Why is collection generic over the reporter? **A:** A module under check reports its own E3107 to E3111 through the checker. A loaded module is collected again when its interface is formed, and its diagnostics were already reported when it was checked. `lifecycleTable` passes a reporter that discards, so the same reader serves both without a second copy.

- **Q:** Why does collection run in the checker beside attribute admission? **A:** Collection needs each attribute's declaring module to know it is a lifecycle attribute, and it needs the imports' exports to resolve `@use_instead` targets. Both are in the checker's environment. Running it in the parser would need those tables earlier than the parser has them, and running it later would split admission and reading across two passes that must agree.
- **Q:** Why is the map sparse? **A:** Most declarations are unannotated. Storing every one would make the map as large as the module for a feature most declarations do not use. A missing key means `unannotated`, so readers use one lookup rule and the common case costs nothing.
- **Q:** Why does E3111 check local deprecation only? **A:** A target's deprecation is known only from its own module's lifecycle. Imported lifecycle arrives with the interface of the imported module in the use-site phase. Checking an imported target's status here would need that interface, which the checker does not yet have for the same module.
- **Q:** Which lifecycle marks does a type's member keep? **A:** Only those written in the declaration the member belongs to. A mark speaks for the declaration it was written in.

## Referenced by

[[architecture/API-LIFECYCLE]] · [[Lifecycle Value]] · [[Lifecycle Constants]]
