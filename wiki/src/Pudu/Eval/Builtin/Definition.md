---
type: module
path: "@root/src/Pudu/Eval/Builtin/Definition.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.25
depth_status: SHALLOW
coupling: 1.0
interface_stability: 0.9
tags: [module, shallow, runtime]
aliases: [Eval Builtin Definition]
---

# Eval Builtin Definition

`ChannelPullWithinBuiltin` appends the name `channelPullWithin`. Resolved Grill Log: append the
constructor to preserve existing packed tag identities; typed wrappers own public outcomes.

`CellDisposeBuiltin`, `MutexDisposeBuiltin` and `ForgetThreadBuiltin` append explicit disposal tags
with names `cellDispose`, `mutexDispose` and `forgetThread`. Resolved Grill Log: preserve existing tags.

`RegexFindAllSlotsBuiltin` names the builtin `regexFindAllSlots`, with one entry in the total `builtinName` match.

## Purpose

Name the evaluator's closed set of wired-in functions and provide the one canonical mapping from
each tag to its source-level binding.

## Interface

```haskell
data Builtin = ...
builtinName :: Builtin -> Text
```

[[Eval Value]] re-exports this interface so existing consumers keep the same import surface.

## Governance

- This module contains definitions only. Application, effect execution, typing, and installation
  remain in their existing phase-specific modules.
- Every constructor has exactly one source-level name in the total `builtinName` match.
- Adding a wired-in function requires corresponding evaluator and prelude work; a constructor here
  does not by itself expose a language feature.
- Persistent audio has seven explicit tags—open, write, pause, resume, volume, snapshot, and close—
  rather than one selector-driven primitive, so arity and carrier shape remain statically visible.

## Linkage

- **Requires:** host `Text` only.
- **Consumed by:** [[Eval Value]], which preserves the established public import boundary.

## Negative Logic (Prohibited Paths)

- No runtime `Value` dependency. Introducing one would recreate the size and dependency pressure
  this definition seam removes.
- No dispatch or host effects. Those belong to [[Eval Builtin]] and [[Eval Effect]].

## Seek and await builtins

The `Builtin` type gains `SeekReaderBuiltin`, named `seekReader`, and `TlsAwaitBuiltin`, named `tlsAwait`. Both appear in the constructor list, the `builtinName` table and the effect list in Eval Effect.

## Grill Log

