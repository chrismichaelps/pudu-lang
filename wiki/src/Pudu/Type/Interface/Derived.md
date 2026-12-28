---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Interface/Derived.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: SHALLOW
coupling: 1.0
interface_stability: 0.8
tags: [module, shallow]
aliases: [Type Interface Derived]
---

# Type Interface Derived

## Purpose

Answer, for each nominal type, the modules that declare the traits the type derives. [[Type Check Attribute]] uses the answer to find which declarations of a written attribute a derived type must satisfy.

## Interface

```haskell
derivedTraits :: [TypeInterface] -> Map NominalId (Set ModuleName)
```

`InterfaceGraph` keeps the result lazily as `graphDerived` ([[Type Interface Graph]]).

## Governance

- The answer is read from generated implementations. Their spans carry an origin, and they name the trait and the target in full, so the module of each trait is known without resolving the name again.
- Each type maps to the set of modules of the traits it derives. A trait declared by several modules is not merged: the set holds every module that declares it.

## Linkage

- **Requires:** [[Type Interface]], [[Type Interface Graph]].
- **Consumed by:** [[Type Check Attribute]], through `checkAttributes`.

## Negative Logic (Prohibited Paths)

- Does not read hand-written implementations as derives; only generated implementations contribute.
- Does not check attribute arguments; that is [[Type Check Attribute]].

## Edge Cases

- A type that derives no trait has no entry in the map.

## Grill Log

- **Q:** Why read generated implementations rather than resolve each derive clause again? **A:** Generated implementations already name the trait and target in full and carry an origin, so the answer comes from facts the graph holds.

## Referenced by

[[Type Interface Graph]] · [[Type Check Attribute]] · [[src/Pudu/Type/_MOC]]
