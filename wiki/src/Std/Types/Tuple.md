---
type: module
path: "@root/lib/Std/Types/Tuple.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.76
depth_status: DEEP
tags: [module, std, types, template]
aliases: [Std Types Tuple]
---

# Std Types Tuple

## Purpose

Compile-time tuple and array type transformers: positional projections (`Head2`..`Last4`), `Swap`, `RotateLeft3`, `RotateRight3`, `Prepend`, `Append`, `Zip2`, `ArrayElem`, and `FlattenArray`/`FlattenArray2`.

## Interface

Exports `Head2`, `Last2`, `Head3`, `Mid3`, `Last3`, `Head4`, `Last4`, `Swap`, `RotateLeft3`, `RotateRight3`, `Prepend`, `Append`, `Zip2`, `ArrayElem`, `FlattenArray`, `FlattenArray2`, `Reverse3`, `Reverse4`, `Tail3`, `Init3`, `Concat`, `Push`, `Unshift`, `Reverse`, `Head`, `Tail`, `Init`, `Last`, `Zip`.

## Governance

- All pattern matches are linear-time and total (non-matching shapes fall back to `Never` or preserve the input for `FlattenArray`).

## Grill Log

- **Q:** Why explicit arity helpers (`Head2`, `Head3`, `Head4`)? **A:** Pudu tuples are fixed-arity C11 structs; explicit arity patterns compile in $O(1)$ without recursive variadic backtracking.

## Referenced by

[[Std Types]] · [[ADR-0034-templates-and-extends]]
