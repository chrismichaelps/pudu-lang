---
type: module
path: "@root/test/Pudu/Type/Check/ImportSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, imports]
aliases: [Type Check Import Spec]
---

# Type Check Import Spec

## Purpose and interface

Type checker tests for declarations that come from another module. Each test builds dependency interfaces from fixture source, parses a consumer module, and checks the diagnostics the consumer receives. The spec checks that:

- an imported function keeps its declared parameter types, so a wrong argument is E3001
- trait selection controls imported methods: a trait the consumer imports provides its methods, and one outside the import scope provides none (E3005)
- an imported trait's default survives body stripping and is typed at the implementation's arguments, and each member that uses it is checked once
- a local implementation inherits an imported trait's default methods, and those methods keep the trait module's names
- an imported and a local method of the same name are ambiguous (E3013), so import order never chooses one
- two nominal types with the same spelling from different modules are named with their module in the mismatch message

Exports `importTypeProperties`.

## Grill Log

- **Q:** Why are dependency interfaces reduced to skeletons before the consumer is checked? **A:** The consumer needs signatures, not bodies, from its dependencies. Passing only the interface keeps the check independent of the dependency's implementation and matches how a separately compiled module is seen.
- **Q:** Why is an ambiguous method an error rather than resolved by order? **A:** Import order is an accident of the source. Choosing silently would let a reordered import change which method runs, so the checker refuses the call and names the candidates.

## Referenced by

[[00-INDEX]]
