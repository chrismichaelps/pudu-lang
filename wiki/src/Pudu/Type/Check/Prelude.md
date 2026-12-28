---
type: module
path: "@root/src/Pudu/Type/Check/Prelude.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: SHALLOW
coupling: 2.0
interface_stability: 0.9
tags: [module, shallow]
aliases: [Type Check Prelude]
---

# Type Check Prelude

`channelPullWithin[T](Int, Int) -> Result[Option[Option[T]], Str]` preserves optional payloads.
Resolved Grill Log: separate timeout from closure without changing the existing receive signature.

The three disposal primitives each take Int and return Result[(), Str]. Resolved Grill Log: typed
resource wrappers own their token-specific public signatures without changing existing operations.

## Purpose

The names a program has without declaring them: the constructors every program can write, and the signature of every effect the prelude provides.

## Interface

```haskell
declareBuiltinConstructors :: Checker ()
effectSignatures           :: [(Text, Scheme)]
```

### Governance

- **A table rather than a rule.** Nothing here decides anything; it states what the language already has.
- That is why it depends on nothing in checking and nothing in checking reaches back into it — which made this the one cut in the checker that needed no capability at all.
- Every effect answers with `Result[T, Str]` rather than failing, so a missing file is an outcome a caller handles rather than something that stops the program.
- Existing TCP/TLS effects retain their original signatures; separately named `Within` connect,
  send, receive, and TLS-close signatures carry the millisecond operation timeout consumed by the
  runtime boundary. `Std.Net` and `Std.Tls` own the typed public spelling.
- Desktop effects take plain strings, integers, booleans, and bytes and return `Result` values;
  opaque native pointers are not expressible in their signatures.

### Linkage

- **Requires:** [[Type Env]], [[Type Value]].
- **Consumed by:** [[Type Check Method]].

## Seek and await signatures

`seekReader` is declared as taking an integer handle and an integer position and returning a unit result. `tlsAwait` is declared as taking an integer connection and an integer budget and returning a Bool result.

## Grill Log

- **Q:** Replace the original network signatures with timeout parameters? **A:** No. _Rationale:_
  existing source must retain its original effect ABI; separately named `Within` effects carry the
  new argument. _Rejected:_ an arity-breaking replacement.

