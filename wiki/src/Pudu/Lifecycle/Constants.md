---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Constants.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.2
depth_status: SHALLOW
coupling: 1.0
interface_stability: 0.9
tags: [module, shallow]
aliases: [Lifecycle Constants]
---

# Lifecycle Constants

## Purpose

Own the lifecycle attribute vocabulary for the [[architecture/API-LIFECYCLE]] feature. The module names the one module that declares lifecycle attributes (`Std.Lifecycle`), the five reserved attribute names, the owner test, and the argument kinds of each attribute, the diagnostic codes that guard admission and redeclaration, the codes E3107 to E3111 that collection raises, the code E3112 that `pudu api check` raises for a rewritten `since`, and the use diagnostics E3113, W3005 and W3006 that [[Lifecycle Use]] raises. Checker and formation read these values; none of them is spelled inline elsewhere.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `lifecycleModule` | `ModuleName` | `Std.Lifecycle`, the only owner of lifecycle meaning |
| `lifecycleSchemas` | `Map Text [AttributeParameter]` | argument kinds of the five attributes: `since`, `unstable`, `stabilized` take one `Str`; `deprecated` takes two; `use_instead` takes one. Every module starts with these declared, so no program imports `Std.Lifecycle` to write them |
| `lifecycleAttributes` | `Set Text` | key set of `lifecycleSchemas`: `since`, `unstable`, `stabilized`, `deprecated`, `use_instead` |
| `isLifecycleOwner` | `Maybe ModuleName -> Bool` | True when an attribute's declaring module is `Std.Lifecycle` |
| `attributeNotAdmitted` | `Text` | `E1064`, an attribute on a declaration kind that does not admit it |
| `attributeRedeclared` | `Text` | `E3106`, a conflicting redeclaration or a lifecycle name declared outside `Std.Lifecycle` |
| `lifecycleVersion` | `Text` | `E3107`, a version argument that is not `MAJOR.MINOR.PATCH` |
| `lifecycleOrder` | `Text` | `E3108`, versions out of order on one declaration or under its parent |
| `lifecycleConflict` | `Text` | `E3109`, contradicting or repeated lifecycle attributes |
| `lifecycleOnPrivate` | `Text` | `E3110`, lifecycle on a declaration outside the exported API, or more than `@since` on an implementation |
| `lifecycleReplacement` | `Text` | `E3111`, a `@use_instead` path that names no current exported declaration |
| `targetUnavailable` | `Text` | `E3113`, a use of a `Std` declaration whose `since` is newer than the lower bound of `package.language` |
| `deprecatedUse` | `Text` | `W3005`, a use of a deprecated declaration from another package |
| `unstableUse` | `Text` | `W3006`, a use of an unstable declaration whose feature the package does not accept |
| `languagePackages` | `Set Text` | `Set.fromList ["Std"]`, the packages that ship with the compiler and are judged against the target |
| `sinceContradicted` | `Text` | `E3112`, a `since` that contradicts the baseline index; raised only by `pudu api check` through [[Lifecycle Compat]] |
| `removedName` | `Text` | `E3114`, an unresolved name that a removal ledger lists; raised by [[Lifecycle Ledger]] |
| `unresolvedCodes` | `Set Text` | `{E2010, E2011, E2013, E3033}`, the unresolved-name codes that [[Lifecycle Ledger]] checks against a ledger |
| `completionDeprecatedTag` | `Double` | `1`, the editor protocol's completion tag for a deprecated item, read by [[Lsp Feature]] |
| `diagnosticTags` | `Map Text [Int]` | editor protocol diagnostic tags per code: `{W3005: [2]}`, where `2` is the protocol's deprecated tag. Read by [[Lsp Diagnostics]] |
| `sinceMissing` | `Text` | `W3007`, an exported declaration without an effective `since` in a package that sets `[api] since = "required"`; raised by [[Lifecycle Use]] |

## Invariants

- `lifecycleAttributes` is the only list of reserved lifecycle names. A name in this set may be declared only by `lifecycleModule`.
- Owner identity is the declaring module, not the attribute's spelling or the module that uses it.
- The two codes are constants, so tests and the diagnostic catalogue refer to one spelling.
- The protocol tag values are numbers the editor protocol defines. A code appears in `diagnosticTags`
  only when it has a protocol meaning, so a tag is never added to a diagnostic by default.

## Negative Logic (Prohibited Paths)

- Does not evaluate attribute arguments or version strings; those are checked by [[Type Check Attribute]].
- Does not make the five names keywords. They stay ordinary identifiers in the grammar.
- Does not decide admission by declaration kind. The checker does that, using the owner test here.

## Algorithm

Constants only. `isLifecycleOwner` compares the optional declaring module with `lifecycleModule` by equality; a missing owner is not lifecycle.

## Edge Cases

- An attribute declared in a user module with a name from `lifecycleAttributes` is reserved to the owner and reported as `E3106`, so the names stay meaningful across the program.
- A `Nothing` owner (an attribute whose declaration is not known) is not lifecycle and is never admitted by this rule.

## Depth

Shallow: five values and one equality test. Lookups against the set are the only work done at use sites.

## Grill Log

- **Q:** Why a const set rather than matching the five names inline? **A:** One place owns the reserved names. The checker and formation read the same set, so a name cannot be reserved in one pass and missed in the other. A set is also the required form for lookup tables in this codebase; an if-ladder over names would duplicate the list.
- **Q:** Why does E1064 keep its code after moving to the checker? **A:** The meaning is unchanged: "attribute not admitted here". Only the decider moved. Before, the parser rejected the attribute by declaration kind. Now the checker admits or rejects by the attribute's declaring module, through `isLifecycleOwner`. Keeping the code means existing diagnostics, docs and tests still refer to the same error.
- **Q:** Why does E3106 cover a lifecycle name declared elsewhere? **A:** It reserves the five names without making them keywords. A user module that declares `since` or `deprecated` gets E3106 at the declaration, so a program cannot shadow the lifecycle vocabulary. Ordinary identifiers with these spellings outside attributes are unaffected.

## Referenced by

[[architecture/API-LIFECYCLE]] · [[Type Check Attribute]] · [[Type Formation]] · [[Type Env]] · [[grammar/pudu]] · [[Lifecycle Value]] · [[Lifecycle Collect]]
 · [[Lifecycle Use]] · [[Lifecycle Settings]] · [[Lifecycle Ledger]]
