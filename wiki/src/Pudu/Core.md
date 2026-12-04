---
type: module
path: "@root/src/Pudu/Core.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Pudu Core IR Module]
---
# Pudu Core

CoreKeyedMethodName is owned by [[Core Keyed Operations]] and reexported here
(#810). Resolved Grill Log: domain vocabulary extraction preserves existing
imports and constructors while keeping this module below 500 lines; word-map
tags require exact UInt64 payloads and retain the existing frame/cell ABI.

CoreBytesMethodName is owned by [[Core Byte Operations]] and reexported here
unchanged, keeping this module below 500 lines (#846).

The typed, source-located data contract for native lowering and emission.
This partition registers the model only; it adds no native command or execution
path. It projects the existing completion branch's declarations unchanged.

CoreModule owns functions, canonical layouts, entry identity and closure facts.
CoreFunction/Parameter/Local carry checked types and stable local identities.
CoreBlock/Statement/Expression retain source spans, ordered operations and
explicit control targets. CoreLoopId separates source labels from generated IDs.
CoreType includes scalar, nominal, collection, callable, unit and Never forms;
closed operator/method enums select semantics without target-language spelling.
CoreLayout/Variant/Arm/Pattern retain declaration order, payload structure,
bindings, guards and pattern alternatives. CoreClosureInfo records capture
types, display/site identity, builtin classification and hidden environments.

coreTypeName recursively renders source-facing type names. displayName removes
canonical module qualification for display; nominal identity remains qualified
in the data and participates in equality. Type arguments retain their order.

## Resolved Grill Log

- No inference, validation, IO, C syntax or runtime execution belongs here.
  Lowering must establish the facts these records carry; constructors alone
  are not a proof that arbitrary hand-built IR is well formed.
- Keep Integer payloads exact and retain canonical owners behind display names.
- CorePrint is effect-only legacy IR; source output Results cannot escape as unit.
- Explicit callable flags are independent; do not infer policy from names/captures.
- This is a review partition of #486, not a native coverage or readiness claim.

## Foreign calls (#850)

`CoreForeignCall` carries a `CoreForeign` (library, version, symbol, parameter and result crossing types) and its arguments in order. Resolved Grill Log: the call carries its whole declaration so frames and emission need no module table ([[Native Foreign Call Sites]]).

## Default argument count

suppliedCountName identifies the internal argument-count slot. The spelling cannot collide with an ordinary source parameter.

## Resolved Grill Log for #876 — Native callback lowering

A callback token is a distinct nominal native scalar. Core callback operations
carry the checked declaration or use the token for unregister. Foreign calls
retain both ABI positions and the trampoline's typed fallback.

## Resolved Grill Log for #877 — Native loan lowering

Record loan modes by Pudu input position alongside the native call shape. The source result excludes the mutable loan finals; the internal call result carries them in input order.

## Resolved Grill Log for #877 — Post-call settlement

CoreForeignSettle delivers a pending native report after the copy-out stores, with no new source-visible value.

## Resolved Grill Log for #877 — Checked foreign bounds

Carry bounds over Pudu input positions in the lowered foreign-call shape, independent of native output and context positions.

## Resolved Grill Log for #877 — Returned run ABI

A returned run records the compact length-slot index and opaque storage identity. Its language result stays an array or optional array.

## Resolved Grill Log for #877 — Native nullable loans

Record statically absent loans by caller position. Keep their ABI position and pointer type, while excluding them from copy-out.

## Referenced by

[[src/_MOC]] · [[Native Core Contracts Delivery]] · [[Core IR]]
domain: "[[Core IR]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, backend, ir]
aliases: [Pudu Core IR Module, Core Module]
---

# Pudu Core

## Purpose and interface

The concrete Haskell form of [[Core IR]]: the checked, name-resolved program
the native backend consumes, with every statement and expression carrying the
source span it came from. It is a domain module — no IO, no diagnostics, no
rendering — so both [[Compiler Lower]] and [[Backend Emit]] share one
vocabulary and neither invents its own.

```haskell
data CoreModule = CoreModule
  { coreModuleName :: !Text
  , coreModuleEntry :: !Text
  , coreModuleFunctions :: ![CoreFunction]
  }

data CoreFunction = CoreFunction
  { coreFunctionName :: !Text
  , coreFunctionParameters :: ![CoreParameter]
  , coreFunctionResult :: !CoreType
  , coreFunctionBody :: !CoreBlock
  }

data CoreParameter = CoreParameter
  { coreParameterLocal :: !CoreLocal
  , coreParameterSpan :: !Span
  }

data CoreBlock = CoreBlock
  { coreBlockStatements :: ![CoreStatement]
  , coreBlockResult :: !(Maybe CoreExpression)
  }

data CoreLocal = CoreLocal
  { coreLocalId :: !Int, coreLocalName :: !Text, coreLocalType :: !CoreType }

data CoreStatement = CoreStatement
  { coreStatementSpan :: !Span, coreStatementShape :: !CoreStatementShape }

data CoreStatementShape
  = CoreDeclare !CoreLocal !CoreExpression
  | CoreAssign !CoreLocal !CoreExpression
  | CoreEvaluate !CoreExpression
  | CoreIf !CoreExpression !CoreBlock !(Maybe CoreExpression)
  | CoreReturn !(Maybe CoreExpression)
  | CoreBreak !CoreLoopId !(Maybe CoreExpression)
  | CoreContinue !CoreLoopId

data CoreExpression = CoreExpression
  { coreExpressionSpan :: !Span
  , coreExpressionType :: !CoreType
  , coreExpressionShape :: !CoreExpressionShape
  }

data CoreExpressionShape
  = CoreIntegerLiteral !IntegerKind !Integer
  | CoreBoolLiteral !Bool
  | CoreTextLiteral !Text
  | CoreReadLocal !CoreLocal
  | CoreNegate !CoreExpression
  | CoreComplement !CoreExpression
  | CoreNot !CoreExpression
  | CoreBinary !CoreBinaryOperator !CoreExpression !CoreExpression
  | CoreDisplay !CoreExpression
  | CorePrint !CoreExpression
  | CoreCall !Text ![CoreExpression]
  | CoreOperatorFailure !Text ![CoreExpression]
  | CoreBlockValue !CoreBlock
  | CoreIfValue !CoreExpression !CoreBlock !CoreExpression
  | CoreWhileValue !CoreLoopId !CoreExpression !CoreBlock
  | CoreLoopValue !CoreLoopId !CoreBlock

data CoreBinaryOperator
  = CoreAdd | CoreSubtract | CoreMultiply | CoreDivide | CoreRemainder
  | CoreBitAnd | CoreBitOr | CoreBitXor | CoreShiftLeft | CoreShiftRight
  | CoreWrapAdd | CoreWrapSubtract | CoreWrapMultiply
  | CoreSaturateAdd | CoreSaturateSubtract | CoreSaturateMultiply
  | CoreLess | CoreLessOrEqual | CoreGreater | CoreGreaterOrEqual
  | CoreEqual | CoreNotEqual | CoreAnd | CoreOr

newtype CoreLoopId = CoreLoopId Int
data CoreType = CoreIntegerType !IntegerKind | CoreBoolType | CoreTextType | CoreUnitType | CoreNeverType
coreTypeName :: CoreType -> Text
```

## Governance

- Positions are uniform: every statement and expression is a record whose
  first field is its span, so no pass has to guess where a node came from and
  no constructor is special.
- Every expression carries its type, computed once during lowering, so helper
  selection (checked arithmetic, printer choice) is a lookup rather than a
  second type pass.
- A local carries its identity, its source name, and its type together, so the
  emitter never re-derives any of the three and shadowing is represented by
  distinct identities rather than distinct names.
- `CoreTextType` values (`CoreTextLiteral`, `CoreDisplay`) exist only as
  `CorePrint` arguments; [[Compiler Lower]] refuses every other position, so
  the emitter may rely on that discipline rather than re-check it.
- `CoreUnitType` is the type of effects the interpreter also types as Unit —
  assignment, `if` without else, `while` — so a discarded value is
  typed, never guessed. `CorePrint` uses this effect representation only in discarded positions; lowering refuses its Result escaping into a native return.
- `CoreReturn` is a statement, not an expression: a return is control flow and
  the interpreter treats it that way, so nothing downstream has to reason
  about a value that never arrives.
- `CoreCall` names its callee and carries its arguments in source order:
  argument evaluation order is the evaluator's left-to-right order, so the
  emitter must sequence them itself rather than lean on C's unspecified order.
  The callee is a name because function symbols are name-derived and unique per
  module; the emitter resolves it once, the way it resolves every local.
- `coreModuleEntry` names the function the process enters: the emitter writes
  its C `main` from this field rather than from a hard-coded `"main"`, so the
  entry vocabulary stays the caller's decision all the way to code generation.
- Core preserves required operand order and control effects. Target calling
  conventions and C statement sequencing belong to [[Backend Emit]].

## Negative Logic (Prohibited Paths)

- No unresolved names, no sugar (`if let`, patterns, ranges), no implicit
  conversions, no target types or rendered diagnostic objects. Operator refusal
  messages are semantic payload; source excerpts are carried only by spans.
- No partial fields: a `CoreIfValue` without an else is unrepresentable, so
  the emitter cannot meet a branch it has no code for.

## Dependencies and consumers

Requires [[Source]] spans, [[Integer Literal]] kinds and [[Float Literal]] widths only. Consumed by
[[Compiler Lower]] (produces it) and [[Backend Emit]] (consumes it). It
imports no compiler, evaluator, or frontend module; the backend boundary of
[[ADR-0002-compiler-pipeline]] passes through it.

## Grill Log

- **Q:** Where does a type's written name come from? **A:** `displayName`, the last segment of its canonical key, which is how the evaluator renders and names it in messages (#539).

- **Q:** How does Core carry sums? **A:** `CoreSumType name arguments` at concrete arguments, so `Option[Int]` and `Option[Str]` differ, with `CoreConstruct`, `CoreMatch` over `CoreArm`s and `CorePattern`s, `CoreFailText` for a message built at run time, and `CoreRuntimeKind`. Records are named by identity only (`CoreRecordType name`), and every layout lives once in `coreModuleLayouts`, so a recursive sum is a finite type (#525).

- **Q:** Why a new IR instead of emitting C from the checked tree? **A:** The
  tree is a parser artefact: it keeps sugar, patterns, and syntax that the
  backend must never reinterpret, and [[ADR-0002-compiler-pipeline]] fixes
  Core IR as the shared checked representation. Lowering is the one place
  allowed to refuse what it cannot represent. _Rejected:_ backend imports of
  frontend syntax, and target-shaped nodes in the tree.
- **Q:** Why records with span-first fields instead of a `Located` wrapper?
  **A:** [[grammar/haskell]] forbids ad-hoc position fields; a record whose
  every node has the same first field is uniform, total, and cheap to pattern
  match, and it keeps `Located` a frontend concern. _Rejected:_ frontend
  `Located` reuse in the backend.
- **Q:** Why is `CoreReturn` a statement when `if` has a value form? **A:**
  Pudu returns from a function, not from an expression; the evaluator treats a
  return as a terminating statement and the C emitter maps it to `return`.
  Giving it a value type would invent a semantics the interpreter does not
  have. _Rejected:_ expression-typed return.
- **Q:** Why carry `CoreLocal` (id, name, type) in every read and write? **A:**
  Names are ambiguous under shadowing and types are needed to choose checked
  helpers; resolving once at lowering keeps the emitter a translation, not a
  second resolver. _Rejected:_ name-keyed maps rebuilt per pass.
- **Q:** Why is `CoreCall` a callee name rather than a function identity?
  **A:** Function symbols are already name-derived (`pudu_fn_<encoded-name>`) and
  module function names are unique, so a second identity space would exist
  only to be mapped back to the name at emission. _Rejected:_ numeric function
  ids in the IR.
- **Q:** Why does the module carry its entry name? **A:** The emitter writes a
  C `main` and must call something; leaving `"main"` hard-coded in emission
  would make the entry vocabulary a code-generation constant instead of the
  caller's decision it already is in lowering and evaluation. _Rejected:_ a
  literal entry symbol in [[Backend Emit]].

## Generic records (#552)

Resolved Grill Log: `CoreRecordType` carries the record's type arguments,
as `CoreSumType` does. `Box[Int]` and `Box[Str]` are different types with
different layouts; `coreTypeName` writes the arguments after the name.

## Function values (#555)

Resolved Grill Log: `CoreFunctionType` is a function value's type.
`CoreClosure` builds a closure over a lifted function, `CoreCapture` reads a
capture from one, and `CoreCallValue` calls through one (callee first, then
arguments). `CoreClosureLayout` lists a function type's lifted functions, and
`coreModuleClosures` says what each closure holds, how it renders and where it
was written.

## Arrays (#556)

Resolved Grill Log: `CoreArrayType`, `CoreArray`, `CoreArrayMethod` (receiver before
arguments), `CoreIndex` (its span is the index's) and
`CoreTakeLocal`, a last read that leaves the local empty.

## Sequence patterns and computed help (#558)

Resolved Grill Log: `CoreArrayPattern` holds front patterns, an optional rest
(skipped or bound to a local) and back patterns. `CoreFailText` takes an
optional fourth operand, help text computed at run time, which replaces the
written help; a slice failure needs it to name the length.

Resolved Grill Log: a projected pattern tests its inner pattern
first, then copies successful captures into shared binding locals.
Guards and bodies consume these locals after the projection.

## Str methods with collection results (#559)

`TextSplit`, `TextLines` and `TextChars` answer arrays. `TextParsesInt`,
`TextIntOf`, `TextParsesFloat` and `TextFloatOf` are the halves of `toInt` and
`toFloat`.

## Integer conversion (#560)

`CoreIntegerFits` tests whether an integer fits a kind, and
`CoreIntegerConvert` gives the same value at that kind where it does.

## Maps and sets (#561)

`CoreMapType` and `CoreSetType` name the two collections. `CoreKeyedMethod`
carries every runtime operation on them, `KeyedFromArray` building one from an
array, and `CoreComparable` asks `comparableValue`'s question of any value.

## Char from a code (#562)

`CoreCharOfCode` reads an Int already known to be a scalar value as a Char.

## Range values (#564)

`CoreRangeType`, `CoreRangeValue` (the ends written, start first) and
`CoreRangeMethod` with `CoreRangeMethodName`, whose `RangeValuesFor` carries
the method a missing end is reported against and `RangeIterated` the `for`
loop's E7001.

## Bytes (#565)

`CoreBytesType` and `CoreBytesMethod` with `CoreBytesMethodName`, whose
`BytesOfArray` and `BytesFromText` build a sequence and `BytesAtIndex` and
`BytesAsText` read what a test allowed.

## Referenced by

[[src/Pudu/_MOC]] · [[src/Pudu/Backend/_MOC]] · [[Core IR]] · [[Compiler Lower]] ·
[[Backend Emit]] · [[Backend]] · [[ADR-0002-compiler-pipeline]]

## Resolved loop control (#489)

CoreLoopId is a function-local numeric identity, resolved before emission. While and loop are expression forms; break/continue are statement transfers with explicit destinations. While is unit; loop is the supported type carried by its breaks, or Never without a local break. CoreNeverType records divergent blocks and merges with reachable branch values. Break operands retain source ordering, including nested transfers. Resolved Grill Log: explicit numeric targets preserve nested source-label shadowing and condition scope without coupling Core to C labels or parser syntax.


## Explicit scalar runtime refusals (#494)

Add CoreOperatorFailure Text [CoreExpression] to CoreExpressionShape. It carries an interpreter operator-refusal message and ordered operands; its expression type is CoreNeverType. The enclosing span is the whole operation. This is an explicit semantic trap, not an emitted C error or diagnostic rendering object. No new imports or target ABI data.

Resolved Grill Log: reproduce actual interpreter dispatch, canonical settled kinds, operand order and diagnostic spans; never classify print Result as unit or implement invalid operations as integer arithmetic. No syntax/inference change.

## Platform Int operators (#495)

Add CoreComplement and binary CoreBitAnd/Or/Xor, CoreShiftLeft/Right, CoreWrapAdd/Subtract/Multiply, CoreSaturateAdd/Subtract/Multiply. All operate on platform Int; shifts carry the whole-operation span and can refuse E7004. Preserve the existing Bool logical operators as distinct forms.

Resolved Grill Log: use defined unsigned bit patterns, validate counts before shifts, and prove signed arithmetic bounds before evaluation. The actual interpreter determines results, effect order and exact diagnostic vocabulary. No syntax or type-inference change.

## Exact native integer values (#498)

CoreIntegerLiteral retains its mathematical Integer payload and canonical kind;
it is not a signed C bit pattern. Accepted deferred platform Int magnitudes
through positive 2^63 now survive blocks/locals/calls. [[Backend Integer Value]]
implements their private carrier; operation policies still check/wrap/clamp at
the interpreter's boundaries. No Core type vocabulary or source kind changes.
Resolved Grill Log: carry exact values through Core and keep target encoding
in the backend, rather than narrowing a literal while constructing the IR.

## Floating values (#512)

Add `CoreFloatType !FloatWidth` and `CoreFloatLiteral !FloatWidth !Word64`.
The payload is the binary64 encoding [[Float Literal]] produced while parsing,
already narrowed through binary32 for `f32`, so nothing downstream reads
decimal text again. `coreTypeName` answers `Float32`/`Float64`. Arithmetic
reuses `CoreAdd`/`CoreSubtract`/`CoreMultiply`/`CoreDivide`, comparisons reuse
the six ordering/equality operators and negation reuses `CoreNegate`; the
operand type selects the floating helper, as it already selects the integer
kind. No new operator vocabulary.

Resolved Grill Log: carry bits rather than `Double` so Core equality is
bit equality (NaN payloads and signed zero stay distinct) and so the C side
writes a hexadecimal constant instead of a second decimal conversion.
_Rejected:_ a `Double` payload, and separate floating operator constructors.

## Owned text (#515)

`CoreTextType` is now an ordinary value type: locals, parameters, results,
branch and loop values may carry it. `CoreDisplay` yields text for every
native value type, and `CoreShow` yields `renderValue` text (Str gains its
quotes and escapes; scalars render as `display` does). `CoreAdd` on two Str
operands is concatenation, and the ordering/equality operators compare text.
The earlier rule that text may only appear as a `CorePrint` argument is
retired.

Resolved Grill Log: text joins Core as a type rather than a new family of
nodes, the same way floats reused the operator vocabulary. _Rejected:_
separate concatenation and comparison constructors.

## Text methods (#516)

`CoreTextMethod !CoreTextMethodName !CoreExpression ![CoreExpression]` carries
the receiver and its arguments. The receiver runs first under
[[Callee First Call Evaluation]]. The name type is closed: only the methods
native implements exist.

## Trim and case mapping (#517)

`CoreTextMethodName` gains TextTrim, TextToUpper and TextToLower.

## Char values (#518)

`CoreCharType` is a Unicode scalar. `CoreCharLiteral !Char` holds a literal,
`CoreCharCode !CoreExpression` is `c.code()`, and `TextCharAt` is
`Str.charAt`, which answers Char. `c.toText()` needs no node: it is
`CoreDisplay`, exactly as `CharToText` and `callDisplay` agree.

## Tuples (#521)

`CoreTupleType ![CoreType]` has at least two members. `CoreTuple` carries the
members in source order and `CoreTupleIndex !Int` a position the checker has
bounded.

## Records (#521)

`CoreRecordType !Text ![(Text, CoreType)]` names a root-module record and its
fields in declaration order. `CoreRecord` carries fields as written,
`CoreRecordUpdate` a base and written fields, `CoreField` one field read.

## Output Results (#566)

Resolved Grill Log: CoreOutputError carries the standard-error flag, newline flag and one Str operand; its owned Str result is empty on success and nonempty on failure. This internal outcome is converted to the checked Result in lowering. See [[Native Output Results]].

## Named callable dispatch (#568)

Resolved Grill Log: Add closureHasEnvironment to CoreClosureInfo: true only for lifted bodies whose first parameter is their closure. Named targets use their actual ABI. See [[Native Named Callable Dispatch]].

## First-class output builtins (#569)

Resolved Grill Log: Add closureIsBuiltin to callable metadata. Generalize CoreVariantName to CoreRuntimeKind for dynamic sum/callable kind text. Builtin and source callables remain the same checked function type; see [[Native Output Callable Values]].

## Caller failures (#631)

`CoreFailCaller code help message` refuses like CoreFailText but at the site
of the value call that entered the current function. Only builtin bodies
reached through a value build it.
Resolved Grill Log: the interpreter names the call expression for a builtin's
refusal, and a generated body has no span of its own for it. See
[[Native Collection Callables]].

## Absent arguments (#638)

`CoreAbsent` is the zero of its expression's type, passed for a parameter
the call left to its default. Resolved Grill Log: the callee's prologue
replaces it before any read; every release path accepts a zero cell.

## Method closures (#644)

CoreClosureInfo.closureMethod holds a method value's receiver type. Resolved
Grill Log: capture 0 is the receiver and takes part in equality.

closureMethod with no capture marks an unbound method named through its type. (#646)

## Element replace (#649)

ArrayReplaceAt replaces one element, failing E7004 at its expression span
when the index is out of range.

## Decimal (#802)

`CoreDecimalType`, `CoreDecimalLiteral` (coefficient and scale) and `CoreDecimalMethod` over `CoreDecimalMethodName`.

## Native byte views (#827)

Add TextByteSize, TextByteIndexValid, TextByteRead, TextByteSliceValid, TextByteSlice, TextByteFind, TextByteFindLast, TextScalarRead and TextScalarWidth to CoreTextMethodName. They are internal guarded reads, not new source Str methods. Optional/layout construction stays in lowering; no persisted ordinal or cell ABI change. See [[Native Text Views]].

## Indexed stores (#840)

CoreStoreType held is `Buckets[held]`: an Int-keyed store on the map's tree carrier, named `Buckets[...]` by coreTypeName. Resolved Grill Log: a distinct type, not Map[Int, held], because rendering, runtime kind and methods differ. The export list and header were tightened to keep the module under its line limit.

## Foreign handles (#853)

CoreForeign carries checked transfer and release metadata. CoreHandleType keeps nominal identity and the source-facing name. [[Core Text Operations]] owns the unchanged text-method enum.

## Scalar output slots (#854)

Resolved Grill Log: Keep output positions on the checked foreign call. The tuple result contains the ABI result and the written scalar types.

## Owned output slots (#854)

Resolved Grill Log: Carry resolved destructor metadata for each handle output slot.

## Byte literals (#887)

`CoreBytesLiteral` carries a byte sequence known before the program runs, of
type `CoreBytesType`. A folded `Bytes` constant becomes one such literal
rather than `bytesOf` over an array of per-byte integer literals.

Resolved Grill Log: **Q:** Keep projecting folded bytes through an array
literal? **A:** No. _Rationale:_ every byte became its own expression, frame
slot and statement, so an 18,432-byte constant produced an 18,474-line
function the C compiler could not finish. _Rejected:_ chunked array literals,
which still grow code with the data.

## Module exports (#899)

`coreModuleExports` lists the keys of the root module's exported functions a
library build lowered, in declaration order; an executable build leaves it
empty. Resolved Grill Log: exports are module facts, not a backend guess, so
emission never re-reads syntax.

### Split callback placement Grill Log resolved

Callback slots retain the checked placement through native emission.

## Resolved Grill Log for callback byte runs

Preserve the native index of each byte run and length in the trampoline signature.

## Resolved Grill Log for retained split callbacks

Carry callback capability for every call declared in a block that splits
registration from its trampoline. A later call without token parameters may
invoke a retained callback, so it needs the same outbound failure scope and
must allow the handler to acquire the gate.

## Resolved Grill Log for callback group slots

A callback signature can carry the projection field and ordinal used to select a group handler.

## Resolved Grill Log for native callback groups

Register a checked record with its projected field offsets in group order.

## Resolved Grill Log for Objective-C dispatch

Distinguish a C symbol call from an Objective-C send without exposing the receiver or selector as extra Pudu parameters.

## Resolved Grill Log for Objective-C delegates

`CoreDelegateNew` constructs an owned delegate handle from a group token. `CoreDelegate` records a checked declaration: the class symbol, the group, and each member signature in core types, so emitters derive method encodings from the checked types.

## Derived Data (#976)

The core IR types derive `Data`, so one generic traversal can find every expression in a module. [[Pudu Backend Permissions]] uses it to list the permission kinds a program constructs. Spans are opaque to the traversal, as the span type of the source model describes.

=========

## Runtime kind labels (#956)

Resolved Grill Log: share the static label for a represented value across
lowering and emission. A sum or callable still gets its active runtime
label from its payload or closure.

## Runtime result alternatives (#956)

Resolved Grill Log: the backend can carry a finite set of concrete runtime
layouts for one checked expression. A reserved sum key identifies these
alternatives through the existing ownership path. Each tag names one
concrete carrier, and no source declaration introduces this layout.

## Stored callable dispatch (#956)

Resolved Grill Log: A closure-target test compares the held body identity for native dispatch. It does not use the language equality relation or inspect captures.

## Runtime layouts in products (#956)

Resolved Grill Log: A record carrier retains its canonical owner and declared arguments. A reserved layout suffix records physical field types when a field has runtime alternatives. Diagnostic names omit the suffix.

## Runtime layouts in sum payloads (#956)

Resolved Grill Log: A sum keeps its canonical owner and declared type arguments. A reserved carrier suffix records the physical payload layouts in declaration order.

## Exact range reads

Resolved Grill Log: distinguish exact endpoint access from presence.
Length and sum keep their checked Int result and overflow diagnostics.

Resolved Grill Log: `KeyedMultiMapAdd` is the keyed operation adding a value under a key of a MultiMap record; its receiver is the record.
## Kept constants (#999)

- `CoreConstant name initial` wraps a folded constant whose type is boxed (array, map, set, store, tuple, record, sum). `name` is `<owner module>.<constant> : <type>`; `initial` is the already folded expression, built on the first read and kept for the rest of the run.

Resolved Grill Log (#999): **Q:** Why a named node instead of re-inlining the folded value at each read? **A:** A name keys one run-wide kept value, so every read of a boxed constant is the same value and is not rebuilt. _Rejected:_ projecting the initializer at each read, which rebuilt aggregates per read.
## Owned locals (#1028)

`CoreModule` gains `coreModuleDrops`: each function's locals that own a value
needing drop, by local id in the order they were bound, with the glue
function that drops each. A runtime stop drops those still held before the
frames unwind.

Resolved Grill Log: the module carries the drops because the frames are
built from it; a frame cannot know what a local owns without the lowering
that adopted it.

## Internal reference release (#1028)

`CoreRelease local` relinquishes an implementation reference after a
replacement representation has retained the same value. It is not a language
drop: it does not call the type's user-defined `drop` method or release its
logical parts.

Resolved Grill Log: use this only after the replacement is established. A
semantic drop would run user code while the new representation still owns the
resource; a raw release before retention could free it prematurely.