- **Q:** Why are `IndexOperatorBuiltin` and `SetIndexOperatorBuiltin` builtins? **A:** They are the targets of the `[]` rewrite and need the call's context to call a program's method, so dispatch handles them directly rather than through the generic route (#534).

- **Q:** Why split definitions instead of granting [[Eval Value]] a size exception? **A:** The
  builtin tags and name table form a complete, dependency-light seam and account for enough code to
  return `Value.hs` below 500 lines. _Rationale:_ callers retain source compatibility through
  re-export while the split gives the closed vocabulary one auditable home. _Rejected:_ an
  undocumented size exception; moving unrelated value constructors or ordering logic.
- **Q:** Should callers import this module directly? **A:** Not by default. _Rationale:_
  [[Eval Value]] remains the compatibility boundary, while this module is an internal depth split.
  _Rejected:_ rewriting every evaluator import for a no-semantics refactor.

Resolved Grill Log: `UrlEncodeBuiltin` (issue #1007) appends the name `urlEncodeComponent` at the end, preserving existing packed tag identities.
- **Q:** Where are the two builtins named? **A:** Their constructors are in the builtin data type, and their source names are in the name table. (2026-12-25, refs #1365).
- **Q:** Where are the new builtins registered? **A:** In the constructor list, the `builtinName` table and the effect list in Eval Effect.

## Cryptographic builtin vocabulary

The closed vocabulary adds `Sha3_256Builtin`, `Sha3_512Builtin`, `Blake2b256Builtin`,
`Blake2b512Builtin`, `HmacSha512Builtin`, and `ConstantTimeEqualBuiltin`, each with one exact
source-level name.

Resolved Grill Log: keep algorithm families as separate constructors rather than a string-selected
digest builtin, preserving total naming and exhaustive dispatch.

## Desktop capability vocabulary

`DesktopOpenBuiltin`, `DesktopPresentBuiltin`, `DesktopPumpBuiltin`, `DesktopInputsBuiltin`, `DesktopConfigureBuiltin`,
`DesktopClipboardReadBuiltin`, `DesktopClipboardWriteBuiltin`, `DesktopAccessibilityBuiltin`,
`DesktopAccessibilityReportBuiltin`, `DesktopMenuBuiltin`, `DesktopMenuReportBuiltin`, and
`DesktopCloseBuiltin` name the
desktop operations beneath [[Std Ui Desktop]]. Separate constructors keep arity and
failure attribution exhaustive; no string-selected operation or framework symbol enters the
language.

Resolved Grill Log: expose a resource lifecycle rather than a blocking demo primitive, so later
application spaces can reuse the same presenter without changing the effect ABI.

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

## Buffer and SwissTable built-in definitions

Registers `BufferAllocBuiltin`, `BufferReadU64Builtin`, `BufferWriteU64Builtin`, `BufferScanU64Builtin`,
`BufferCopyBuiltin`, `BufferSizeBuiltin`, `SwissTableEmptyBuiltin`, `SwissTableLookupBuiltin`,
`SwissTableInsertBuiltin`, `SwissTableDeleteBuiltin`, `SwissTableEntriesBuiltin`, and
`SwissTableSizeBuiltin` in the closed builtin enumeration. `CsvRecordsBuiltin` names `csvRecords`,
the native record scan in [[Eval Csv]], `JsonDecodeBuiltin` names `jsonDecode`, the native
decoder, and `JsonEncodeBuiltin` names `jsonEncode`, the native encoder, both in [[Eval Json]].
`BinaryEncodeBuiltin` and `BinaryDecodeBuiltin` name `binaryEncode` and `binaryDecode`, in [[Eval Binary]].
`XmlDecodeBuiltin` names `xmlDecode`, the native reader in [[Eval Xml]].

Resolved Grill Log: Register explicit enum tags for low-level memory buffers and flat hash tables
to enable direct O(1) builtin dispatch without runtime string lookups.




## TLS and binary compression implementation contract

Registers tlsUpgradeWithin(Int,Str,Int), gzipCompress(Bytes,Int,Int), gzipDecompress(Bytes,Int) as named effect primitives returning Result[T,Str].

Resolved Grill Log: protocol bytes must remain bytes; verified transport cannot downgrade. Errors remain explicit and resource ownership transfers once. Implementation is code-only; no validation or readiness claim.

## Native checksum tag (#343)

Registers `ChecksumBuiltin` with the canonical name `checksumOf`.

Resolved Grill Log: one tag for every algorithm, selected by a code, keeps the wired-in surface one
name wide.

## Atomic byte replacement (#385)

`WriteFileAtomicallyBuiltin` has the canonical source name `writeFileAtomically`.
[[Eval Effect]] dispatches it; [[Semantic Prelude]] installs its name and
[[Type Check Prelude]] states its signature.

Resolved Grill Log: use one explicit constructor and total name mapping for atomic
replacement; definitions retain no runtime policy.

## Binary64 and lane kernels

`LaneKernelBuiltin !LaneKernel` carries every [[Lane Kernel Identity]] entry the same way.

`FloatKernelBuiltin !FloatKernel` is one constructor for every [[Float Kernel Identity]] entry;
`builtinName` delegates to `floatKernelName`, so a kernel's binding has one spelling.
Grill Log — **Q:** one constructor per kernel? **A:** No; a carried enumeration keeps the
evaluator, checker and resolver reading the same closed list.

## Desktop and signature builtins (#833)

Adds `Ed25519PublicBuiltin`, `Ed25519SignBuiltin`, `Ed25519VerifyBuiltin`, the five
`Webview*Builtin` effects, `ModifiedTimeBuiltin` and `ExecutablePathBuiltin`, with their prelude
names.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Value]] · [[Eval Builtin]] · [[Eval Effect]]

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

mutexAcquireWithin has an appended MutexAcquireWithinBuiltin tag and total name mapping. Resolved Grill Log (#476): append after existing tags to preserve packed identities; execution stays in [[Eval Concurrent]].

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

Append MutexCloseBuiltin after all existing tags with the single source name mutexClose. Resolved Grill Log: preserve packed tag identities and keep lifecycle execution in the concurrency coordinator.

Resolved Grill Log: `HtmlRenderBuiltin` is named `htmlRender`.

## httpHeaderPairs constructor (#1021)

`HttpHeadersBuiltin` is a builtin constructor, and its name `httpHeaderPairs` is in the name table beside `UrlEncodeBuiltin`.

Resolved Grill Log: the constructor and its name are added together, so the name table stays total.
