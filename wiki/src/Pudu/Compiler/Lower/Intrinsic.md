---
type: module
path: "@root/src/Pudu/Compiler/Lower/Intrinsic.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Intrinsic]
---
# Compiler Lower Intrinsic

Word-map algebra (#810): register exact solved binary map signatures through
wordMapCallable with ordinary per-tag uncounted builtin metadata. Resolved
Grill Log: consume the checked callable type; no specialization is guessed
from written type syntax. Existing name resolution retains nearer bindings.

Export lowerIntrinsicValue :: LowerState -> Span -> Text -> Maybe Lowered.
Recognize standard-stream and display/show prelude values after the caller
resolves nearer declarations. Validate exact solved callable types, then
register Core functions and builtin metadata under reserved keys. Stream
bodies take Str and share outputResult; rendering bodies use CoreDisplay or
CoreShow with the represented parameter type. Restore caller-local state
while retaining new context products.

## Resolved Grill Log

Builtin identity is per tag, never per reference span or generic caller.
Generated bodies carry no hidden environment and no counted source call.
Their output/Result semantics are shared with direct calls. Refuse missing or
unrepresented facts with an explicit located diagnostic; never infer a type.
No source evaluator invocation, alternate output adapter or borrowed capture.

## Grill Log

- **Q:** What type does a `panic` value get when it is bound to a function-typed local?
  **A:** Checking binds no type for `panic`, so its reference reads as an error type unless the binding names one. The lowering uses `fn(Str) -> Never`, the one signature every call through it accepts.
- **Q:** Does a callable builtin accept any solved signature?
  **A:** No. Nothing is built when the solved signature is not one this builtin supports, so an unsupported shape is refused rather than lowered incorrectly.

## Referenced by

[[Native Output Callable Values]] · [[Compiler Lower Body]] · [[Compiler Lower Call]] · [[src/Pudu/Compiler/_MOC]]

## Rendering callable values (#575)

Rename the entry point lowerIntrinsicValue. Recognize display/show with exact
one-argument represented callable facts and Str results. Register separate
bodies keyed by full canonical CoreType; use CoreDisplay/CoreShow directly.
Resolved Grill Log: per-tag closureSite identity survives specialization while
function bodies/ABIs remain distinct. Preserve existing output keys, restore
caller state and retain context products. See [[Native Rendering Callables]].

## Collection callable values (#631)

charFromCode, bytesOf, mapOf and setOf register bodies keyed by the full
solved CoreFunctionType, built by the Convert, Bytes and Keyed builders their
direct calls use. A Keyed body that may meet an unorderable key refuses at
the caller through CoreFailCaller.
Resolved Grill Log: one Core definition per builtin; per-tag identity; no
synthetic source call. See [[Native Collection Callables]].

## Stopping builtin values (#633)

panic and convertInteger register bodies from [[Compiler Lower Stop]] for any
represented one-argument signature; panic needs a Str parameter.
Resolved Grill Log: refusals point at the value call through CoreFailCaller;
identity stays per tag. See [[Native Stopping Builtins]].

## Any arity and annotated panic (#633)

register takes every parameter type, numbering locals from zero and keeping
the single-parameter name `value`. annotatedPanic lets `let stop: fn(Str) ->
Never = panic` bind, reading the written annotation because checking gives
panic no type (#634); other annotations still refuse.
Resolved Grill Log: trusting any annotation would let calls with unchecked
argument types through, so only panic's own signature is taken.

Closure info passes closureMethod = Nothing. (#644)

## Decimal callable values (#806)

Recognize all seven decimalCallable descriptors after nearer declarations
resolve. Require equality with the exact checked CoreFunctionType; missing
or mismatched facts refuse at the reference. Register the shared Decimal
builder under the ordinary reserved builtin key and per-tag identity.

Resolved Grill Log: the reference span contains a function fact, not its
Option result. Pass the descriptor's validated result to the shared answer
builder instead of reading that span as a result. Intrinsic frames keep
their existing uncounted ABI, rendering, identity and ownership behavior.

## Native byte views (#827)

Register the six exact monomorphic textCallable signatures through the ordinary per-tag builtin machinery. Reuse direct-call bodies and validated Option results instead of reading a function-reference span as a result layout. Preserve entry rendering, identity and call metadata. See [[Native Text Views]].

## Indexed stores (#840)

The five store primitives are first-class through storeCallable with caller blame. Resolved Grill Log: exact solved signatures only; a mismatch refuses at the reference.

## Host callables (#846)

The seven concurrent builtins are first-class through `concurrentCallable`
after the store builtins and before SwissTable. Resolved Grill Log: exact
solved `CoreFunctionType`s only; a mismatch refuses at the reference, and
direct calls and callable bodies share the same builder.

## Runtime layouts in stored methods and builtins (#956)

Resolved Grill Log: Regenerate rendering, output, stopping and compatible collection bodies for their actual native operands. The generated body keeps its builtin identity and caller-site behavior.

## Runtime keyed layouts (#956)

Resolved Grill Log: A specialized keyed constructor derives its result layout from the lowered array before building its native callable body.

## Byte constructor calls

Register the stored byte constructor with its shared argument builder
and caller-attributed diagnostics.

Resolved Grill Log: registration keeps the checked function shape and
the existing builtin identity.

## Stored character conversion

Resolved Grill Log: specialize stored character conversion for the
selected argument layout. Its argument diagnostic uses the caller.
