---
type: module
path: "@root/src/Pudu/Compiler/Lower/Reference.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Reference]
---
# Compiler Lower Reference

## Purpose and interface

Identity lowering for `&` and `*` under [[Native Shared References]].
Exports lowerReference with the body's expression callback, LowerState, complete
operator Span, operator Text and located operand, returning the ordinary
LowerState/optional CoreExpression-and-type result.

## Resolved Grill Log

- Lower the operand once. A Never operand preserves its transfer directly.
- Reject expressionIsPrintValued before returning a carrier: CorePrint's unit
  cannot stand for the actual Result value of print.
- `&` requires sharedReferenceTarget at the whole operation span to match the
  lowered operand's represented type. `*` requires sharedReferenceTarget at
  the operand span and the solved result type at the operation span to match.
- sharedReferenceTarget inspects the actual ReferenceTypeValue False in exact
  TypeInfo facts; an erased Core type or equal offsets cannot prove a reference.
- Preserve the operand's Core expression and span, without a C pointer, copy
  instruction, wrapper value or fabricated runtime operation. Existing frame
  ownership handles any retained text/aggregate value.
- Mutable references and &mut remain refused until call/place writeback exists.
  Missing facts and mismatched carriers refuse at the operator with E6001.

## Dependencies and consumers

[[Compiler Lower Types]] · [[Compiler Lower Control]] · [[Compiler Lower State]] ·
[[Compiler Lower Scalar]] · [[Core IR]] · [[Native Shared References]]

## Grill Log

- **Q:** Why is a Never operand's transfer kept rather than dropped?
  **A:** Borrowing itself cannot fail, but taking the value to borrow may already transfer control or report a diagnostic, so the operand's provenance is kept as the call's transfer.
- **Q:** Why does a specialized copy read through its reference unchanged?
  **A:** A copy may hold a concrete layout other than the checked one, and reading through the reference passes that carrier on as it is.

## Referenced by

[[Native Shared References]] · [[Compiler Lower Scalar]]

## Mutable loans (#651)

`*value` accepts an operand whose fact is either kind of reference, through
`referenceTarget`; `&` still requires a shared one. See [[Native Mutable Loans]].

## References to selected layouts (#956)

Resolved Grill Log: checking proves the reference target's source
type. Dereference reads the actual native layout used by that place.

Resolved Grill Log: reading through a reference in a specialized copy accepts a concrete native layout other than the checked one; the carrier passes unchanged.
