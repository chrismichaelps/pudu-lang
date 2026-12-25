---
type: module
path: "@root/src/Pudu/Backend/Emit/Frame/Value.hs"
fidelity: Active
aliases: [Backend Frame Values]
---
# Backend Frame Values

## Word-map helper admission (#810)

The four word tags require a Map[K, UInt64] receiver, one identical map
argument and identical map result. Reject mismatches as a located FrameFault
before C compilation. Select the corresponding typed keyed helper root.
Resolved Grill Log: no signed narrowing or reinterpretation of another cell
kind; the type-specific helper is emitted only after exact carrier admission.

Resolved Grill Log: the MultiMap lookup with a default admits only a map
with its exact key argument and its exact array or platform Int result.

## Purpose and interface

Export frameValue, slotText and cellMember. Translate pure FrameValue operations
to C expressions over stable frame->slots, preserving canonical integer kind
descriptors and shared arithmetic/shift diagnostic sites. Return Either FrameFault
(EmitState, expression Text, runtime root Set). No source evaluation, allocation,
implicit conversion, compiler/frontend import or host exception.

## Contract and failures

The private cell union uses integer for CoreIntegerType and scalar for Bool/Unit.
Text/Never payloads fail as data. Checked arithmetic, remainder, divide, shifts,
wrapping, saturation and comparisons select the existing production helpers;
logical binary operations are rejected because they require basic blocks.
Descriptor failures are located FrameFault data. Operands are already snapshots.
Only emitted values select helper roots; caller closes dependencies transitively.

## Resolved Grill Log

- **Q:** Re-evaluate a source operand while rendering? **A:** No; only slot reads occur.
- **Q:** Narrow a deferred positive integer? **A:** No; reuse the exact carrier.
- **Q:** Guess an integer descriptor? **A:** No; reject missing canonical metadata.

## Dependencies and consumers

[[Core Frame IR]] · [[Backend Emit State]] · [[Backend Emit Support]] · [[Backend Frame Bodies]]

## Grill Log

- **Q:** How are tags and payloads read? **A:** `FrameIsVariant` compares the box's first cell with the variant index, `FramePayload` reads a cell after the tag, and `FrameVariantName` answers the held variant's name as text (#525).

## Closures and tuple ordering (#555)

Resolved Grill Log: closures use their lifted function's maker, captures read
cells after cell 0, and tuple ordering checks both operands are comparable,
failing with the evaluator's `cannot apply < to a tuple and a tuple`
otherwise.

## Arrays (#556)

Resolved Grill Log: literals pass their cells to the type's maker; `get` and
indexing fail with E7004 at their own sites; other methods call the type's
helpers or the runtime.

## Str methods with collection results (#559)

The new text methods are plain runtime calls named after their parts.

## Integer conversion (#560)

The source slot's kind and the target pick one of four fit tests and
conversions in [[Native Integer Conversion]]; narrow to narrow is the same
value, normalised.

## Maps and sets (#561)

Keyed operations call the receiver type's helpers (the result type's, for
building from an array); `isEmpty` reads the root's size directly.

## Char from a code (#562)

`FrameCharOfCode` is the code's magnitude as a `uint32_t`.

## Range values (#564)

`FrameRangeValue` calls `pudu_range_make`; range operations come from
[[Backend Emit Range]] with their sites.

## Bytes (#565)

Each byte operation is one runtime call named by [[Backend Emit Bytes]].

## Foreign calls (#850)

`FrameForeign` emits the call through its declaration's wrapper ([[Backend Emit Foreign]]), registering the call's E7015 site.

## Resolved Grill Log for #876 — Native callback lowering

Callback operations and foreign pointer/context pairs have explicit frame
cases. Admission remains gated until their C runtime is emitted.

## Resolved Grill Log for #877 — Post-call settlement

Render settlement by calling the foreign-loan runtime after copying back the argument finals.

## Constant and output guards

