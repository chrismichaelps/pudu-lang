---
type: module
path: "@root/src/Pudu/Eval/Install.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.45
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.85
tags: [module, medium, runtime]
aliases: [Eval Install]
---

# Eval Install

## Purpose

Put a module's declarations into the environment before anything runs: functions, foreign
bindings, variant constructors, implementation methods, and then the constants that may reference
them.

An installed method lists its implementation's type parameters before its own, the order a static selection lists the types it chose.

## Interface

```haskell
type Evaluate = Located Expression -> Evaluator Value

loadDeclarations :: Evaluate -> [Located Declaration] -> Evaluator ()
targetNameOf     :: Located TypeSyntax -> Maybe Text
lastSegmentOf    :: NonEmpty Text -> Text
```

### Governance

- `loadModuleDeclarationsWith` binds a constant from its folded value ([[Eval Frozen]]) when folding
  produced one, and evaluates its initializer, in declaration order, when it did not.

- The wired-in sums record their variants' owners exactly as a declared sum does. Without it an implementation written for `Option` or `Result` is looked for under `Some` or `Err`, and is never found.
- **Order is the whole point.** Functions and variant constructors are installed before any constant
  runs, so mutual recursion and forward references work exactly as [[Name Resolution]] promised they
  would. A constant evaluated before its neighbours exist would make declaration order matter in a
  language whose resolution says it does not.
- An implementation's methods are installed under a key naming the type they implement for, and
  again under the trait, so a member access on a value and a trait-qualified call both find them.
- A trait member carrying a body is a default: an implementation that does not override it still
  has it, and `inheritedDefaults` is what puts it there.
- A variant is bound unqualified and under its type's name, so `Circle` and `Shape.Circle(3)` reach
  the same value.
- The `Evaluate` capability exists because a module constant's value is an expression, and
  evaluating one needs the environment this module is still building. One direction has to be an
  argument, and this is that direction.
- A foreign binding retains the block-local handle crossings, whether its result is owned, and
  whether it is the declared release for a handle. The evaluator therefore does not rediscover
  ownership from function names at call time.
- A foreign binding keeps its idiomatic local name as the environment key and the explicitly mapped
  native symbol, when present, as the dynamic-loader key. Release ownership is still related by
  local declaration names, so a foreign spelling never leaks into name resolution.
- An owned producer resolves its `by` name to the release declaration's exact native symbol while
  the block is installed. Runtime teardown therefore calls what the declaration mapped, not a local
  spelling or naming convention.

### Linkage

- **Requires:** [[Eval Value]], [[Eval Env]], [[Syntax Tree]].
- **Consumed by:** [[Evaluator]].

## Algorithm

Install the built-in constructors, collect trait members into a table, install every declaration
against it, then evaluate each constant in declaration order.

## Negative Logic (Prohibited Paths)

- No evaluation of anything but a constant's initialiser, and that only through the capability.
- No installing a constant before the functions it may call.
- No typing decisions.

## Inherited defaults that name Self

`installMethods` binds an inherited default whose reachable names include `Self` with `withTarget`, using the implementation target, before it installs the default. Other defaults install unchanged. Reachable names come from the capture module.

## Grill Log

- **Q:** Where does the self-call flag come from for installed functions and declared methods? **A:** Both `FunctionDeclaration` and `declaredClosure` pass `callsItself` of the function as the final `Closure` field, so every construction site here agrees with the one in [[Evaluator]] for function literals. _Rationale:_ a closure built without the flag would silently drop a self-calling function from the whole-function tier. _Rejected:_ defaulting the field to `True` at install time, which would offer every declared function to the tier and pay the lookup on calls that can never use it.

