---
type: module
path: "@root/src/Pudu/Eval/Vm/Tagged.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Vm Tagged]
---

# Eval Vm Tagged

## Purpose and interface

Layer 5 Haskell bridge for `pudu_vm_exec_tagged` (`cbits/vm/pudu_vm_core.c`),
accelerating pure `while` and `for x in start..end` / `start..=end` loops that
mix `Float64`, platform `Int`, and `Bool` values. When [[Eval Loop Unboxed]]
declines a loop because it contains floating-point or boolean outer bindings or
floating-point arithmetic, [[Eval Loop Kernel]] offers the region here before
falling back to the boxed Haskell loop evaluator.

```haskell
data TaggedRegion
taggedWrittenNames :: TaggedRegion -> Set Text
planTaggedWhile :: Span -> Map Text (Int, TaggedKind) -> Located Expression -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedForRange :: Span -> Map Text (Int, TaggedKind) -> Maybe Text -> Int64 -> Int64 -> Bool -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedForArray :: Span -> Map Text (Int, TaggedKind) -> Maybe Text -> TaggedKind -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedInfiniteLoop :: Span -> Map Text (Int, TaggedKind) -> Located Block -> Evaluator (Maybe TaggedRegion)
executeTaggedRegion :: TaggedRegion -> Env -> [Value] -> Bool -> IO (Either (Eval Value) [(Text, Value)])
classifyValue :: Value -> Maybe TaggedKind
```

## Algorithm and invariants

- Outer bindings are classified by `classifyValue` into `KindInt`
  (`IntValue PlatformSigned`), `KindFloat` (`FloatValue Float64Width`),
  `KindBool` (`BoolValue`), `KindStr` (`StrValue`, read-only `==`/`!=`/`.isEmpty()`),
  `KindBytes` (`BytesValue`, read-only `.length()`, `.isEmpty()`, `==`/`!=`),
  `KindArray` (homogeneous `ArrayValue` of scalar or `Str` elements, supporting
  `.length()`, `.isEmpty()`, `arr[i]`, and in-place element update via
  `OP_ARRAY_SET` for `arr = arr.remove(i).insert(i, v)` and direct 3-argument
  setter wrappers; `.get(i)` returns `Option[T]` and stays on the general
  evaluator), `KindRecord` (flat `RecordValue` of scalar fields carrying its
  nominal owner for method inlining, read-only `rec.field`), or `KindTuple`
  (flat `TupleValue` of scalar elements, read-only `t[0]`, `t[1]`).
  Any other value kind rejects the region at plan time so semantics remain
  identical to the general evaluator.
- Pure non-async free helper functions and nominal record methods (`v.method(...)`)
  inside tagged loops are inlined up to `maxInlineDepth = 4` (including early
  `return expr` statements lowered to result-register moves and exit jumps)
  when all argument kinds classify cleanly, flattening helper and method calls
  directly into the ARM64 loop body without allocating call frames.
- Non-empty homogeneous array literals (`[c1, c2, ...]`) lower into pre-packed
  `CArray` constant slots (`KindArray`), enabling `for x in [c1, c2, ...]`
  inside loops and inlined helpers.
- Nested unlabeled `while`, `loop`, `for x in low..high` / `low..=high`, and
  `for x in arr` loops lower inline with scoped `break`/`continue` patch lists
  so multi-dimensional loops stay inside the ARM64 JIT without crossing the FFI
  boundary per outer iteration.
- Both unresolved `IntegerValue` and typechecked `ResolvedInteger` literals
  lower into `KindInt` constants; `StringValue` literals lower into `KindStr`
  constants (`CStr`) packed as zero-copy UTF-8 slices alongside outer string
  bindings.
- Each virtual register occupies one 16-byte `pudu_val_t` slot
  (`uint32_t kind`, `uint32_t len`, 8-byte `int64_t` / `double` payload) matching
  `cbits/vm/pudu_vm_value.h`.
- Constants (`Int64`, `Double`, `Bool`, `Text`) are hoisted into pre-populated
  constant slots before loop entry; `Float64` comparisons `>`, `>=`, and `!=`
  lower to operand-swapped `OP_FCMP_LT`, `OP_FCMP_LE`, and `OP_FCMP_EQ` +
  `OP_NOT`.
- Pure non-async helper function calls inside tagged loops are inlined up to
  `maxInlineDepth = 4` when all argument kinds classify cleanly (`KindInt`,
  `KindFloat`, `KindBool`, `KindStr`, `KindArray`, `KindRecord`), flattening
  helper calls such as `dot(a, b)` directly into the ARM64 loop body without
  allocating call frames.
- Execution enters `pudu_vm_exec_tagged` (`cbits/vm/pudu_vm_core.c`), which
  dispatches eligible `Float64`/`Int`/`Bool`/`Array`/`Record`/`Str` loops
  directly to the ARM64 hardware JIT (`pudu_vm_jit_exec_tagged` in
  `cbits/vm/pudu_vm_jit.c`, backed by the thread-local content-hashed JIT code
  cache) and falls back cleanly to the computed-goto C11 engine on non-ARM64
  targets.
- Checked 64-bit integer overflow, divide-by-zero, and constant step-limit
  faults map back to the exact `E7002`/`E7004`/`E7005` diagnostic and source
  span.

## Failures and negative logic

Any unsupported expression, non-`Float64` float width, non-platform integer
kind, `return`, labeled break/continue, or effectful call rejects the region
at plan time and falls back cleanly to the boxed kernel or general evaluator.
Nested unlabeled `while` loops inside a tagged region lower inline with scoped
`break`/`continue` patch lists so multi-dimensional loops stay inside the ARM64
JIT without crossing the FFI boundary per outer iteration.

## Dependencies and consumers

Requires [[Eval Env]], [[Eval Value]], [[Float Literal]], [[Integer Literal]],
[[Diagnostic Arithmetic]], [[Compile Time Limits]], and `pudu_vm_exec_tagged`
in `cbits/vm/pudu_vm_core.c`. Consumed by [[Eval Loop Kernel]].

## Resolved Grill Log

- **Q:** Why a separate module instead of expanding `Unboxed.hs`? **A:**
  `Unboxed.hs` owns the 8-byte unboxed `int64_t` register file and ARM64 JIT
  loop/call engines; keeping the 16-byte `pudu_val_t` tagged planner separate
  preserves strict file modularity and keeps both files concise. _Rejected:_
  folding tagged `Float64`/`Bool` planning into `Unboxed.hs`.

## Grill Log

- **Q:** Which loops does the tagged bridge accept?
  **A:** Only pure `while` loops and `for` loops over ranges that mix `Float64`, platform `Int` and `Bool` values. Other regions stay on the ordinary interpreter path.
- **Q:** Where does the bridge hand control to native code?
  **A:** At `pudu_vm_exec_tagged`, after a plan is built from the loop. A region that cannot be planned is not sent to native code at all.

## Referenced by

[[src/Pudu/Eval/_MOC]]
