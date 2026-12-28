---
type: module
path: "@root/test/Pudu/Eval/VmDifferentialSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [test, runtime, vm, differential]
aliases: [Test Eval Vm Differential]
---

# Test Eval Vm Differential

## Purpose and interface

Differential, verifier, and memory-bounds property suite for the layered C11 VM
(`cbits/vm/pudu_vm_core.c`, `pudu_vm_jit.c`, `pudu_vm_verify.h`, `pudu_vm_html.c`,
`pudu_vm_json.c`). Runs identical bytecode streams through both the Tier-1
computed-goto interpreter (`pudu_vm_exec_interp`, `pudu_vm_exec_tagged_interp`,
`pudu_vm_exec_call_interp`) and the Tier-2 ARM64 JIT (`pudu_vm_exec`,
`pudu_vm_exec_tagged`, `pudu_vm_exec_call`) to assert bit-for-bit semantic
equivalence on outputs, faults, and faulting PCs.

```haskell
testVmIntDifferential :: IO Property
testVmFloatDifferential :: IO Property
testVmAggregateDifferential :: IO Property
testVmCallDifferential :: IO Property
testVmBytecodeVerifier :: IO Property
testVmEscapeBounds :: IO Property
```

## Algorithm and invariants

- `testVmIntDifferential`: generates randomized valid integer, bitwise, shift,
  comparison, checked-arithmetic, division, remainder, and loop bytecode
  programs with edge-case registers (`0`, `1`, `-1`, `INT64_MIN`, `INT64_MAX`),
  validates each with `pudu_vm_verify_chunk`, and asserts identical fault code,
  faulting PC, and final register state between Tier-1 and Tier-2.
- `testVmFloatDifferential`: generates randomized `Float64` (`FADD`/`FSUB`/
  `FMUL`/`FDIV`/`FNEG`/`FCMP_LT`/`FCMP_LE`/`FCMP_EQ`, including `NaN`, `-0.0`,
  `Infinity`) loops and asserts identical fault codes and IEEE-754 bit patterns.
- `testVmCallDifferential`: runs self-recursive `fib`, `paths`, and stack-limit
  programs through `pudu_vm_exec_call` vs `pudu_vm_exec_call_interp`.
- `testVmBytecodeVerifier`: checks that `pudu_vm_verify_chunk` rejects empty
  chunks, invalid opcodes, truncated `OP_LOAD_IMM`, out-of-range registers,
  out-of-range jump targets, jumps into immediate words, and missing terminators.
- `testVmEscapeBounds`: writes canary sentinel bytes past `dst_cap` and asserts
  `pudu_vm_html_escape` and `pudu_vm_json_escape` return `-2` without writing
  past `dst_cap` on every undersized buffer.
- Every direct call to the register entries passes the `limit` and `running` bounds.

## Resolved Grill Log

- **Q:** Why test C VM entry points directly in addition to Pudu source specs?
  **A:** Direct bytecode differential testing exercises every opcode, register
  aliasing combination, IEEE-754 edge case, and malformed bytecode boundary
  without waiting for surface syntax to hit them. _Rejected:_ relying only on
  end-to-end Pudu program tests.

## Grill Log

- **Q:** Why are the C VM entry points tested directly as well as through Pudu source?
  **A:** Direct bytecode testing reaches every opcode, register aliasing case, IEEE-754 edge and malformed bytecode boundary without depending on the surface syntax reaching them.
- **Q:** What reference does the recursive `fib` case compare against?
  **A:** The Tier-1 interpreter. The JIT result must match it for every `n` in the stated range.

## Referenced by

[[src/Pudu/Eval/_MOC]]
