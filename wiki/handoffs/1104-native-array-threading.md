---
type: handoff
status: ACTIVE
issue: 1104
aliases: [Native Array Threading]
---

# Native Array Threading

Implementer owns the tail-move rule for shapes the pass does not model and the literal-argument rule in the array receiver take. Role transition: none declared for this slice. Independent Language Architect review and Forensic Guardian wiki-parity review are pending.

## Scope

An unmodeled statement or expression shape (a loop, a match, an if, a return) in [[Compiler Lower Tail Move]] blocks only the locals it mentions, found by a generic walk, instead of every earlier read. [[Compiler Lower Array]] `takeReceiver` treats an array literal of independent elements as an independent argument, so `out = f(out, [7u32, 3u32])` passes `out` by move. Two allocation-budget properties in [[Native Frame Runtime Tests]] cover threaded arrays.

## Owned files

- `packages/pudu/v0.1/src/Pudu/Compiler/Lower/TailMove.hs`
- `packages/pudu/v0.1/src/Pudu/Compiler/Lower/Array.hs`
- `packages/pudu/v0.1/src/Pudu/Compiler/Lower/Tuple.hs`
- `packages/pudu/v0.1/src/Pudu/Compiler/Lower/Convert.hs`
- `packages/pudu/v0.1/src/Pudu/Compiler/Frame/Body.hs`
- `packages/pudu/v0.1/src/Pudu/Backend/Emit/Frame/Body.hs`
- `packages/pudu/v0.1/src/Pudu/Backend/Runtime/Frame.hs`
- `packages/pudu/v0.1/lib/Std/Mobile/Stream.pudu`
- `packages/pudu/v0.1/lib/Std/Mobile/View.pudu`
- `test/Pudu/Backend/FrameRuntimeSpec.hs`

## Known limits

None on the native array-threading and mobile-view benchmark slice; full test verification is in progress.

## Exact next action

Finish running the compiler and native test suites, verify `-Werror`, commit cleanly on `fix/1104-native-array-threading`, and prepare for Language Architect + Forensic Guardian review.

## Referenced by

[[handoffs/_MOC]] · [[Compiler Lower Tail Move]] · [[Compiler Lower Array]] · [[Native Frame Runtime Tests]] · [[NATIVE-OWNERSHIP]] · [[NATIVE-ARRAYS]]
