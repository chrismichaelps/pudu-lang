---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Branch.hs"
fidelity: Active
layer: 3
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Branch]
---

# Eval Vm Tagged Branch

## Purpose and interface

Layer 3 planning of `if`, `if let`, and `match`. It emits compare, branch, and payload-binding
instructions. It imports [[Eval Vm Tagged State]] and [[Eval Vm Tagged Kind]].

## Forms

| Form | Emitted |
|---|---|
| `if` / `else` | compare, conditional jump, both arms joined to one result register |
| `if let Some(x) = e { } else { }` | GET_TAG, compare with 1, branch; GET_PAYLOAD binds `x` |
| `match` | arms tried in order; each arm is a test, then a body |

Patterns in `match` are `Some(p)`, `None`, integer and Bool literals, a binding, or `_`. A guard adds an
extra test after the pattern matches.

## Exhaustiveness

A `match` is planned only when its arms are exhaustive by construction: a final binding or `_`; both
`Some` and `None`; or both `true` and `false`. A `match` that is not exhaustive by construction is refused
at plan time.

The `match` works as a statement and as a scalar value. As a value, its arms join through `joinKind`.

## Invariants

- Every arm writes the same result kind, or the region is refused.
- A binding introduced by a pattern is visible only in its arm.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]] and [[Eval Vm Tagged Kind]]. Consumed by [[Eval Vm Tagged Emit]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212. No design Grill Log entry is specific to this module. The exhaustiveness
rule is an invariant of the design rather than a recorded decision.

## Match binding pins (#1216)

A pattern binding that names the scrutinee's register reads that register directly, so the register is pinned in
[[Eval Vm Tagged State]] for the arm. A write to the scrutinee inside the arm then declines, rather than copying.

Resolved 2026-12-15, refs #1216. The binding has no storage of its own, so the scrutinee's register must keep its
storage while the arm can still read it.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[src/Pudu/Eval/_MOC]]

## Carried sums (#1351)

- `match` and `if let` test the tag of a carried sum.
- A `match` lowers only when its unguarded arms cover every variant or a catch-all arm is present. Otherwise the whole loop stays in the evaluator.
- The tag is read once, before the first arm that tests it. Every later arm's test follows that read.
- A payload may be matched by a literal, as in `Shape.Circle(0)`. Such an arm tests the payload only, so it does not count as covering the variant.
- A `|` alternative lowers when its options bind nothing. Each option is tried in order, and the first that matches jumps past the rest.
