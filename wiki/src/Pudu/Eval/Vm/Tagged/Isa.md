---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Isa.hs"
fidelity: Active
layer: 0
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Isa]
---

# Eval Vm Tagged Isa

## Purpose and interface

Layer 0 constants of the tagged register VM: opcode numbers, instruction encoding, fault codes, and
integer range codes. It depends on no other tagged module, so every layer above may import it. The C
side of the same numbers is [[pudu-vm-isa]]; the two lists must match exactly.

## Opcodes appended in #1212

Codes 0 to 50 are unchanged. The codes below are appended.

| Code | Name | Operands | Meaning |
|---|---|---|---|
| 51 | CHECK_RANGE | dst reg, s1 range code | fault RANGE when the value is outside the width's bounds |
| 52 | WRAP | dst, s1 src, s2 range code | sign-extend or mask to the width |
| 53 | SHIFT_CHECK | dst unsigned flag, s1 count, s2 width | fault SHIFT_NEGATIVE or SHIFT_WIDE |
| 54 | UADD | dst, s1, s2 | 64-bit unsigned checked addition |
| 55 | USUB | dst, s1, s2 | 64-bit unsigned checked subtraction |
| 56 | UMUL | dst, s1, s2 | 64-bit unsigned checked multiplication |
| 57 | UDIV | dst, s1, s2 | 64-bit unsigned division |
| 58 | UREM | dst, s1, s2 | 64-bit unsigned remainder |
| 59 | UCMP_LT | dst, s1, s2 | unsigned less than |
| 60 | UCMP_LE | dst, s1, s2 | unsigned less or equal |
| 61 | USHR | dst, s1, s2 | logical right shift |
| 62 | MAP_GET | dst, s1 map, s2 key | `Some(value)` or `None` |
| 63 | MAP_INSERT | dst map (in place), s1 key, s2 value | insert or replace |
| 64 | MAP_CONTAINS | dst, s1 map, s2 key | Bool |
| 65 | MAP_REMOVE | dst map (in place), s1 key | remove when present |
| 66 | MAP_SIZE | dst, s1 map | Int |
| 67 | ARRAY_POP | dst array (in place) | drop the last item; an empty array stays empty |
| 68 | STR_CONCAT | dst, s1, s2 | joins two strings; the left grows in place when it ends at the arena top |
| 69 | ARRAY_COPY | dst array (in place) | gives a borrowed array storage of its own; see below |

## Opcodes added in #1354

| Code | Name | Operands | Meaning |
|---|---|---|---|
| 70 | BYTES_AT | dst, s1 bytes, s2 index | the byte at an index as an Option of UInt8; None below zero or past the end |
| 71 | VARIANT_EQ | dst, s1, s2 | Bool; equal when tag and payload word are equal |

Neither opcode is in `allocatingOps`. The native generators are described in [[pudu-vm-jit]].

## Allocating opcodes

`allocatingOps` lists the instructions that may take memory from the region's arena: MAKE_RECORD, ARRAY_PUSH,
MAP_GET, MAP_INSERT, MAP_CONTAINS, MAP_REMOVE, STR_CONCAT (68), ARRAY_COPY (69), ARRAY_OWN (90), and OWN_ITEM and OWN_FIELD (82, 83). STR_CONCAT joins two strings and is
listed because it may write new bytes at the arena top, which [[pudu-vm-arena]] describes. ARRAY_COPY and ARRAY_OWN are listed for the
same reason, since their copy is taken from the arena.

## Range codes

| Code | Integer kind |
|---|---|
| 0 | Int8 |
| 1 | Int16 |
| 2 | Int32 |
| 3 | UInt8 |
| 4 | UInt16 |
| 5 | UInt32 |

A width of 64 bits has no range code; its results are checked by the 64-bit operation itself.

## Fault codes appended in #1212

