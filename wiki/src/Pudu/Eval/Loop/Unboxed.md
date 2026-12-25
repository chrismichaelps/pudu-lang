---
type: module
path: "@root/src/Pudu/Eval/Loop/Unboxed.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Loop Unboxed]
---

# Eval Loop Unboxed

## Purpose and interface

A computed-goto C11 register bytecode VM (`cbits/vm/`, compiled with `-O3`) for
proven pure `while` loops and `for x in start..end` / `start..=end` range loops
whose condition, body, local `let` bindings, `if`/`else` expressions, bitwise
and bitwise operations, and bounded pure `Int` helper calls plan entirely into the
platform-signed 64-bit integer grammar, and whose outer captured bindings are
all platform `Int` values. Constant literals are hoisted once into pre-populated
constant registers before loop entry, and pure immutable `let` bindings whose
right-hand side produces a fresh register bind directly without redundant moves.
[[Eval Loop Kernel]] offers both `while` and bounded `for`-range regions
directly to this module so eligible loops execute inside the zero-allocation VM;
otherwise the existing boxed kernel or general evaluator executes unchanged.
Both execution paths share one admission discipline, one lexical commit, and
one set of `E7002`/`E7004`/`E7005` diagnostics.

The C11 VM is organized into strict acyclic dependency layers under `cbits/vm/`:
Layer 0 (`pudu_vm_isa.h`), Layer 1 (`pudu_vm_arena.h`, `pudu_vm_value.h`, `pudu_vm_verify.h`),
Layer 2 (`pudu_vm_ops.h`, `pudu_vm_frames.h`, `pudu_vm_jit.c`), Layer 3 (`pudu_vm_core.c`),
and Layer 4 domain kernels (`pudu_vm_html.c`, `pudu_vm_http.c`, `pudu_vm_json.c`, `pudu_vm_str.c`, `pudu_vm_checksum.c`, `pudu_vm_sort.c`).
On ARM64 hosts, `pudu_vm_jit.c` compiles Layer 0 loop and self-recursive call bytecode directly to native machine code backed by a thread-local content-hashed JIT code cache: loops pin virtual registers `v0..v15` directly into AArch64 hardware registers `x0..x15` with 16-byte loop header alignment and single-use comparison-branch fusion, while pure 1-arg and 2-arg self-recursive calls use hoisted register-window depth bounds and generation-stamped L1 memoization (mirrored in `pudu_vm_core.c` for non-ARM64 targets). Layer 4 `pudu_vm_sort.c` pairs adaptive 8-bit LSD radix sort (using sign-bit XOR keys) with an in-place introsort fallback.

## Algorithm and invariants

Outer loop bindings occupy registers `0..N-1` in a flat `Int64` register file;
local `let` bindings, inlined helper parameters, and expression temporaries
occupy distinct registers `>= N` allocated sequentially. Instructions are
bit-packed into 64-bit words (`bits 0..7` opcode `0..19`, `bits 8..23` `dst`,
`bits 24..39` `src1`, `bits 40..55` `src2` or jump target PC; `OP_LOAD_IMM`
consumes the following 64-bit word as a signed `int64_t`). The VM executes via
a single `foreign import ccall unsafe "pudu_vm_exec"` call into
`cbits/pudu_vm.c`, which dispatches with computed-goto (`goto *dispatch[op]`)
and a portable `switch` fallback.

Checked 64-bit arithmetic uses compiler overflow builtins
(`__builtin_add_overflow`, `__builtin_sub_overflow`, `__builtin_mul_overflow`)
with portable bit-level fallbacks and explicit `b == 0` and `INT64_MIN / -1`
guards, returning a fault code and faulting PC so `Unboxed.hs` reconstructs the
exact `E7004`/`E7005` diagnostic and original source span via `abortAt`.
`OP_LOOP_BACK` enforces the constant step-limit boundary (`E7002`) once per
iteration on the back-edge. Left-to-right argument and binary-operand
evaluation snapshots mutable registers before side-effecting sub-expressions
and checks `envDepth < callLimit` before inlining calls. Exactly one
`IntValue PlatformSigned` is boxed per written outer binding on clean exit.

