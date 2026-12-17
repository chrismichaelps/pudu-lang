---
type: module
path: "@root/test/Pudu/Type/Check/FunctionGenericSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, functions, generics]
aliases: [Type Check Function Generic Spec]
---

# Type Check Function Generic Spec

## Purpose and interface

Type checker tests for functions, closures, calls, generics, and higher-kinded types. The spec checks that:

- a generic alias stands for the type it names, a generic alias substitutes its argument, and a wrong argument count leaves the alias nominal (E3001)
- a trait bound is satisfied by any implementation in the program, and type arguments pin what inference cannot settle
- too many type arguments are E3028, and an expression cannot carry type arguments
- function literals take their annotated type, infer parameters from their use, and have their body checked against the declared result
- calls check argument types and count (E3003), a default covers a missing argument, a non-function is not callable (E3004), and these rules hold through a function value as well
- generic functions instantiate per use, and a parameter given type arguments is refused (E3038)
- a higher-kinded parameter solves against a constructor at each call, and an unbounded constructor parameter carries no members (E3005)
- a generic type's parameters are instantiated at construction, field reads, function calls, and record patterns
- an implementation may carry its own parameters, and a parameter with no bound promises nothing inside its methods
- a dynamic type accepts any implementation of its trait and nothing else, branches of different implementations widen to it, and a bare trait in type position is refused (E3030)

Exports `functionGenericProperties` and the named function and generic tests.

## Grill Log

- **Q:** Why does a higher-kinded parameter carry its holes into the type rather than being erased? **A:** A parameter written `F[_]` must be matched against a constructor at the call, so the hole count is part of what has to agree. Keeping it lets the checker refuse an application of the wrong arity.
- **Q:** Why is an unbounded parameter treated as opaque? **A:** A parameter with no trait bound promises no members, so calling one on it must fail. Treating it as opaque keeps the promise the signature makes.

## Referenced by

[[00-INDEX]]