| Code | Name | Raised by |
|---|---|---|
| 13 | RANGE | CHECK_RANGE |
| 14 | SHIFT_NEGATIVE | SHIFT_CHECK |
| 15 | SHIFT_WIDE | SHIFT_CHECK |
| 8 | STACK_OVERFLOW | CALL, when the callee window would pass the registers the run was given |

## CALL and RET (#1212)

CALL is code 34 and RET is code 36, the same numbers the shared interpreter header defines. CALL moves the
window `src1` registers further on, and jumps to `src2`. RET hands `src1` back to the caller's `dst`, or, in
the outermost frame, ends the run with the answer in register 0. The tagged planner emits both only for a
function region ([[Eval Vm Tagged Function]]). Code 35 (TAILCALL) is not emitted.

Resolved 2026-12-15, refs #1212. Code 8 is reported by the interpreter only when a CALL's window would pass
the run's registers. The run treats that fault as a want of frames, not as a program error, so the function
tier can run again with more frames (see [[Eval Vm Tagged Run]]).

Each checked instruction records its integer kind and checked operation in the region, so [[Eval Vm Tagged Run]] turns a fault into the diagnostic the evaluator would give for the same operation.

## Invariants

- The numeric values here are the ABI with the C interpreter and the JIT. Renumbering one side alone is a defect.
- A new opcode is appended; no existing code is reused.
- Range codes cover only widths below 64 bits.

## Dependencies and consumers

