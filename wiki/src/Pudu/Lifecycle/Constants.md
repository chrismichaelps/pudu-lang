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

Own the lifecycle attribute vocabulary for the [[architecture/API-LIFECYCLE]] feature. The module names the one module that declares lifecycle attributes (`Std.Lifecycle`), the five reserved attribute names, the owner test, and the two diagnostic codes that guard admission and redeclaration. Checker and formation read these values; none of them is spelled inline elsewhere.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `lifecycleModule` | `ModuleName` | `Std.Lifecycle`, the only owner of lifecycle meaning |
| `lifecycleAttributes` | `Set Text` | `since`, `unstable`, `stabilized`, `deprecated`, `use_instead` |
| `isLifecycleOwner` | `Maybe ModuleName -> Bool` | True when an attribute's declaring module is `Std.Lifecycle` |
| `attributeNotAdmitted` | `Text` | `E1064`, an attribute on a declaration kind that does not admit it |
| `attributeRedeclared` | `Text` | `E3106`, a conflicting redeclaration or a lifecycle name declared outside `Std.Lifecycle` |

## Invariants

- `lifecycleAttributes` is the only list of reserved lifecycle names. A name in this set may be declared only by `lifecycleModule`.
- Owner identity is the declaring module, not the attribute's spelling or the module that uses it.
- The two codes are constants, so tests and the diagnostic catalogue refer to one spelling.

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

[[architecture/API-LIFECYCLE]] · [[Type Check Attribute]] · [[Type Formation]] · [[Type Env]] · [[grammar/pudu]]
