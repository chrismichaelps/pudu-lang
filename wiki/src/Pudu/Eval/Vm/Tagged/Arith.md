---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Arith.hs"
fidelity: Active
layer: 2
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Arith]
---

# Eval Vm Tagged Arith

## Purpose and interface

Layer 2 operators per kind. It selects the opcodes for each operator and integer kind and emits the
range checks and shift checks that the evaluator would apply. It imports [[Eval Vm Tagged Isa]],
[[Eval Vm Tagged Kind]], and [[Eval Vm Tagged State]].

## Integer operators

| Kind | Operation | Emitted |
|---|---|---|
| signed or unsigned width below 64 | `+ - *` | the 64-bit operation, then CHECK_RANGE |
| signed or unsigned width below 64 | `/ %` | the 64-bit operation, then CHECK_RANGE for the quotient |
| `Int64` and 64-bit signed | `+ - * / %` | the existing checked 64-bit opcodes |
| 64-bit unsigned | `+ - * / %` | UADD, USUB, UMUL, UDIV, UREM |
| 64-bit unsigned | `< <=` | UCMP_LT, UCMP_LE |
| 64-bit unsigned | `>>` | USHR |
| width below 64, wrapping conversion | sign-extend or mask | WRAP to the width |
| string `+` (and `+=`, through the same path) | join the two strings | STR_CONCAT (68) |

| option or carried sum, `==` | VARIANT_EQ (71) when `comparesByBits` holds for the kind |
| option or carried sum, `!=` | VARIANT_EQ (71), then the result negated |

Other string operators are unchanged. STR_CONCAT extends the left string in place when it ends at the arena
top, and otherwise copies both into new bytes; see [[pudu-vm-core]].

Widths below 64 bits cannot overflow a 64-bit operation, so one 64-bit operation followed by a range
check reproduces the evaluator's result and its diagnostic exactly. Only 64-bit unsigned arithmetic
needs its own opcodes.

## Shifts

Shift counts are checked before the shift, as the evaluator does. SHIFT_CHECK faults SHIFT_NEGATIVE for
a negative count and SHIFT_WIDE for a count at or above the width. The count is not masked, so the
result matches the evaluator for every count, including counts that the previous masking hid.

## Invariants

- Every checked instruction records its integer kind and checked operation, so a fault reports the same
  diagnostic as the evaluator.
- The emitted sequence for one operator is the same for every region that uses that kind.
- No operator is emitted for a kind outside the integer table.

## Dependencies and consumers

Requires [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Kind]], and [[Eval Vm Tagged State]]. Consumed by
[[Eval Vm Tagged Emit]] and [[Eval Vm Tagged Call]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why not give each integer width its own opcodes? **A:** A width below 64 bits cannot overflow a
  64-bit operation (a 32-bit product fits), so one 64-bit operation plus a range check gives the exact
  evaluator result and diagnostic. Only 64-bit unsigned needs its own arithmetic.
- **Q:** Why check shift counts instead of masking them? **A:** The evaluator rejects a negative count
  and a count at or above the width. Masking to six bits accepted counts the evaluator refuses, so the
  VM now reports the same failure.

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Emit]] · [[src/Pudu/Eval/_MOC]] · [[pudu-vm-core]]

## Variant parts

- A `Char` takes only the comparison operators, which compare code points and answer a Bool. Any other operator on a `Char` keeps the region out.
