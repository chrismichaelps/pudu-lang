---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Vm Tagged]
---

# Eval Vm Tagged

## Purpose and interface

Facade of the tagged VM bridge for `pudu_vm_exec_tagged` (`cbits/vm/pudu_vm_core.c`). This module holds the
region planners for pure `while`, `for x in start..end` / `start..=end`, `for x in arr`, and `loop` forms, and
the public surface. The planning and execution machinery lives in the layered modules listed below, so this
file imports them and re-exports the public functions. When [[Eval Loop Unboxed]] declines a loop, or a
kernel runner asks for it, [[Eval Loop Kernel]] offers the region here before falling back to the ordinary
loop evaluator.

```haskell
data TaggedRegion
taggedWrittenNames :: TaggedRegion -> Set Text
planTaggedWhile :: Span -> Map Text (Int, TaggedKind) -> Located Expression -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedForRange :: Span -> Map Text (Int, TaggedKind) -> Maybe Text -> Int64 -> Int64 -> Bool -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedForArray :: Span -> Map Text (Int, TaggedKind) -> Maybe Text -> TaggedKind -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedInfiniteLoop :: Span -> Map Text (Int, TaggedKind) -> Located Block -> Evaluator (Maybe TaggedRegion)
planTaggedFunction :: Text -> Span -> [(Text, TaggedKind)] -> FunctionBody -> Evaluator (Maybe TaggedRegion)
executeTaggedRegion :: TaggedRegion -> Env -> [Value] -> Bool -> IO (Either (Eval Value) [(Text, Value)])
executeTaggedFunction :: TaggedRegion -> TaggedKind -> Int -> Env -> [Value] -> Bool -> IO (Maybe (Either (Eval Value) Value))
taggedResult :: TaggedRegion -> Maybe TaggedKind
classifyValue :: Value -> Maybe TaggedKind
whileLetBody :: Span -> Located Pattern -> Located Expression -> Located Block -> Located Block
```

When the arena would pass its 1 GiB cap, the runner returns `Nothing`, meaning "run the loop the ordinary
way"; [[Eval Loop]] then runs its own loop (see [[Eval Loop Kernel]] and [[Eval Vm Tagged Run]]).

## Module facade