Constant readiness flags are read through `PUDU_KEPT` and written through `PUDU_KEEP`, which pairs the flag update with the cell store. Hosted output writes are wrapped in `PUDU_HOSTED`.

## Referenced by

[[src/_MOC]] · [[Native Execution Frames]]

## Wide frame bridge (#506)

Use wide cells for 128-bit kinds and typed helper names for operations and selected roots. Comparisons choose the left integer operand kind, because their result is Bool. Shift counts remain platform Int cells. Resolved Grill Log: do not prefix comparison helpers twice, narrow deferred boundaries, or change eager operand snapshots. [[Native Wide Frame Bridge]].

## Floating operations (#512)

`cellMember` answers `floating` for both widths. Literals are written as
`UINT64_C(0x...)`. Negation is `pudu_float_neg`; `+ - * /` call
`pudu_float_add/sub/mul/div(left, right, narrow)` with `narrow` 1 for
Float32; comparisons call `pudu_float_eq/ne/lt/le/gt/ge`. Integer-only
operators on a float slot are a frame fault, since lowering never produces
them.

Resolved Grill Log: one helper call per Pudu operation keeps the evaluator's
round-after-every-operation rule and blocks contraction across operations.

## Text operations (#515)

`cellMember` answers `text`. Reads retain; literals use static bytes with no
owner; concatenation, display and show return new references. Comparisons go
through `pudu_text_compare`, which orders by bytes like Data.Text.

## Text methods (#516)

`FrameTextMethod` calls the matching [[Native Text Methods]] helper. Counting
methods return a `pudu_int`, predicates an `int`, text methods a new
reference. drop, take and repeat receive their E7004 sites.

## Trim and case mapping (#517)

The three methods call `pudu_text_trim`, `pudu_text_to_upper` and `pudu_text_to_lower`.

## Char values (#518)

`cellMember` answers `character` (a `uint32_t`). Literals are the scalar in
hex, comparisons are plain C comparisons, `code` is `pudu_make(c, 0)`.
Display calls `pudu_char_text`, show calls `pudu_char_show`, and charAt calls
`pudu_text_char_at` with its E7004 site.

## Tuples (#521)

`cellMember` answers `box`. Reads of any owned slot go through `retained`.
Construction, indexing, show and equality call [[Native Aggregate Emission]]
helpers. Ordering follows base's Ord defaults over compareValues, which are
written with `<=`: `x < y` is `compare y x > 0`, `x <= y` is
`compare x y <= 0`, `x > y` is `compare x y > 0`, `x >= y` is
`compare y x <= 0`. With the total order of #522 these equal the obvious
forms, but they stay written as base defines them so native follows the
interpreter even if a member order is ever not antisymmetric again. Resolved
Grill Log: before #522 a NaN member made `<` and `>` both true, and the
swapped forms are what matched it.

## Records (#521)

`cellMember` now delegates to [[Native Aggregate Emission]]'s `cellName`.
Rendering, show and equality use `isAggregate`, so records take the tuple
paths.

## Output Results (#566)

Resolved Grill Log: FrameOutputError calls pudu_output_write with the stream/newline flags and saved text slot; it selects output_error. This frame value is an ordered host effect, not a pure arithmetic operation. See [[Native Output Results]].

## First-class output builtins (#569)

Resolved Grill Log: FrameRuntimeKind selects the operand aggregate name helper, for sums or callables, with unchanged saved-slot ownership.

## Zero values (#638)

FrameZero emits zeroValue of the value's type. Resolved Grill Log: the same
zero the emitter already uses for an absent return.

