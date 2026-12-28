---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Derive/Names.hs"
fidelity: Active
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, derive, expansion]
aliases: [Derive Member Names]
---

# Derive Member Names

## Purpose and interface

`Names` answers the name a field or variant is written under by a derive. `namedField` and `namedVariant` wrap a member as a `Named`: its span, its own name and its attributes. `uniqueName key siblings member` answers the text of the member's `key` attribute, or its own name when the attribute is absent, and refuses the type when an earlier sibling answers the same text.

`Named` is built once per member, so the Json and Binary derives and the field and variant `uniqueName` readers share one rule.

## Invariants

A duplicate is refused at the later member only, so one clash gives one refusal. Only siblings declared before the member are compared. A member marked `@skip` is never compared and holds no name: a skipped field may share a name with a field that is written. A `key` attribute written twice, or with no argument, is refused at the attribute. Any other literal argument is read by its written form, so an integer names a member by its digits.

## Grill Log

- **Q:** Why refuse at the later member rather than at both? **A:** The earlier member is correct as written; the later one is the duplicate the author has to rename, so the diagnostic lands where the fix goes.
- **Q:** Why may a skipped field share a name? **A:** A skipped field is never written, so a clash with it cannot change any output. Refusing it would reject a type that encodes correctly.

## References

Referenced by [[Derive Record Residualizer]] · [[Derive Residual Context]] · [[Derive Written Value]].

## Referenced by

[[Derive Record Residualizer]] · [[Derive Residual Context]] · [[Derive Written Value]] · [[Std Json]] · [[Std Binary]] · [[Std Desktop Shape]] · [[Program Attribute Spec]]
