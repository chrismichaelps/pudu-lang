---
type: module
path: "@root/src/Pudu/Eval/Builtin.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 4.0
interface_stability: 0.8
tags: [module, medium, runtime]
aliases: [Eval Builtin]
---

# Eval Builtin

## Purpose

Implement the values [[Semantic Prelude]] wires in: the effects, the built-in methods on arrays,
text, maps, sets, and characters, and the conversions nothing in the language can express.

## Interface

```haskell
type Apply = Span -> Value -> [Value] -> Evaluator Value

callArrayMethod  :: Apply -> Span -> ArrayMethod -> Value -> [Value] -> Evaluator Value
callStringMethod :: Span -> StringMethod -> Value -> [Value] -> Evaluator Value
callMapMethod, callSetMethod, callCharMethod :: Span -> ... -> Evaluator Value
callEffect       :: Span -> Builtin -> [Value] -> Evaluator Value
callDecimal      :: Span -> Builtin -> [Value] -> Evaluator Value
callShow, callDisplay, callPanic, callMapOf, callSetOf, callCharFromCode,
callConvertInteger :: Span -> ... -> Evaluator Value
effectBuiltins   :: [Builtin]
isDecimalBuiltin :: Builtin -> Bool
```

### Governance

- **Only `callArrayMethod` takes the `Apply` capability**, because only it calls back into a value
  the caller supplied: `map`, `filter`, and `reduce` invoke their argument, and dispatch needs the
  method to answer a call. That is a genuine cycle and the capability is how it is expressed. The
  other method families take no capability because they never call back, and giving them one would
  have claimed a dependency that does not exist.
- Every effect answers with `Result[T, Str]` rather than failing. The language has no exceptions, so
  a missing file is an outcome a caller handles, and the failure carries what the operating system
  said rather than a message this compiler invented.
- Effects are refused while a constant is folded. A `const` initialiser runs inside the compiler, so
  reading a file there would make the compiled output depend on the machine that compiled it.
- `show` quotes text and `display` does not. A reader inspecting a value needs `"1"` never to be
  mistaken for the number; a message being built wants the string's own content. Everything that is
  not text or a character renders identically either way.
- `effectBuiltins` is one list so the evaluator and the checker cannot disagree about which names
  exist, and adding an effect is one edit rather than three.

- **`drop` and `take` cost what they move, not what the text holds.** Indexing walks from the start, so a reader that keeps a position into the whole text pays again for every character it has already passed and a scan costs the square of the input. These two are what let a reader carry the text it has not read yet, which is the shape every parser over a file needs.

### Linkage

- **Requires:** [[Eval Value]], [[Eval Env]], [[Eval Array]], [[Eval Keyed]], [[Eval Io]],
  [[Eval Clock]], [[Eval Order]], [[Decimal Literal]], [[Integer Literal]].
- **Consumed by:** [[Evaluator]].

## Algorithm

Dispatch on the built-in tag and the argument shapes, answering with a value or aborting with an
`E7xxx` diagnostic. Higher-order array methods call the supplied `Apply`.

## Negative Logic (Prohibited Paths)

- No typing. The checker has already decided what these receive; re-deciding here would put one rule
  in two phases.
- No importing [[Evaluator]]. The `Apply` capability is the path back.
- No host exceptions. Every failure is a diagnostic.

## Grill Log

- **Q:** Why does only one method family take the capability? **A:** Because only one has the cycle.
  _Rationale:_ threading `Apply` through the map, set, char, and text families made four signatures
  claim a dependency none of them has, and GHC said so immediately. _Rejected:_ a uniform signature
  for symmetry.
- **Q:** Why are effects blocked at fold time rather than refused statically? **A:** They are not,
  any more — see [[ADR-0009]] for the proposal that moves the check into the type. Today the gate is
  here because effects have no static vocabulary to check against.
- **Q:** Why decompose `Eval.Builtin` into child layers (`Array`, `String`, `Collection`, `Numeric`)? **A:** To scale the runtime architecture into bounded child modules strictly under 200 lines each, isolating distinct method families and scalar conversion logic while preserving the single re-exporting coordinator for zero API regression. _Rationale:_ callers retain complete source compatibility through `Pudu.Eval.Builtin`.