ArrayReplaceAt emits the replace helper with an E7004 "index out of range" site at its span. (#649)

## BigInt (#800)

Conversions classify each side as one word, two words or BigInt. Every value fits a BigInt; a BigInt fits a fixed kind by `big_fits_int` or `big_fits_wide`. A BigInt literal needs `big_from_limbs`; display uses `text_display_big`.

## Decimal (#802)

Decimal literals, methods, operators with division's two failure sites, negation and display. `decimalFunction` names each method's runtime function.

## Native byte views (#827)

Delegate recognized byte-view FrameTextMethod values to [[Backend Frame Text Views]] before the unchanged scalar Str path. Pass slotText as a callback; preserve located faults and granular helper roots without importing compiler code. See [[Native Text Views]].

## Query contract (#814)

Validate each query carrier and arity before selecting helpers: predicates take one identical map argument and Bool result, count has no arguments and UInt128 result, members has no arguments and Array[UInt64] result with UInt64 key/payload. Reject every mismatch as FrameFault at the query span.

Resolved Grill Log: project existing checked semantics; no inference, fallback, unsafe cell reinterpretation or frame ABI change. Reuse granular runtime dependencies and existing numeric/array ownership kernels.

## Indexed stores (#840)

Emit KeyedPut as the `put` helper, KeyedMixHash as `pudu_mix_hash`, and KeyedHash by receiver carrier: text, bytes, word integer, wide integer or BigInt; any other carrier refuses. Resolved Grill Log: lowering shows other values as text first, so emission never guesses a rendering.

## Byte literals (#887)

`FrameBytesLiteral` registers its data with [[Backend Emit State]] and emits
`pudu_bytes_wrap(pudu_text_literal((const char *)pudu_byte_data_<n>, length))`:
the bytes live in a static table and are wrapped without copying, as text
literals already are. Resolved Grill Log: static storage has no owner to
release, so dropping the Bytes value frees only its box.

## Join element carriers (#956)

A Str array uses the text join helper. Other array carriers use a separate
helper that only reads the length and receives an E7001 site. The frame's
existing caller-blame rule applies when the method was taken as a value.

### Resolved Grill Log

never inspect a non-text cell as text. The empty answer
does not need a text member and is valid for every element type.

## Callback token operations (#956)

Render callback cells through [[Backend Emit Cell]]. Same-declaration equality
uses the stored registration identity.

### Resolved Grill Log

A callback token needs no aggregate helper for text or equality.

## Dynamic display (#956)

A display operation on a dynamic cell selects its payload's display helper.
Show uses the payload's show helper.

### Resolved Grill Log

Widening preserves whether the source operation asks for quoted text.

## Runtime kind reads (#956)

Resolved Grill Log: read the kind of a saved operand through its typed
cell. The emitter selects a static label or a runtime layout helper as
the value's shape requires.

## Stored callable dispatch (#956)

Resolved Grill Log: A closure-target test uses the linked body identifier stored with the closure. It leaves captures and source-level equality untouched.

## Exact range construction

Resolved Grill Log: range construction consumes already evaluated
exact integers. The new box retains both ends before operand cleanup.

## Replay callback identity guards

Resolved Grill Log: an identity guard from callable discovery
can refer to a copy eliminated by later layout settlement. Such
a guard is false because emitted values cannot hold that key.
A closure construction still requires its emitted body.

## Kept constants (#999)

- `FrameConstantReady`, `FrameConstantRead` and `FrameConstantKeep` emit the ready check, the kept read and the keep store. Read and keep retain by the value's kind, so the cell keeps one reference for the whole run.

Resolved Grill Log (#999): **Q:** Does a kept read transfer ownership? **A:** No; it retains, and any in-place update copies the kept value first, so the cell's reference is never consumed. _Rejected:_ moving the value out of the cell on read.

## Owned keyed receivers (#1019)

`KeyedInsert`, `KeyedPut` and `KeyedRemove` select the owned helper (`insertowned`, `putowned`, `removeowned`) only when the receiver's slot is the moved `$taken` slot. Any other receiver is borrowed and uses the plain helper.

Resolved Grill Log: the choice follows the receiver's slot name, so only a value the caller moved out of its binding can be rewritten in place.
