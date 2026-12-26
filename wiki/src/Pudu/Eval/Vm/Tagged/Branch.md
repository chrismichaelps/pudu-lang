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

Layer 3 planning of `if`, `if let`, `match`, `let` patterns, and `?`. It emits compare, branch, and part-binding instructions. It imports [[Eval Vm Tagged State]], [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Variant]], and [[Eval Vm Tagged Reason]] for the names a pattern binds.

## Forms

| Form | Emitted |
|---|---|
| `if` / `else` | compare, conditional jump, both arms joined to one result register |
| `if let Some(x) = e { } else { }` | GET_TAG, compare with 1, branch; GET_PAYLOAD binds `x` |
| `match` | arms tried in order; each arm is a test, then a body |
| `let PATTERN = e` | the value's parts read into registers, each tested against its pattern (`emitLetPattern`) |
| `e?` | `Some` or `Ok` holds the value, which is read; any other value is answered from the body being lowered (`emitTry`) |

Patterns nest. A pattern is a variant with any number of parts (`Some(p)`, `Shape.Circle(0)`, `Row(xs, s)`), a tuple,
a record, an alternative `a | b`, a literal of an integer, a character, text or Bool, a range, a binding, or `_`. Each part
is read into its own register when it is tested, and the parts are tested in order. A guard adds an
extra test after the pattern matches.

## Exhaustiveness

A `match` is planned only when its arms are exhaustive by construction: a final binding or `_`; both
`Some` and `None`; or both `true` and `false`. A `match` that is not exhaustive by construction is refused
at plan time.

A variant with a pending part is one no value here is. Its arm is planned as `Never`: it is not lowered, and it counts as
covering that variant.

The `match` works as a statement and as a value. As a value, its arms join through `joinKind`, and each arm may answer any nested kind.

## Invariants

- Every arm writes the same result kind, or the region is refused.
- A binding introduced by a pattern is visible only in its arm.

## Answers that share storage

An `if` or `match` value answers any nested kind, not only a copied kind or text. Each answer moves into the destination
register through `answers`, which borrows both registers when the kind is one `sharesStorage` names. The destination and
the name the arm read then hold one storage, so a later write copies before it changes it.

## Dependencies and consumers

Requires [[Eval Vm Tagged State]] and [[Eval Vm Tagged Kind]]. Consumed by [[Eval Vm Tagged Emit]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212. No design Grill Log entry is specific to this module. The exhaustiveness
rule is an invariant of the design rather than a recorded decision.

Resolved 2026-12-25.

- **Q:** Why borrow both registers when a branch answers an aggregate? **A:** The answer may be the name the arm read, so the destination and that name would hold one storage. Both are marked, so a write after the branch copies first.

## Match binding pins (#1216)

A pattern binding that names the scrutinee's register reads that register directly, so the register is pinned in
[[Eval Vm Tagged State]] for the arm. A write to the scrutinee inside the arm then declines, rather than copying.

Resolved 2026-12-15, refs #1216. The binding has no storage of its own, so the scrutinee's register must keep its
storage while the arm can still read it.

Resolved 2026-12-25.

- **Q:** Why is an arm for a variant with a pending part not lowered rather than tested? **A:** No value of the region is that variant, so its test could never pass. Lowering it would read a part whose kind the region does not know, and the arm could not be typed.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[src/Pudu/Eval/_MOC]]

## Carried sums (#1351)

- `match` and `if let` test the tag of a carried sum.
- A `match` lowers only when its unguarded arms cover every variant or a catch-all arm is present. Otherwise the whole loop stays in the evaluator.
- The tag is read once, before the first arm that tests it. Every later arm's test follows that read.
- A part may be matched by a literal, as in `Shape.Circle(0)`. Such an arm tests that part only, so it does not count as covering the variant.
- A `|` alternative lowers when its options bind nothing. Each option is tried in order, and the first that matches jumps past the rest.

## Variant parts

- A pattern may bind a part to a name in the arm. Parts that stand behind the slot are read with GET_VARIANT_FIELD, and inline parts with GET_PAYLOAD.
- `let (a, b) = value` lowers through `emitLetPattern`. A pattern that every value of its kind matches is accepted. A pattern that can fail is not lowered, so the block stays on the evaluator.
- `value?` lowers through `emitTry`. The tag is tested first, so the held part is read only for `Some` or `Ok`. For `Ok` of a `Result`, the rest of the `Result` is answered as the body's early return, and its kind is joined with the body's answer through `joinKind`.
- A `match` lowers only over the kinds its patterns test: an integer, Bool, Char, text, Option, a sum, a tuple or a record.

## Parts read from a record or a tuple

A pattern part read out of a record field or a tuple item is read with `keptField`, from [[Eval Vm Tagged State]]. A part
that shares storage is read with KEEP_FIELD, which clears the mark on its slot, and any other part is read with GET_FIELD.
A record pattern takes its field positions from the record kind, and the tuple pattern takes its items in order.

## Left-out branches (#1411)

- `orLeftOut layout entered value` keeps a branch's value when its kind is nested. Otherwise the branch is left out: the answer is register 0 with kind `KindPending`, and the state is the one `skipPart` gives.
- `emitIfValue` applies it to the then arm and to the else arm. `emitMatchValue'` applies it to each arm value. The joined kind of an `if` or a `match` value must be nested, as the branch values are.
- The other branch then supplies the kind, so the loop is lowered again with it.

Resolved 2026-12-25, refs #1411.

- **Q:** Why leave out a branch rather than refuse the `if` or `match`? **A:** A refusal keeps the whole loop on the evaluator, including turns that fill the array the branch reads. Leaving the branch out lets the other arm show the kind, and the loop is lowered again with it.

## Named part reads (#1416)

A part of a matched variant or of a record or tuple that a branch reads into its own register is named by the kind of the
part (`kinds !! at`) through `tNaming`. The same holds for the kept part of a variant in `emitTry`. The instruction then
says whether the part is one scalar word or a float, as [[Eval Vm Tagged Isa]] describes. The held read is a GET_PAYLOAD
or a GET_VARIANT_FIELD.

Resolved 2026-12-26, refs #1416.

- **Q:** Why name the held part in the branch and not in the aggregate module? **A:** The branch knows which part it
  reads and its kind at that point, so the name is added where the read is emitted.