Resolved Grill Log: `urlEncodeComponent` (issue #1007) dispatches to `callUrlEncode` and counts as a hashing builtin, so constants may fold through it.
- **Q:** Where do `bytesXor` and `bytesJoin` dispatch? **A:** In the hashing dispatch next to the buffer builtins, and both are listed as hashing builtins. (2026-12-25, refs #1365).

## Binary64 kernels

Re-exports `callFloatKernel` from [[Eval Builtin Numeric]] for [[Eval Call]]. No logic here.

## Ed25519 (#833)

`ed25519PublicKeyRaw` and `ed25519SignRaw` answer `Option[Bytes]` (none for a seed that is not 32
bytes) and `ed25519VerifyRaw` a `Bool`. These are the Ed25519 builtins, wrapped by `Std.Crypto`; all three are pure and foldable like the
module's other hashing builtins.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Evaluator]] · [[Semantic Prelude]]

## Device-audio effect tag

`AudioDevicePlayBuiltin` names the single bounded device-playback effect. Its public spelling is
`audioDevicePlay`; the tag carries no target framework or persistent native handle.

Resolved Grill Log: keep bounded playback as one explicit effect tag so constant folding refuses it
and malformed dynamic calls follow the ordinary effect-arity diagnostic path.

## Audio preparation kernels

`audioToneBytes` and `audioRampBytes` are pure closed primitives delegated to [[Eval Audio Kernel]].
They are admitted during constant evaluation, return optional bytes on boundary failure, and do not
reach a device.

Resolved Grill Log: keep these in pure dispatch, distinct from `audioDevicePlay`; deterministic byte
generation is not an effect merely because its result may later reach a speaker.

## Cryptographic primitive dispatch

Pure dispatch covers SHA3-256/512, BLAKE2b-256/512, HMAC-SHA512, and constant-time byte equality.
Argument shape is checked at the same runtime boundary as SHA-2; no effect capability or algorithm
name string participates in selection.

Resolved Grill Log: use closed builtin tags and exact byte arguments so algorithm identity remains
visible to typing and a malformed dynamic call cannot fall through to effect dispatch.

## Sequence-native higher-order operations

Array map traverses the sequence directly and returns that result sequence. Filter folds the
sequence into a persistent output sequence, appending only accepted values. Reduce folds the
sequence without list conversion. Callbacks remain left-to-right, once per visited element;
a failed callback prevents later invocations. Receiver and arity diagnostics are unchanged.

### Resolved Grill Log
- **Q:** Flatten every array before invoking callbacks? **A:** No; native Traversable/Foldable sequence operations preserve order without an intermediate input list.
- **Q:** Parallelize callbacks while removing staging? **A:** No; evaluation order and effects remain observable and sequential.

## Direct enumeration continuation

Runtime collection enumeration builds output sequences directly with ascending strict folds.
Map values no longer construct key/value pairs merely to discard keys. Map keys, entries, set
members and indexed-bucket enumeration retain their previous ordering and value representation.
Legacy list-returning keyed helpers remain for callers that require lists.

### Resolved Grill Log
- **Q:** Allocate intermediate key/value pairs to return values? **A:** No; traverse payloads directly.
- **Q:** Change enumeration order for a faster layout? **A:** No; the native ascending fold preserves the existing order.

## Word-map cardinality kernel

`wordMapPopCount[K](Map[K, UInt64]) -> UInt128` is a pure wired-in reduction consumed by
[[Std BitSet]]. It counts payload bits independently of keys, including zero payloads, and avoids
entry-array materialization. The runtime checks UInt64 kind/range before conversion and reports
E7001 for invalid payloads or receiver, E7003 for wrong arity. Registration covers semantic names,
type signatures, installation, builtin naming and pure dispatch. No IO or FFI capability is required.

Resolved Grill Log: Use an explicit primitive rather than recognize a library function by name,
so shadowing and ordinary calls retain their meaning. Result width is UInt128; an Int-sized host
map cannot contain enough 64-bit words to overflow it. This remains unvalidated.

## Native word-map algebra

Four pure primitives `wordMapUnion`, `wordMapIntersection`, `wordMapDifference`, and
`wordMapSymmetricDifference` each take two Map[K, UInt64] values and return Map[K, UInt64].
Absent keys denote zero words; zero results are omitted. Shared keys retain the left key
representative. UInt64 payloads are validated in ascending key order, left input before right,
including entries the operation will discard. Invalid runtime values report E7001; wrong arity
reports E7003. Existing argument evaluation remains left to right. These names are installed,
typed and dispatched as pure primitives; Std.BitSet uses them directly.

The internal `WordOperation` enum selects `combineMaps`: tree-native mergeWithKey applies OR,
AND, AND-complement or XOR without interpreted callbacks or entry arrays. The evaluator validates both input maps first, then projects payloads during merging and
encodes directly into the final map. The input and result trees still hold boxed values; no
projected input tree or separately encoded output tree is constructed.

Resolved Grill Log: Validate all payloads before algebra so malformed values cannot hide in a
discarded branch. Drop all zero results, including unmatched zeros, for canonical sparse output.
No tests, builds, reviews or measurements run.

## Short-circuit word predicates

`wordMapIsSubsetOf` and `wordMapIsDisjointFrom` take two Map[K, UInt64] values and return Bool.
They consume `compareMaps` in [[Runtime Word Kernels]] with a fallible UInt64 projection. A lazy
ascending map fold visits left payloads and looks up corresponding right payloads; absent right
keys mean zero. Subset requires `left & complement right == 0`; disjointness requires
`left & right == 0`. Both return true for empty left input and stop at the first false block.
No entry array, projected map or result map is constructed. Worst-case work is O(n log(m+1)),
where n and m count left and right blocks. Tree nodes and payloads remain boxed.

Only visited payloads are validated, left word before matching right word. Unmatched right
payloads and blocks after the first counterexample are not inspected. This preserves STD's
short-circuit traversal; unlike algebra it is not a full-map validation operation. A visited
invalid UInt64 kind/range or non-map argument reports E7001; wrong arity reports E7003.
Registration includes names, types, installation and pure dispatch. STD delegates directly.

Resolved Grill Log: Do not swap inputs for disjointness even if the right map is smaller: the
left-first visitation and failure order are explicit. Keep the right fold lazy in its remainder
so a counterexample does not force later lookups. No tests, builds, reviews or measurements run.

## Native sparse word enumeration

`WordMapMembersBuiltin` wires `wordMapMembers(Map[UInt64, UInt64]) -> Array[UInt64]`. It unpacks
set bit indices from word blocks in ascending order. Non-map or invalid UInt64 keys/payloads
report E7001; wrong arity reports E7003.

Resolved Grill Log: Register as a pure built-in alongside existing word-map operations. Emit
unpacked IDs directly as an ArrayValue. No tests or measurements run.

## Buffer and SwissTable pure dispatch

Dispatches `BufferAllocBuiltin`, `BufferReadU64Builtin`, `BufferWriteU64Builtin`, `BufferScanU64Builtin`,
`BufferCopyBuiltin`, `BufferSizeBuiltin`, `SwissTableEmptyBuiltin`, `SwissTableLookupBuiltin`,
`SwissTableInsertBuiltin`, `SwissTableDeleteBuiltin`, `SwissTableEntriesBuiltin`, and
`SwissTableSizeBuiltin` through pure built-in evaluators in [[Eval Buffer]] and [[Eval SwissTable]].
`CsvRecordsBuiltin`, `JsonDecodeBuiltin`, `JsonEncodeBuiltin`, `BinaryEncodeBuiltin`, `BinaryDecodeBuiltin`, and `XmlDecodeBuiltin` are dispatched
the same way to [[Eval Csv]], [[Eval Json]], and [[Eval Xml]].

Resolved Grill Log: Dispatch through pure primitives without granting effect capabilities.

## Native checksum dispatch (#343)

`checksumOf(kind: Int, previous: UInt64, source: Bytes) -> UInt64` is a pure built-in: codes 0–4
select CRC-32 (IEEE), CRC-32C, CRC-64/ECMA-182 as xz uses it, FNV-1a 32, and FNV-1a 64 in
[[Eval Checksum]]. [[Std Checksum]] is its only caller and the typed surface.

Resolved Grill Log: a code rather than a named sum because a wired-in signature cannot name a type a
library declares; an unknown code or a `previous` outside `UInt64` aborts with `E7001` rather than
answering a checksum of nothing.

## Fused MultiMap operations

The pure primitives `multiMapAdd[K, V](&Std.MultiMap.MultiMap[K, V], K, V)` and
`multiMapContains[K, V](&Std.MultiMap.MultiMap[K, V], K, V)` preserve the library's
record shape and ordered maps. [[Eval MultiMap]] owns their runtime implementation.
`add` appends to the group and increments its occurrence count with one tree traversal
per map; `contains` performs one occurrence lookup. They are registered by name,
typed with the canonical library nominal identity, installed, and dispatched as pure
builtins, so aliases, first-class wrappers, shadowing, and constant folding retain
ordinary call semantics.

Resolved Grill Log: use explicit primitives rather than recognizing a library function
by name. Preserve persistence, key representatives, duplicate counts, checked Int
overflow, and E7008 for unorderable keys or values. Do not scan complete maps on every add.

panic's code and help come from Pudu.Diagnostic.Evaluation. (#633)

## Raw text-byte access (#527)

Expose textByteAt(Str, Int) -> Option[UInt8] as a pure primitive with a new
appended TextByteAtBuiltin tag and canonical name. Read the Text backing
array in O(1) only after comparing the mathematical offset with its byte
length. Negative, past-end and out-of-host-range offsets answer None; no
intermediate byte copy or malformed UTF-8 text is constructed. Wrong argument
shape/arity retains E7001/E7003 at the call span.

Resolved Grill Log: scalar boundaries constrain text slices, not byte reads;
return an exact UInt8 and keep naming, typing, installation and pure dispatch
synchronized. Existing text primitives and packed identities are unchanged.

Resolved Grill Log: `htmlRender` dispatches to [[Eval Html Render]] and is pure, so constants fold through it.

## httpHeaderPairs dispatch (#1021)

`HttpHeadersBuiltin` dispatches to `callHttpHeaders` in [[Eval Http Headers]]. The builtin is pure and counts with the other pure builtins for constant folding.

Resolved Grill Log: pure like `urlEncodeComponent`, so constants may fold through it.
