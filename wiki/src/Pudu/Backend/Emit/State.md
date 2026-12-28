---
type: module
path: "@root/src/Pudu/Backend/Emit/State.hs"
fidelity: Active
domain: "[[Core IR]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
aliases: [Backend Emit State]
tags: [module, backend, codegen]
---
# Backend Emit State

## Purpose

Own deterministic output state, diagnostic-site baking, byte escaping, and temporary allocation.

## Interface

Exports EmitState fields, emptyEmitState, line, freshTemp, textOfInt, overflowSite, divideByZeroSite, callDepthSite, operatorFailureSite, shiftSites, renderSites, cString, cStringBytes, and profileLabel.

The `Site` record has the field `siteNotes :: [Text]`, the note lines printed after its excerpt.

## Algorithm and invariants

Output and site lists accumulate in reverse; counters increase monotonically across the translation unit. Site geometry uses the shared diagnostic renderer. UTF-8 bytes escape as three-digit octal sequences; question marks also escape to prevent C11 trigraph replacement. No source-dependent preprocessor behavior is allowed. `profileLabel role name identity` builds the assembler label of a generated function from its role, Pudu name and index: characters outside `A-Za-z0-9` become `_`, and the name is capped at 96 characters.

## Negative logic

No frontend or evaluator dependencies, IO, environment reads, or semantic inference.
Only lowered Core IR reaches this boundary. Source text never becomes executable C.

## Dependencies and consumers

Uses [[Source]], [[Diagnostic Render]], [[Diagnostic Arithmetic]], [[Diagnostic Evaluation]], and [[Pudu Core]]. Consumed by [[Backend Emit]].

## Grill Log

- **Q:** What is a text failure site? **A:** A site with a code, help and place but no fixed message, for refusals whose message is built when they happen (#525).

- **Q:** Why extract this responsibility? **A:** It has a stable pure interface and keeps the emitter below 500 lines. The split preserves output ordering and diagnostic geometry. Rejected: a single growing emitter.
- **Q:** May extraction change semantics? **A:** No; eager evaluation is sequenced by the emitter, while this module supplies representation and assembly primitives. Rejected: backend inference.

- **Q:** Does a profiler label rename the calls? **A:** No. A label on the first declaration renames the symbol without touching any reference, so the indexed names stay in the generated C.

## Function numbers (#555)

Resolved Grill Log: `emitFunctionIds` maps a function key to its frame-table
number.

## Helped sites (#564)

`helpedFailureSite` makes a site with a fixed message and help.

## Referenced by

[[Backend Emit]] · [[src/Pudu/Backend/_MOC]]

## Resolved loop state (#489)

State also owns the active map from numeric loop identities to optional scalar result slots, plus sets of emitted break and continue references. Loop emission restores the enclosing slot map after its lexical region; transfer-reference sets accumulate so nested loops can reference outer labels.

- **Q:** May source label text identify a target? **A:** No; only lowering's resolved CoreLoopId is accepted. Rejected: name lookup during emission.


## Explicit scalar runtime refusals (#494)

Export operatorFailureSite :: EmitState -> Span -> Text -> (EmitState, Int), baking shared E7001 with the supplied canonical operator message and no help. Reuse ordinary site geometry/escaping.

Resolved Grill Log: reproduce actual interpreter dispatch, canonical settled kinds, operand order and diagnostic spans; never classify print Result as unit or implement invalid operations as integer arithmetic. No syntax/inference change.

## Platform Int operators (#495)

Export shiftSites :: EmitState -> Span -> IntegerKind -> (EmitState, Int, Int). Append negative then oversized count sites with shared E7004 message/help and ordinary excerpt geometry.

Resolved Grill Log: use defined unsigned bit patterns, validate counts before shifts, and prove signed arithmetic bounds before evaluation. The actual interpreter determines results, effect order and exact diagnostic vocabulary. No syntax or type-inference change.

## General failure sites (#516)

`failureSite state span code message` records a site for any runtime refusal
whose code and message are fixed at emission, such as E7004 for text counts.

## Byte data (#887)

`byteData` registers a byte literal's data and answers the index of its
table, sharing one table for equal data; `renderByteData` writes the
tables as `static const unsigned char pudu_byte_data_<n>[]` initializers
beside the site table. Resolved Grill Log: **Q:** Emit the bytes as a C
string literal? **A:** No. _Rationale:_ C guarantees string literals only up
to 4095 bytes and the leak builds reject longer ones; an array initializer
has no such limit. _Rejected:_ adjacent string pieces, which still form one
overlong literal.

## Derive notes (#959)

`siteAt` renders the notes of a span generated from a derive, read from `spanOrigin`: `derive definition (file:line:column)` then `derive requested here (file:line:column)`, as the interpreter's diagnostic prints them. `renderSites` emits them as one `notes` string of `   = note: ...` lines, or `NULL`. Resolved Grill Log: render at emit time, where the sources are; the C runtime prints the baked text.

## Kept constants (#999)

- `emitConstants` registry: `constantCell` gives the same index for every read of a name; `renderConstantCells` writes file-scope `pudu_constants[]` cells and `pudu_constants_ready[]` flags.

Resolved Grill Log (#999): **Q:** Why key cells by name rather than by read site? **A:** Every read of one constant must reach the same cell so it holds one value for the run. _Rejected:_ a cell per read site, which would build and hold a separate copy at each.

Each kept cell holds its reference until the program ends. The first keep registers `pudu_constants_release` with `atexit` once, through `pudu_constants_arrange`, and that function releases every built cell by its type, so a kept value is never counted as memory the program lost and the allocation-balance tests stay exact. `emitConstants` records each cell's name and type, and `FrameConstantReady` carries the constant's type, so whichever read registers a cell first records the type its release needs. `constantRelease` in `Backend/Emit/Frame.hs` is rendered after the aggregate helpers because it calls their drop helpers. The full property suite passes 903 of 903.

## Parallel programs (#1292)

The emitter defines `PUDU_PARALLEL` for a program that starts threads, uses no foreign block, callback, window or audio device, and is built as an executable. In that mode the kept-constant release registered with `atexit` is skipped while started threads still run, so no thread reads a cell that has been freed. See [[Native Share Counts]].