Requires nothing in the tagged modules. Consumed by [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Arith]],
[[Eval Vm Tagged Aggregate]], [[Eval Vm Tagged State]], and [[Eval Vm Tagged Run]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why not give each integer width its own opcodes? **A:** A width below 64 bits cannot overflow a
  64-bit operation (a 32-bit product fits), so one 64-bit operation plus a range check gives the exact
  evaluator result. Only 64-bit unsigned arithmetic needs its own opcodes. See [[Eval Vm Tagged Arith]].
- **Q:** Why append opcodes instead of renumbering? **A:** The C interpreter, the JIT, and the compiled
  region records read the codes as numbers; appending keeps every earlier region valid.

## Float functions (#1418)

Names are added for opcodes 45 (square root) and 46 (absolute value), and for the new opcodes 91 to 96: ROUND, INT_TO_FLOAT, FLOAT_TO_INT, FLOAT_BITS, BITS_FLOAT and MATH. The opcode count is 97. See [[pudu_vm_math]].

## Referenced by

[[Eval Vm Tagged]] · [[Eval Vm Tagged Path]] · [[src/Pudu/Eval/_MOC]] · [[pudu-vm-isa]] · [[pudu_vm_math]]

## Array pop (#1212)

Code 67, `ARRAY_POP`, drops the last item of an owned array in place. Its one operand is the array register.
On 64-bit ARM it runs as a call into the interpreter's step from the region's code (RUN_CALL in [[pudu_vm_plan]]). The
x86_64 backend declines it, so it runs in the tagged interpreter there. See [[pudu-vm-jit]].

## Array copy (#1216)

Code 69, `ARRAY_COPY`, gives an array register storage of its own. The items are copied into the arena, so a later
in-place write reaches no other register. The copy's capacity is 8, or the next power of two at or above the length,
because `ARRAY_PUSH` treats an arena array of length n at or above 8 that is not a power of two as having room up to
the next power of two. It is emitted only before a write to a borrowed, unpinned array. On 64-bit ARM it runs as a
call into the interpreter's step from the region's code. The x86_64 backend declines a chunk that contains it, so it
runs in the tagged interpreter there. See [[pudu-vm-jit]].

Resolved 2026-12-15, refs #1216. The capacity rule keeps the copy consistent with the push growth rule, so a push
after the copy does not write past the copy's storage.

## Opcodes 72 to 75 (#1360)

- STR_OF (72) writes the text of an integer or a `Bool` into the arena.
- STR_SCALARS (73) counts the characters of a text. `Str.length()` lowers to it.
- ARENA_MARK (74) saves the arena's position at the head of a loop turn.
- ARENA_RESET (75) gives back the arena memory taken since the matching mark.

The opcode count is 86 once opcodes 76 to 85 (below) are counted. The generated-code path does not take the four new opcodes, so a region that holds one runs in the VM's dispatch loop. See [[Eval Vm Tagged Text]] and [[Eval Vm Tagged Reclaim]].

## Opcode 76

| Code | Name | Operands | Meaning |
|---|---|---|---|
| 76 | GET_VARIANT_FIELD | dst, s1 variant, s2 part index | the part at an index of a variant whose parts stand behind its slot |

The slot's length word is the tag, so this instruction checks no length. Its dst and s1 operands are checked as for GET_FIELD. It is not in `allocatingOps`. The generated-code path loads it as GET_FIELD does, without the length comparison.

## Opcode 77

| Code | Name | Operands | Meaning |
|---|---|---|---|
| 77 | STR_TO_INT | dst, s1 text | Option of `Int`: the whole number the text spells |

`text.toInt()` lowers to this opcode with the result kind `KindOption platformInt`. An optional sign, then one or more
digits, is read from the text. Any other byte, an empty digit run, or a number outside the 64-bit signed range answers
`None`. The opcode writes no storage, so it is not in `allocatingOps`. See [[pudu_vm_text]].

## Nested place opcodes (78 to 85)

| Code | Name | Operands | Meaning |
|---|---|---|---|
| 78 | VIEW_ITEM | dst, s1 array, s2 index | reads an element for a read that ends at once; no mark is cleared |
| 79 | VIEW_FIELD | dst, s1 record, s2 field position | reads a field for a read that ends at once |
| 80 | KEEP_ITEM | dst, s1 array, s2 index | reads an element to keep it and clears its mark |
| 81 | KEEP_FIELD | dst, s1 record, s2 field position | reads a field to keep it and clears its mark |
| 82 | OWN_ITEM | dst, s1 array, s2 index | gives the element's storage of its own unless marked, then the register holds it |
| 83 | OWN_FIELD | dst, s1 record, s2 field position | gives the field's storage of its own unless marked, then the register holds it |
| 84 | PUT_ITEM | dst array, s1 index, s2 value | stores a value into an element and marks the slot |
| 85 | PUT_FIELD | dst record, s1 field position, s2 value | stores a value into a field and marks the slot |

A slot is marked while nothing else points at the storage it points at. The mark is the sole-owner bit of the slot's kind
word, and a register never carries it. VIEW and KEEP read a slot whether it is marked or not. OWN copies the storage
when the slot is unmarked and then marks it. PUT stores the register that OWN or a grow left behind. The reads are
described in [[Eval Vm Tagged Aggregate]], and the writes in [[Eval Vm Tagged Path]].

OWN_ITEM and OWN_FIELD are in `allocatingOps`, since the copy is taken from the arena. PUT_ITEM and PUT_FIELD are in the
sharing set of [[Eval Vm Tagged Reclaim]], since they leave a value inside a container.

## Plain reads for a region without OWN

`withoutOwning` takes the instructions of a region. A region with no OWN_ITEM or OWN_FIELD has no marks to write, so each
VIEW or KEEP instruction is rewritten to the plain read that it stands for: VIEW_ITEM and KEEP_ITEM to ARRAY_GET, and
VIEW_FIELD and KEEP_FIELD to GET_FIELD. A region with an OWN is left as it is, and it runs in the interpreter loop, which
handles the marks.

## Resolved Grill Log (nested place opcodes)

Resolved 2026-12-25.

- **Q:** Why is a region without OWN lowered to plain reads? **A:** Without an OWN there is no separate storage to write,
  so no mark is ever cleared or set in a way that a read could see. VIEW and KEEP then give the same value as the plain
  read, and the plain read is one that the native compiler already takes. Keeping the marked reads only where an OWN
  makes them matter keeps the common loop on the faster path.

## Opcodes 86 to 89 (#1414)

| Code | Name | Operands | Meaning |
|---|---|---|---|
| 86 | STR_PUT_SIGNED | dst, s1 string, s2 word | the string with the signed text of s2 written after it |
| 87 | STR_PUT_UNSIGNED | dst, s1, s2 | as 86, for an unsigned word |
| 88 | STR_PUT_BOOL | dst, s1, s2 | as 86, for a Bool word |
| 89 | STR_PUT_CHARACTER | dst, s1, s2 | as 86, for a character word |

`opStrPut` is 86, and the form of an instruction is its offset from it, so the four codes follow the order of the form
numbers. All four are in `allocatingOps`, because the text they write may take memory at the arena top. The opcode count
is 90. Earlier statements of the count as 86 in this page are superseded.

Resolved 2026-12-25, refs #1414.

## Text forms of STR_OF (#1413)

The operand `s2` of STR_OF (72) names what the word stands for. The values are the constants `textSigned`, `textUnsigned`,
`textBool`, and `textCharacter` in this module, the same numbers as the native enumeration in [[pudu-vm-isa]].

| Value | Name | Written as |
|---|---|---|
| 0 | textSigned | a signed integer |
| 1 | textUnsigned | an unsigned integer |
| 2 | textBool | `true` or `false` |
| 3 | textCharacter | the character whose code point is the word, as UTF-8 |

A form is appended, and the existing values keep their numbers. The native writer treats any value other than the
character form and the Bool form as an integer, so an unknown value is not an error. See [[Eval Vm Tagged Text]].

## Array own (#1415)

Code 90, `ARRAY_OWN`, is ARRAY_COPY with a guard. Its first operand is the array or record register, and its second operand is
the guard register. The instruction does the following:

- When the guard is nonzero, it does nothing and answers OK. The check of the register's kind is not reached.
- Otherwise it checks that the register is an array or a record, and separates its storage as ARRAY_COPY does. A failed copy
  leaves the guard at zero.
- A successful copy sets the guard to one.

The guard is zeroed by a MOV at each sharing of the register (see [[Eval Vm Tagged State]]). `owning` in
[[Eval Vm Tagged Aggregate]] emits the instruction only for a register that has a guard. The opcode count is 91.

Resolved 2026-12-26, refs #1415.

- **Q:** Why a new opcode and not a flag on ARRAY_COPY? **A:** The instruction set is appended to and no existing code is reused,
  so the guarded form takes the next code. Rejected: marking the value itself, because a plain move would copy the mark.
- **Q:** Why is the guard tested before the kind? **A:** A guard is set only after a copy of a checked register, so a nonzero
  guard implies the register already passed the check.

## Named reads (#1416)

`namedScalar` is 1 and `namedFloat` is 2. `naming named word` ORs the named kind into bits 56 to 63 of an instruction
word, which is the field [[pudu_vm_isa]] describes. The field is read by the ARM64 planner and not by the interpreter.
`tNaming` in [[Eval Vm Tagged State]] attaches the kind to the instruction emitted last: a float gets `namedFloat`, and
an integer, Bool or character gets `namedScalar`. Other kinds leave the word as it is.

The module exports `namedFloat`, `namedScalar` and `naming`. The instructions that receive a named kind are the element
and field reads listed in [[Eval Vm Tagged Aggregate]], the held parts of a match in [[Eval Vm Tagged Branch]], and the
element read of a `for` loop over an array in [[Eval Vm Tagged Loops]].

Resolved 2026-12-26, refs #1416.

- **Q:** Why attach the kind after the instruction is emitted and not as an argument of the emitter? **A:** The source
  attaches it after emission, so the emitters keep their signatures and only the callers that know the element's kind
  name the read.
