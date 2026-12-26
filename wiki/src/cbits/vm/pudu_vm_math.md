---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_math.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
layer: 1
tags: [module, native, vm, math, float]
aliases: [VM Math]
---

# VM Math

## Purpose and interface

Layer 1 of the register VM. It runs the functions of `Float64` values as instructions: ROUND, the two conversions
between a number and a float, the two views of a float as its bits, and MATH, which names a function of the platform's
math library. The header depends on the instruction set header [[pudu_vm_isa]] for the opcodes and the operand
decoding, and on the value header [[pudu_vm_value]] for the register words. It is included by [[pudu_vm_core]], which
dispatches the six opcodes to `pudu_vm_math` from the tagged interpreter loop.

| Name | Role |
|---|---|
| `pudu_round_table` | the rounding functions, indexed by the rounding mode `pudu_round_t` |
| `pudu_math_table` | the library functions, indexed by `pudu_math_t`; a function of one value is in the first column and a function of two in the second |
| `pudu_float_whole` | the whole part of a float, held to the range of a word |
| `pudu_vm_math` | executes one of the six opcodes on the register file |

## Representation

ROUND takes its mode from its last operand, which is a `pudu_round_t` and is checked against `PUDU_ROUND_COUNT`. The
modes are down, up, toward zero, away from zero, and to even. MATH takes its function from the named field of the
instruction and is checked against `PUDU_MATH_COUNT`. Both checks refuse the instruction with a bad-operation fault
when the number is out of range.

The table of functions of one value holds the library function for each `pudu_math_t` in its first column, and a null
entry in the second. The table of functions of two values does the reverse. `pudu_vm_math` calls the function that is
not null, so a single table serves both arities.

## Algorithm and invariants

- `FLOAT_TO_INT` answers the whole part of the float, saturated to the range of a word. A value that is not a number
  answers 0 here, and a value above or below the range answers the nearest word.
- `INT_TO_FLOAT` converts a word to a float. `BITS_FLOAT` and `FLOAT_BITS` copy the eight bytes between the two views
  without a conversion, so the bit pattern is kept.
- The rounding and library functions are called on the stored float and their result is stored as a float.

The saturation in `pudu_float_whole` is a safety bound for the native code. The language-level `toInt` tests the range
before it converts, so the saturated answer is never seen by a program. See [[Eval Vm Tagged Numeric]].

## Failures and negative logic

- A rounding mode or a library function number outside its table gives a bad-operation fault. A program cannot produce
  one through the lowering, so the fault guards hand-written or damaged code.
- A non-number argument does not fault. The library functions return a non-number for it, and that result is stored.

## Dependencies and consumers

Requires [[pudu_vm_isa]] and [[pudu_vm_value]]. Consumed by [[pudu_vm_core]], which calls `pudu_vm_math` for the six
opcodes. The machine code generator does not call it. The generator emits the ROUND and conversion instructions
itself through [[pudu_vm_jit_real]], and it refuses MATH, so a region that needs a library function runs in the
interpreter.

## Resolved Grill Log

Resolved 2026-12-26, refs #1418.

- **Q:** Why does MATH call the platform library and not a table of results? **A:** The evaluator calls the same library
  function, so the answers match to the last bit. A table would hold values for some inputs only.
- **Q:** Why are the rounding modes and the conversions instructions and not library calls? **A:** Each is one machine
  instruction on the targets that have a generator, which avoids a library call in the loop.
- **Q:** Why is the whole part saturated here and tested again in the language? **A:** The header must not invoke
  undefined conversion behaviour for any register content. The language-level test answers `None` for a value outside the
  range, so the saturated value is not visible to a program.
- **Q:** Why is the function table keyed by number and not by name? **A:** The instruction carries a number. A name lookup
  would need a string comparison in the interpreter's inner loop.

## Referenced by

[[pudu_vm_core]] · [[pudu_vm_isa]] · [[pudu_vm_jit_real]] · [[Eval Vm Tagged Numeric]] · [[src/cbits/_MOC]]