| Module | Layer | Role |
|---|---|---|
| [[Eval Vm Tagged Isa]] | 0 | opcodes, encoding, range codes, fault codes |
| [[Eval Vm Tagged Kind]] | 0 | `TaggedKind`, `intSpecs`, classification, `joinKind` |
| [[Eval Vm Tagged State]] | 1 | planner state, registers, jump patching, region record, `Emitter` |
| [[Eval Vm Tagged Pack]] | 1 | packing values into slots and writeback |
| [[Eval Vm Tagged Inputs]] | 2 | arrays kept between entries of a run: the packed items of the last 8 arrays of 32 or more items (#1363) |
| [[Eval Vm Tagged Arith]] | 2 | operators per kind, checked and unsigned arithmetic, shift checks |
| [[Eval Vm Tagged Run]] | 2 | execution, arena growth, fault diagnostics |
| [[Eval Vm Tagged Reclaim]] | 2 | whether a loop turn gives back its arena memory: `Turn`, `openTurn`, `closeTurn` (#1360) |
| [[Eval Vm Tagged Call]] | 3 | inlined function and method calls |
| [[Eval Vm Tagged Branch]] | 3 | `if`, `if let`, `match` |
| [[Eval Vm Tagged Loops]] | 3 | `loop`, `while`, `while let`, and `for` over a range or an array, nested inside a region |
| [[Eval Vm Tagged Text]] | 3 | `display` and `show` of an integer or `Bool`, and `display` of text or a character, lowered to STR_OF; text joined to a shown value (#1360, #1413, #1414) |
| [[Eval Vm Tagged Character]] | 3 | `code()` of a character, and `charFromCode(value)` as an option of a character (#1413) |
| [[Eval Vm Tagged Numeric]] | 4 | float functions and the built-in methods of numbers, lowered by table (#1418) |
| [[Eval Vm Tagged Aggregate]] | 3 | records, arrays, maps, options |
| [[Eval Vm Tagged Path]] | 4 | writes into an array or record inside another, and the push or pop of such an array |
| [[Eval Vm Tagged Variant]] | 3 | variants of `Option` and declared sums: tags, tag tests, and payloads |
| [[Eval Vm Tagged Qualified]] | 1 | `Owner.name` paths: a module's or type's functions and scalar constants (#1358) |
| [[Eval Vm Tagged Emit]] | 4 | expression and statement emission; ties the `Emitter` knot |
| [[Eval Vm Tagged Function]] | 5 | a whole function that calls itself, planned as one region with frames of one width (#1212) |
| [[Eval Vm Tagged Reason]] | 5 | syntactic scan for the `vm fallback` reason |

The facade re-exports `whileLetBody`, which [[Eval Loop Kernel]] uses to build a `while let` as the `loop` it means.

The C side is [[pudu-vm-isa]], [[pudu-vm-value]], [[pudu-vm-core]], [[pudu-vm-jit]], and the map table in
[[pudu-vm-map]].

## Algorithm and invariants

- Outer bindings are classified by `classifyValue`:
  - `KindInt` for any integer kind in the spec table of [[Eval Vm Tagged Kind]].
  - `KindFloat` (`FloatValue Float64Width`), `KindBool` (`BoolValue`), `KindStr` (`StrValue`, read-only
    `==`, `!=`, `.isEmpty()`), and `KindBytes` (`BytesValue`, read-only `.length()`, `.isEmpty()`, `==`, `!=`).
  - `KindArray`: a homogeneous `ArrayValue` of scalar or `Str` elements. An empty array classifies, with
    `KindPending` elements until the first push fixes the kind. Supports `.length()`, `.isEmpty()`, `arr[i]`,
    `.push(e)`, `.set(...)`, and `arr = arr.remove(i).insert(i, v)`, which update in place. `.get(i)` returns
    `Option[T]` and remains on the general evaluator.
  - `KindRecord`: a `RecordValue` of scalar fields carrying its nominal owner. Reads are `rec.field`; record
    construction and assignment are supported.
  - `KindOption`: an `Option` of a classified payload, from `Some(e)`, `None`, `if let`, and `match`.
  - `KindMap`: a map of classified integer keys to scalar values, with `get`, `insert`, `contains`, `remove`,
    and `size`.
  - `KindTuple`: a flat `TupleValue` of scalar elements, read-only `t[0]`, `t[1]`.
  - Any other value kind rejects the region at plan time, so semantics remain identical to the general
    evaluator.
- Pure non-async free helper functions and nominal record methods (`v.method(...)`) inside tagged loops are
  inlined up to `maxInlineDepth = 4`, including early `return expr` statements. An inlined call may return
  any kind, including a record. See [[Eval Vm Tagged Call]].
- Non-empty homogeneous array literals lower into pre-packed `CArray` constant slots, enabling
  `for x in [c1, c2, ...]` inside loops and inlined helpers.
- Nested unlabeled `while`, `while let`, `loop`, `for x in low..high` / `low..=high`, and `for x in arr` loops lower inline
  with scoped `break` and `continue` patch lists, so multi-dimensional loops stay inside the ARM64 JIT.
- Both unresolved `IntegerValue` and typechecked `ResolvedInteger` literals lower into `KindInt` constants;
  `StringValue` literals lower into `KindStr` constants packed as zero-copy UTF-8 slices.
- Each virtual register occupies one 16-byte `pudu_val_t` slot, matching `cbits/vm/pudu_vm_value.h`.
- Constants are hoisted into pre-populated constant slots before loop entry. `Float64` comparisons `>`,
  `>=`, and `!=` lower to operand-swapped `OP_FCMP_LT`, `OP_FCMP_LE`, and `OP_FCMP_EQ` plus `OP_NOT`.
- Assignment to an aggregate name must be `a = a.push(e)`, `a = a.set(...)`, or `m = m.insert(k, v)` on the
  same name. a `let` of an aggregate shares the register and marks both names borrowed, so neither is mutated in place, unless the value is a freshly built record. See [[Eval Vm Tagged Aggregate]].
- Execution enters `pudu_vm_exec_tagged`, which dispatches eligible loops to the ARM64 JIT in
  `cbits/vm/pudu_vm_jit.c` and otherwise to the computed-goto engine in `cbits/vm/pudu_vm_core.c`. On ARM64 an
  instruction without machine code is a call into the interpreter's step for that instruction, so the rest of the
  region still runs as machine code. The planner refuses a region that holds CALL, TAILCALL or RET, and the engine runs
  it. See [[pudu-vm-jit]] and [[pudu_vm_plan]].
- Checked 64-bit integer overflow, divide-by-zero, range, shift, and constant step-limit faults map back to the
  exact `E7002`, `E7004`, `E7005` diagnostic and source span. See [[Eval Vm Tagged Run]].

## Failures and negative logic

Any unsupported expression, integer kind outside the spec table, `return` outside an inlined call, labeled
break or continue, or effectful call rejects the region at plan time and falls back cleanly to the boxed
kernel or general evaluator. A `match` that is not exhaustive by construction is refused
(see [[Eval Vm Tagged Branch]]). a `let` of an aggregate shares the register and marks both names borrowed, so neither is mutated in place, unless the value is a freshly built record. When a region falls back, the
kernel tallies `vm fallback: <reason>` under `pudu explain` (see [[Eval Vm Tagged Reason]]).

## Dependencies and consumers

Requires [[Eval Env]], [[Eval Value]], [[Float Literal]], [[Integer Literal]], [[Diagnostic Arithmetic]],
[[Compile Time Limits]], and `pudu_vm_exec_tagged` in `cbits/vm/pudu_vm_core.c`. Consumed by
[[Eval Loop Kernel]].

## Grill Log

- **Q:** Why a separate module instead of expanding `Unboxed.hs`? **A:**
  `Unboxed.hs` owns the 8-byte unboxed `int64_t` register file and ARM64 JIT
  loop/call engines; keeping the 16-byte `pudu_val_t` tagged planner separate
  preserves strict file modularity and keeps both files concise. _Rejected:_ folding tagged `Float64`/`Bool`
  planning into `Unboxed.hs`.
- **Q:** Why split the planner into layers (#1212)? **A:** Each file stays under 500 lines and imports only
  lower layers, so the module graph is acyclic. The one cycle, between expressions and statements, is broken
  by the `Emitter` record in [[Eval Vm Tagged State]]. See the per-module Grill Logs for the other decisions.

- **Q:** Which loops does the tagged bridge accept?
  **A:** Only pure `while` loops and `for` loops over ranges that mix `Float64`, platform `Int` and `Bool` values. Other regions stay on the ordinary interpreter path.
- **Q:** Where does the bridge hand control to native code?
  **A:** At `pudu_vm_exec_tagged`, after a plan is built from the loop. A region that cannot be planned is not sent to native code at all.

## Range bounds and plan revalidation (#1212)

`planTaggedForRange` reads the bounds of a range loop from the layout positions named `#low` and `#high`,
which follow the names the loop reads. The plan therefore does not depend on the bound values. `taggedPlanHolds`
is exported: it returns whether every callee the region inlined still resolves to the same closure body,
and [[Eval Loop Plan Cache]] calls it before reusing a cached plan. See [[Eval Vm Tagged State]] for the
recorded callees.

## Function regions (#1212)

`planTaggedFunction`, `executeTaggedFunction`, and `taggedResult` serve a closed module function that calls
itself. The plan is made by [[Eval Vm Tagged Function]], the run by [[Eval Vm Tagged Run]], and the answer kind
is read from the region with `taggedResult`. A loop region has no answer kind, so `taggedResult` is `Nothing`
for it. The tier that chooses between them is [[Eval Loop Tier]].

Resolved 2026-12-15, refs #1212: the facade exports these three names so the loop tier reaches a function
region only through this module, as it reaches a loop region.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Loop Kernel]] · [[VM-COVERAGE]] · [[Test Eval Loop Return]]


## Carried sums (#1351)

- Loops over a declared sum run on the tagged register engine when the sum is carried. See [[Eval Vm Tagged Kind]] and [[Eval Vm Tagged State]].

## Text and reclaim (#1360)

- `display` and `show` of an integer or a `Bool` lower to STR_OF (72), and `display` of a text is the text itself. `display` of a character lowers to STR_OF in the character form (#1413). A shown value joined to a text is one STR_PUT instruction (#1414). See [[Eval Vm Tagged Text]] and [[Eval Vm Tagged Character]].
- `Str.length()` lowers to STR_SCALARS (73). See [[Eval Vm Tagged Aggregate]].
- A loop turn whose body writes no container the turn did not make, and touches no map, may give back the arena memory it took, with ARENA_MARK (74) and ARENA_RESET (75). See [[Eval Vm Tagged Reclaim]] and [[Eval Vm Tagged Loops]].
- Regions that allocate take their arena from [[Eval Vm Memory]], which keeps up to 16 blocks of 4 MB or less between runs (#1424).
- The four opcodes run in the VM's own dispatch loop. The generated-code path does not take them.

## Kept inputs and smaller arena (#1363)

- A loop entered many times over one array packs that array once. [[Eval Vm Tagged Inputs]] keeps the last 8 arrays of 32 or more items, found by identity, and answers a region's inputs from them. Only an input the region never writes may use kept items.
- The arena starts at 32 KiB and grows eightfold when a run falls short. See [[Eval Vm Tagged Run]].
- The names a loop reads are worked out once, when the enclosing function is compiled. See [[Eval Loop]].

## Loops that return (#1406)

A `return` or a `?` inside a loop that the planner lowers runs in the loop engine instead of leaving the loop to the
evaluator. The value of the return goes to an answer register that the plan allocates before the loop is lowered
(`entering`), and the kind of that register is joined over every return of the loop. `?` takes the same path, through
the return lowering in [[Eval Vm Tagged Branch]].

The loop has two ways out of its body: the normal exit and a return. The normal exit sets a flag register to false and
skips the return path. A return sets the flag to true and falls into the same path. Both reach the single halt of the
region, which is the last instruction, because the native translation takes a program to its end at the last
instruction. [[Eval Vm Tagged Run]] then reads the written names and, when the flag is true, the answer with its kind.
[[Eval Loop Tier]] stores the names first and then returns the value from the function.

A bare `return` is lowered only for the loop itself: not inside a called body (the `tWithin` calls are empty) and not in a
function that calls itself. A bare return answers unit. A return whose value is a map, or whose kind is still pending,
keeps the loop on the evaluator. The write into the answer register is followed by a jump out of the loop, so
[[Eval Vm Tagged Reclaim]] does not count it as a write that stops a turn's memory being given back.

See [[Eval Vm Tagged State]] for the fields that carry the answer, [[Eval Vm Tagged Emit]] for the lowering of the
statement, and [[Test Eval Loop Return]] for the agreement with the evaluator.