Resolved Grill Log: the checker binds `urlEncodeComponent` (issue #1007) as a function from Str to Str with no effect.

`regexFindAllSlots` takes six operands and answers an `Array[Int]` holding the slots of every match.
- **Q:** What types do the two builtins have? **A:** `bytesJoin` takes an array of `Bytes`, and `bytesXor` takes two `Bytes` and answers `Bytes`. (2026-12-25, refs #1365).
- **Q:** What does `tlsAwait` return in the checker? **A:** A result of Bool.

## Cryptographic primitive signatures

SHA3-256/512 and BLAKE2b-256/512 each have `fn(Bytes) -> Bytes`; HMAC-SHA512 has
`fn(Bytes, Bytes) -> Bytes`; constant-time equality has `fn(Bytes, Bytes) -> Bool`.

Resolved Grill Log: the type layer states byte shape and arity while the distinct names carry
algorithm identity; no unchecked algorithm selector is admitted.

## Desktop capability signatures

- `desktopOpen(Str, Int, Int, Bool) -> Result[Int, Str]`
- `desktopPresent(Int, Int, Int, Bytes) -> Result[(), Str]`
- `desktopPump(Int, Int) -> Result[Bool, Str]`
- `desktopConfigure(Int, Int, Int, Int, Int, Int, Int, Int, Bool) -> Result[(), Str]` — token, density in thousandths, minimum and maximum content size, aspect ratio and full screen
- `desktopInputs(Int) -> Result[Str, Str]`
- `desktopClipboardRead() -> Result[Str, Str]`
- `desktopClipboardWrite(Str) -> Result[(), Str]`
- `desktopAccessibility(Int, Str) -> Result[(), Str]`
- `desktopAccessibilityReport(Int) -> Result[Str, Str]`
- `desktopMenu(Int, Str) -> Result[(), Str]`
- `desktopMenuReport(Int) -> Result[Str, Str]`
- `desktopClose(Int) -> Result[(), Str]`

Resolved Grill Log: the token is meaningful only to the evaluation-local owner; the public wrapper
narrows its use to `Session`.

## Device-audio capability signature

`audioDevicePlay(Int, Int, Bytes, Int, Int, Int) -> Result[Int, Str]` carries sample rate, channel
count, interleaved signed-16 PCM, frames per buffer, buffer count, and deadline milliseconds. The
successful integer is the exact number of frames acknowledged by the device queue.

Resolved Grill Log: keep the compiler signature representation-only; [[Std Audio Device]] owns the
typed plan and error vocabulary while the runtime independently revalidates every bound.

Persistent stream capabilities are representation-only as well:

- `audioStreamOpen(Int, Int, Int, Int) -> Result[Array[Int], Str]`
- `audioStreamWrite(Int, Int, Int, Bytes, Int) -> Result[Array[Int], Str]`
- pause/resume take one token and return `Result[(), Str]`
- volume takes one token plus `Float64` and returns `Result[(), Str]`
- snapshot returns `Result[Array[Int], Str]`
- close takes token, drain flag, and deadline and returns `Result[(), Str]`

The two arrays have closed lengths interpreted only by [[Std Audio Device]]; no platform type or
pointer enters the type graph. Tokens remain mathematical integers in the runtime lookup instead of
being narrowed a second time, so a forged large target-width value cannot wrap into a valid token.

`audioToneBytes(Int, Int, Int, Int, Int, Int) -> Option[Bytes]` and
`audioRampBytes(Bytes, Int, Int, Int, Int, Int, Int) -> Option[Bytes]` describe the pure bounded
preparation kernels. Resolved Grill Log: `Option` records trust-boundary refusal without duplicating
the graph's public error taxonomy in the compiler.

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

`wordMapMembers` is typed as `Map[UInt64, UInt64] -> Array[UInt64]` in the type checker prelude.

Resolved Grill Log: Type signature expects Map[UInt64, UInt64] and returns Array[UInt64].
No tests or measurements run.

## Buffer and SwissTable type signatures

Wires type schemes for all 12 primitives into `preludeTypes`:
- `bufferAlloc: fn(Int) -> Bytes`
- `bufferReadU64: fn(&Bytes, Int) -> Option[UInt64]`
- `bufferWriteU64: fn(&Bytes, Int, UInt64) -> Option[Bytes]`
- `bufferScanU64: fn(&Bytes, Int, Int, UInt64) -> Option[Int]`
- `bufferCopy: fn(&Bytes, Int, &Bytes, Int, Int) -> Option[Bytes]`
- `bufferSize: fn(&Bytes) -> Int`
- `swissTableEmpty: fnV -> FlatMap[V]`
- `swissTableLookup: fn[V](&FlatMap[V], UInt64) -> Option[V]`
- `swissTableInsert: fn[V](&FlatMap[V], UInt64, V) -> FlatMap[V]`
- `swissTableDelete: fn[V](&FlatMap[V], UInt64) -> FlatMap[V]`
- `swissTableEntries: fnV -> Array[(UInt64, V)]`
- `swissTableSize: fnV -> Int`
- `csvRecords: fn(Bytes, Str) -> Option[(Array[Array[Str]], Int, Int)]`, the native record scan
  [[Std Csv]] reads through ([[Eval Csv]])
- `jsonDecode: fn(Str) -> Option[Std.Json.Json]`, the native decoder [[Std Json]] tries first
  ([[Eval Json]])
- `jsonEncode: fn(&Std.Json.Json, Bool) -> Str`, the native encoder behind [[Std Json]]'s `encode`
  and `encodePretty`
- `binaryEncode: fn(&Std.Binary.Node) -> Bytes` and `binaryDecode: fn(Bytes) -> Result[Std.Binary.Node, Str]`, the node codec in [[Eval Binary]]
- `xmlDecode: fn(Str) -> Option[Std.Xml.Tag]`, the native reader [[Std Xml]] tries first
  ([[Eval Xml]])

Resolved Grill Log: Type buffers as `Bytes` and tables as `FlatMap[V]` with full type-safety and polymorphic value variables.

## Low-level buffer extensions and vectorized column type signatures

Wires type schemes for the 13 extended primitives:
- `bufferReadI64: fn(Bytes, Int) -> Option[Int64]`
- `bufferWriteI64: fn(Bytes, Int, Int64) -> Option[Bytes]`
- `bufferReadF64: fn(Bytes, Int) -> Option[Float64]`
- `bufferWriteF64: fn(Bytes, Int, Float64) -> Option[Bytes]`
- `bufferReadU32: fn(Bytes, Int) -> Option[UInt32]`
- `bufferWriteU32: fn(Bytes, Int, UInt32) -> Option[Bytes]`
- `bufferFill: fn(Bytes, Int, Int, UInt8) -> Option[Bytes]`
- `bufferCompare: fn(Bytes, Int, Bytes, Int, Int) -> Option[Int]`
- `columnSumU64: fn(Bytes, Bytes, Int) -> UInt64`
- `columnMinU64: fn(Bytes, Bytes, Int) -> Option[UInt64]`
- `columnMaxU64: fn(Bytes, Bytes, Int) -> Option[UInt64]`
- `columnFilterGtU64: fn(Bytes, Bytes, Int, UInt64) -> Bytes`
- `columnProjectU64: fn(Bytes, Bytes, Bytes, Int) -> (Bytes, Bytes, Int)`
- `columnSumF64: fn(Bytes, Bytes, Int) -> Float64`
- `columnMinF64: fn(Bytes, Bytes, Int) -> Option[Float64]`
- `columnMaxF64: fn(Bytes, Bytes, Int) -> Option[Float64]`
- `columnFilterGtF64: fn(Bytes, Bytes, Int, Float64) -> Bytes`
- `columnFilterLtF64: fn(Bytes, Bytes, Int, Float64) -> Bytes`
- `columnProjectF64: fn(Bytes, Bytes, Bytes, Int) -> (Bytes, Bytes, Int)`
- `columnAddF64: fn(Bytes, Bytes, Bytes, Bytes, Int) -> (Bytes, Bytes)`
- `columnBitmapAnd: fn(Bytes, Bytes, Int) -> Bytes`
- `columnBitmapOr: fn(Bytes, Bytes, Int) -> Bytes`
- `columnBitmapNot: fn(Bytes, Int) -> Bytes`
- `columnBitmapCount: fn(Bytes, Int) -> Int`
- `columnSortIndicesU64: fn(Bytes, Bytes, Int) -> Bytes`
- `columnSortIndicesF64: fn(Bytes, Bytes, Int) -> Bytes`
- `columnBinarySearchU64: fn(Bytes, Bytes, Int, UInt64) -> Option[Int]`
- `columnBinarySearchF64: fn(Bytes, Bytes, Int, Float64) -> Option[Int]`
- `columnGatherU64: fn(Bytes, Bytes, Bytes, Int) -> (Bytes, Bytes, Int)`
- `columnGatherF64: fn(Bytes, Bytes, Bytes, Int) -> (Bytes, Bytes, Int)`

### Resolved Grill Log
- **Q:** Should buffer operations require unsafe casts or pointer types? **A:** No; type buffer arguments as `Bytes` and scalar values as their precise fixed-width nominal types (`Int64`, `Float64`, `UInt32`, `UInt8`, `UInt64`).
- **Q:** How are multi-result vector projections typed? **A:** As structural tuples `(Bytes, Bytes, Int)` or `(Bytes, Bytes)` avoiding heap-allocated record overhead.
- **Q:** How are permutation indexes typed? **A:** Permutation index buffers are typed as `Bytes`, holding contiguous 64-bit row offsets; binary search returns `Option[Int]` for the matched row offset.






## TLS and binary compression implementation contract

tlsUpgradeWithin: (Int,Str,Int)->Result[Int,Str]; gzipCompress: (Bytes,Int,Int)->Result[Bytes,Str]; gzipDecompress: (Bytes,Int)->Result[Bytes,Str].

Resolved Grill Log: protocol bytes must remain bytes; verified transport cannot downgrade. Errors remain explicit and resource ownership transfers once. Implementation is code-only; no validation or readiness claim.

## Native checksum signature (#343)

`checksumOf(kind: Int, previous: UInt64, source: Bytes) -> UInt64` is a pure built-in: codes 0–4
select CRC-32 (IEEE), CRC-32C, CRC-64/ECMA-182 as xz uses it, FNV-1a 32, and FNV-1a 64 in
[[Eval Checksum]]. [[Std Checksum]] is its only caller and the typed surface.

Resolved Grill Log: a code rather than a named sum because a wired-in signature cannot name a type a
library declares; an unknown code or a `previous` outside `UInt64` aborts with `E7001` rather than
answering a checksum of nothing.

## Atomic byte replacement (#385)

`writeFileAtomically(Str, Bytes) -> Result[(), Str]` is registered as a monomorphic
effect signature. [[Std Fs]] lends bytes in its public wrapper and passes their value
to this runtime primitive; [[Eval Effect]] owns admission and execution.

Resolved Grill Log: preserve explicit byte payload and typed failure, while portable
filesystem policy remains in [[Std Fs]] and [[Eval Io]].

`clockNanos` is typed `() -> Int` beside `clock` (#670).

## Binary64 kernel signatures

Every [[Float Kernel Identity]] entry is bound from its shape: `FloatArguments n` takes n Float64
values to Float64; `FloatToWord` is Float64 to UInt64; `WordToFloat` is UInt64 to Float64;
`IntToFloat` is Int to Float64; `FloatToInt` is Float64 to `Option[Int]`.
Grill Log — **Q:** write each signature out? **A:** No; the shape is the one statement of arity.

Lane kernels derive their schemes from `laneKernelSignature`: bytes, Float64, Int, arrays of
either, `Option` of one, or a tuple of three byte lanes.

## Desktop and signature names (#833)

Types the Ed25519 builtins over `Bytes`, the WebView effects (`webviewSend: Str`,
`webviewPump: Int -> Bool`, `webviewEvents: Bytes`, `webviewBody: Int -> Bytes`,
`webviewRespond: Int, Int, Str, Bytes`), `modifiedTime: Str -> Int` and `executablePath: Str`, each
effect answering `Result[_, Str]`.

## Referenced by

[[src/Pudu/Type/_MOC]]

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

mutexAcquireWithin(Int, Int) -> Result[Bool, Str] is a monomorphic signature. Resolved Grill Log (#476): the boolean distinguishes admission from expiry without altering existing effects. This closed signature table has a bounded size exception at 556 lines; no checking or lifecycle policy enters it.

## Constructor binding identity (#774)

Mark only Some/None as Option constructors and Ok/Err as Result constructors. Ordinary primitive signatures retain ValueBinding.

Resolved Grill Log: identity belongs to the selected binding; schemes remain type-only and ordinary shadows clear constructor roles. See [[Constructor Binding Delivery]].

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

## Joined scope retirement (#480)

Declare mutexClose(Int) -> Result[(), Str] alongside synchronization effects. Resolved Grill Log: preserve existing schemes; the closed signature table has a bounded exception at 514 lines with no lifecycle logic.

Resolved Grill Log: `htmlRender` takes a reference to a `Std.Html.Html` page and a Bool, and answers Str.

## httpHeaderPairs signature (#1021)

The prelude binds `httpHeaderPairs` as a function from `Str` to an array of `(Str, Str)`, matching the lowering and evaluator entries.

Resolved Grill Log: the checked signature and the runtime answer agree, so a misuse is a checker diagnostic and never a runtime refusal.

## Panic signature (#634)

`panic` is bound as `fn(Str) -> Never`, an ordinary typed value. Checking gives it no special case,
so `let x: Int = panic` is a type mismatch, `E3001`.
