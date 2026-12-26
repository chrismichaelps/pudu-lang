---
type: module
path: "@root/test/Pudu/Type/Check/PlaceSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, places, borrows]
aliases: [Type Check Place Spec]
---

# Type Check Place Spec

## Purpose and interface

Tests for writable places, lending with `&mut`, and where an exclusive reference may be written. The spec checks that:

- a `var` binding, a `mut` field of a `var`, and an element of a `var` array can be assigned, and a `&mut` parameter's field and referent can be written
- a `&mut self` method may change a `var` receiver, and an exclusive reference may be lent on by name
- two different fields of one value may be lent to one call, but one place may not be lent twice (E3082)
- a `let` binding, a parameter, and a pattern binding cannot be assigned (E3078), and a `let` receiver cannot be changed by a method or lent
- a field not declared `mut` cannot be assigned (E3079)
- nothing is written through a shared reference (E3080), and a character of text or a computed value is not a place (E3077)
- a borrow cannot be kept in a binding (E3081, E3084), a function, field, type argument, or async function does not answer or take `&mut` (E3083), and a closure cannot capture an exclusive parameter
- a `&mut` type argument to a generic function is refused (E3084)

Exports `testPlaces`.

## Grill Log

- **Q:** Why is an exclusive borrow not allowed in a binding, field, or closure? **A:** A borrow that outlives the call it was lent to could alias a later write. Restricting it to the parameter's own call keeps the exclusive reference unique at every point where it is written.
- **Q:** Why are two fields of one record lendable together while the whole record and one field are not? **A:** Distinct fields name disjoint storage, so lending both cannot alias. The whole record overlaps every field, so it is refused beside any part of itself.

## Tuple parts and array items (#1408, #1409)

Adds three laws: assigning to a part of a tuple is `E3077`, a missing part of a pair is `E3005`, and `second` of a tuple of one is `E3005` (#1408).

## Referenced by

[[00-INDEX]]