- **Q:** Where are `#index` and `#setIndex` bound? **A:** With the other builtins, under names no program can write (#534).

- **Q:** How does an implementation inherit a default from a trait its module imports? **A:** Each module publishes its traits' defaults while it loads, under `#Trait.member` keys (`#` cannot begin a written name). They are scoped to that module like every method it adds, so an inherited body resolves names where the trait was written: `Lib`'s private `shout`, not the importer's. An implementation of a trait its own module declares takes the members directly; otherwise it copies the published closures, scope and all, with its own type parameters leading (#530). Trait names are bare here, as method owners are.

- **Q:** How is an implementation for a type named like a built-in type installed? **A:** When this module declares the type, the methods are bound under `declaredOwner` of its name (`@Range.toArray`); otherwise the name means the built-in type and is bound bare. An implementation written in another module for an imported type of such a name is bound bare, which is a known limit of name-keyed methods (#529).

- **Q:** Look up a release by local name during teardown? **A:** No; resolve its native symbol while
  installing the foreign block. _Rationale:_ `symbol "MemFree"` proves local and native names may
  differ, and cleanup must call the same declaration explicit release calls. _Rejected:_ guessing
  the exported symbol from the Pudu name.
- **Q:** Store impl parameters separately? **A:** No; the function's parameter list is what selection binds against.

Resolved Grill Log: `UrlEncodeBuiltin` (issue #1007) is installed under `urlEncodeComponent` with the other pure builtins, and kernel names still derive from the owning identity list.
- **Q:** How are the two builtins bound into the environment? **A:** Each is bound by its source name beside the other buffer builtins. (2026-12-25, refs #1365).
- **Q:** Why are defaults that name `Self` bound when they are installed? **A:** A default is written before its `Self` is known, and a call by the type's name supplies no receiver to read `Self` from.

## Binary64 kernels

Installation binds every kernel in `floatKernels` under its `floatKernelName`, beside the
decimal primitives. Grill Log — **Q:** list kernel names here? **A:** No; they derive from
[[Float Kernel Identity]] so no list can drift.

Lane kernels bind the same way from `laneKernels` under `laneKernelName`.

## Resolved Grill Log for #876 — Interpreter callback values

Install the callback registration value and unregistration member under
the declaring name. A foreign function binding records checked native
callback and context positions and the complete trampoline signature.
Record arguments use the declaring module's canonical runtime owner.

## Resolved Grill Log for #877 — Foreign loan settlement

Resolve a parameter's loan mode from its reference type and qualify the pointee crossing with the same record owner as by-value arguments.

## Resolved Grill Log for #877 — Checked foreign bounds

Install length relations from the same signature resolver used by declaration checking. Keep the relations in signature order.

## Resolved Grill Log for #877 — Interpreter array crossings

Install checked array-loan element crossings under the same qualified record owner used by other crossings.

## Resolved Grill Log for #877 — Optional handles

Install nullable handle inputs and results with the existing handle carrier and a separate optionality flag.

## Resolved Grill Log for #877 — Returned run settlement

Use the returned run contract to install the ABI result as an opaque temporary transfer. Qualify the array element layout as for an input run.

## Resolved Grill Log for #877 — Nullable loans

Preserve nullable reference positions separately from optional opaque handle inputs. Install only reference positions with an admissible pointee.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Evaluator]] · [[Name Resolution]]

## Cryptographic builtin installation

Installs `sha3_256Of`, `sha3_512Of`, `blake2b256Of`, `blake2b512Of`, `hmacSha512Of`, and
`constantTimeEqual` as pure builtin values beside the existing SHA-2 primitives.

Resolved Grill Log: installation uses the canonical names from [[Eval Builtin Definition]] and does
not add aliases whose spelling could obscure the selected algorithm.

## Audio-kernel installation

Installs `audioToneBytes` and `audioRampBytes` as pure builtin values. Resolved Grill Log: install
their canonical low-level names for [[Std Audio Graph]] without exposing target-device vocabulary.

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

`WordMapMembersBuiltin` is installed under the name `wordMapMembers`. It is dispatched as a
pure primitive taking `Map[UInt64, UInt64]` and returning `Array[UInt64]`.

Resolved Grill Log: Register as a pure built-in alongside existing word-map operations. Emit
unpacked IDs directly as an ArrayValue. No tests or measurements run.

## Buffer and SwissTable installation

Binds the 12 primitive names in the initial evaluation environment:
`bufferAlloc`, `bufferReadU64`, `bufferWriteU64`, `bufferScanU64`, `bufferCopy`, `bufferSize`,
`swissTableEmpty`, `swissTableLookup`, `swissTableInsert`, `swissTableDelete`, `swissTableEntries`,
and `swissTableSize`. Each name maps to its corresponding `Builtin` constructor. `csvRecords` binds
`CsvRecordsBuiltin`, `jsonDecode` binds `JsonDecodeBuiltin`, `jsonEncode` binds `JsonEncodeBuiltin`, `binaryEncode` and `binaryDecode` bind their [[Eval Binary]] builtins, and
`xmlDecode` binds `XmlDecodeBuiltin` the same way.

Resolved Grill Log: Install all 12 primitives as first-class builtin values available at top-level scope without dynamic handle allocation.

## Low-level buffer extensions and vectorized column installation

Binds the 24 extended primitive names in the initial evaluation environment:
`bufferReadI64`, `bufferWriteI64`, `bufferReadF64`, `bufferWriteF64`, `bufferReadU32`, `bufferWriteU32`,
`bufferFill`, `bufferCompare`, `columnSumU64`, `columnMinU64`, `columnMaxU64`, `columnFilterGtU64`, `columnProjectU64`,
`columnSumF64`, `columnMinF64`, `columnMaxF64`, `columnFilterGtF64`, `columnFilterLtF64`, `columnProjectF64`,
`columnAddF64`, `columnBitmapAnd`, `columnBitmapOr`, `columnBitmapNot`, `columnBitmapCount`,
`columnSortIndicesU64`, `columnSortIndicesF64`, `columnBinarySearchU64`, `columnBinarySearchF64`,
`columnGatherU64`, and `columnGatherF64`.
Each name maps directly to its `BuiltinValue` in the runtime environment.

### Resolved Grill Log
- **Q:** Require manual import of columnar and hardware memory builtins? **A:** No; install them directly in the runtime environment matching existing buffer builtins for zero-cost primitive execution.
- **Q:** How are permutation sort and binary search installed? **A:** Registered in `builtinValues` with their direct names (`columnSortIndicesU64`, etc.) so `Std.Column` delegates without intermediate shims.

## Native checksum installation (#343)

Installs `checksumOf` as a pure built-in value beside the digests, under its canonical name.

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

Closure construction initializes the internal MultiMap forwarding proof cache to
Nothing; module scoping later proves and memoizes eligible captured wrappers.
Resolved Grill Log: installation does not infer a primitive from declaration names.

## Static selection during initialization (#457)

Mark the current module frames after installing declarations and before evaluating constants.
Nested calls then recognize local type witnesses during folding and ordinary loading alike.
Resolved Grill Log: one declaration-loading boundary covers root and dependency initializers;
imports stay outside the local witness frame and effect permissions remain unchanged.

## Record field order (#519)

Installing a record declaration, and each record-payload variant of a sum,
records its field order in [[Eval Env]].
## Bound provider evidence (#743)

Install a projected canonical implementation trait path under its full identity and retain the legacy basename alias for existing explicit qualified calls. Default-member inheritance continues to look up its local trait declaration by basename. Both keys reference the same closure and defining environment.

Resolved Grill Log: preserve the checker-selected provider through ordinary executable symbols,
including retained methods and receiver aliases. Do not infer a provider from declaration order,
receiver spelling, or runtime type arguments. Existing evaluation order and lending stay intact.
See [[Bound Provider Delivery]].

## Canonical record owners (#761)

Install methods globally under the complete owner key. Bind short concrete method aliases only in the declaring module frame, where import aliases and captured module scope preserve their meaning. Keep canonical trait/owner keys. The named module loader qualifies record crossings recursively after ordinary foreign admission; raw declaration loading keeps unqualified test values.

Resolved Grill Log: identity comes from the checked declaration, never import order or a basename guess. Preserve observable labels, lexical shadowing, field effects and failure provenance; no runtime filesystem lookup. See [[Canonical Runtime Owner Delivery]].

Resolved Grill Log: retain legacy basename method keys for sum receivers until their separate owner representation is repaired. Canonical record dispatch never selects these aliases; local explicit aliases retain defining module captures.

## Positional sum owners (#761)

Install positional constructors with their defining module plus sum type as canonical owner. Bind both the local type namespace and its canonical namespace to the same constructor entries so generated full-owner references retain metadata. Legacy named-payload lookup records canonical sum owners; named-payload value representation remains a separate #761 partition.

Resolved Grill Log: identity comes from the declaration or native ABI, not a global short-tag registry. Keep labels, evaluation order, effects and wire bytes stable. See [[Positional Sum Owner Delivery]].

## Structural implementation witnesses (#735)

Share one PendingHead metadata value across each implementation's methods: its
ordered binder names and complete checked target. Ordinary functions have no
head. Keep impl parameters before method parameters in the original Function.
Resolved Grill Log: installation retains checked structure without matching it,
changing captures, copying bodies, or recovering types from program data. See
[[Runtime Implementation Head]] and [[Eval Type Witness]].

## Field order under canonical owners (#798)

A record definition records its field order under both its own name and its
namespaced owner; dev's canonical variant owners and named sum payloads
(`::sum::` paths) replace the per-variant order the stack kept.

## Declared owners named like built-ins (#529)

A declared type whose name a built-in value also answers to is keyed by [[Eval Declared Owner]]: `@Name` for its methods, records, sums, witnesses and qualified calls, the bare name for built-in values.

## Text-view primitive installation (#527)

Install textByteSize, textByteSlice, textByteFind, textByteFindLast and
textScalarAt as pure builtin values for [[Eval TextView]]. Resolved Grill
Log: retain current dev's canonical owners, structural implementation heads
and imported-default scopes when integrating the earlier view branch.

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

## Resolved Grill Log for callback group slots

Install native callback slots from the shared checked signature and group placement.

## Resolved Grill Log for interpreter callback groups

Install qualified callback member signatures once at binding installation.

## Resolved Grill Log for interpreted Objective-C dispatch

Retain the derived selector and native class alias alongside the checked foreign binding.

## Resolved Grill Log for Objective-C delegates

`installDelegate` installs a delegate's members through `qualifyCallbackSignature` and `qualifiedGroupMembers`, the helpers group callbacks already use, so callback members get one qualification path.

Resolved Grill Log: `htmlRender` is bound to [[Eval Html Render]].

## httpHeaderPairs binding (#1021)

Installs `httpHeaderPairs` as `HttpHeadersBuiltin`, beside `urlEncodeComponent`, so the builtin is also a value that can be passed as a callable.

Resolved Grill Log: the binding is made with the other builtins, so a callable reference and a direct call reach the same function.

## Carried sums (#1351)

- Installing a type's variants works out its carried-sum table once and stores it in `Fixed` as `fixedCarriedSums`. Classification reads that table and never rebuilds it.

## Variant parts

- `carriedVariant` records every variant of a declared sum with positional parts. A part the declaration writes as a scalar has that kind, and any other part is pending. A variant with named fields is not carried.

## Constant order (uses Eval Constant Order)

Constants are evaluated in the order [[Eval Constant Order]] gives: a constant comes after the
constants its initialiser reads, directly or through a function. A cycle keeps source order.