## Failures and negative logic

Shift operators (`<<`, `>>`) are not lowered into this VM; a region that contains one falls back, because the
count must be checked and only the tagged VM checks it. Any unsupported syntax, non-platform integer kind (suffix widths, BigInt),
float, index, member, record, effect, transfer, `break`/`return`, nested loop,
recursive call beyond inline depth `4`, or call-depth boundary violation rejects
the region at plan time and falls back to the boxed kernel or general
evaluator; a runtime initialization mismatch (any outer binding not a platform
`Int`) likewise falls back before executing any VM instruction. No source name,
benchmark size, or trip count enables or steers the path.

## Dependencies and consumers

Requires [[Eval Env]] spans, depth, and kind lookup, [[Eval Match]] literal
decoding, [[Integer Literal]] kind names, [[Diagnostic Arithmetic]] for the
shared `E7004`/`E7005` refusal text, [[Compile Time Limits]] for the iteration
boundary, and `cbits/pudu_vm.c`. Consumed only by [[Eval Loop Kernel]].

## Grill Log

- **Q:** Why a second execution representation inside the kernel? **A:** The
  measured dependency profile attributes the Loop workload entirely to
  `Pudu.Eval.Loop.Kernel` (2.16 GB ticky, ~27 closures per iteration, 778
  bytes allocated per iteration), so per-scalar `Value` boxing, not syntax
  dispatch, is the measured cost. _Rejected:_ profile-guided special-casing of
  benchmark names, and changing public evaluation semantics.
- **Q:** Why not keep the boxed `scalar`/`checkedResult` helpers for exact
  semantics? **A:** Their observable contract is the diagnostic, not the box.
  The unboxed path reuses the same abort builder and kind names so refusal
  text and spans are identical; the focused fixture pins E7004/E7005/E7002
  and the full suite runs the same programs under both paths.
- **Q:** Why 64-bit slots instead of `Int#` array primops? **A:** GHC 9.10 has
  no checked `Int64#` arithmetic and its signed comparisons are `Int64#`-typed
  (`ltInt64#`…); keeping arithmetic as machine `Int#` with carry flags and
  converting only at reads/writes/comparisons keeps one representation with no
  silent widths. _Rejected:_ `unsafeCoerce`-style width punning.
- **Q:** Why refuse minBound/-1 division explicitly? **A:** `quotInt#` of the
  extreme pair is undefined at the machine level (hardware trap risk), while
  the boxed path computes the exact Integer quotient and refuses E7005
  ("divide"). The explicit pin reproduces the refusal and never executes the
  trap.
- **Q:** Does the step limit still apply? **A:** Yes; checked at the loop top
  with the same threshold and span, unconditionally when effects are not
  admitted, so constant evaluation refuses exactly as before.

## Engine allowance (#1325)

Loops and self-calling functions run through [[Eval Vm Engine]]. A run starts with an allowance (`Steps` of
`firstSteps`, or `UntilStopped` for a large input; see that page). A run that exhausts a `Steps` allowance runs
again with `UntilStopped`. Only a folding run keeps its constant step limit. While a run is `UntilStopped`, the
asking thread can be interrupted, and the run stops at its next back edge or call.

Resolved 2026-12-24, refs #1325.

- **Q:** Why start with a counted allowance instead of the patient call? **A:** A counted run is cheap to enter,
  and most loops end inside the first allowance. The patient call is taken only by a run that needs it. See
  [[Eval Vm Engine]].

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[src/_MOC]] · [[Eval Loop Kernel]] · [[Eval Loop Step]] · [[Eval Vm Engine]] ·
[[Performance Constitution]] · [[Backend Performance Delivery]]

## Lowered call trace (#1336)

`vmWithin` holds the calls the unboxed machine is currently inside. A function inlined into its caller pushes a call record for its name and site, and `vmSpans` stores each recorded span together with that list, so a faulting instruction of a body lowered in place reports the calls around it.

## Declaring scope (#1353)

- A bounded `Int` helper inlined into a region reads the names of its body in the scope where the helper was declared, as [[Eval Vm Tagged Call]] does. A loop in another module cannot change what the helper calls.
