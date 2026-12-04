---
type: module
path: "@root/packages/pudu/v0.1/pudu.cabal"
fidelity: Active
tags: [module, build]
aliases: [Pudu Cabal Manifest]
---

# Pudu Cabal Manifest

Register [[Backend Frame Slots]] and [[Backend Frame Slot References]].
Resolved Grill Log: allocation and rewriting use the same exhaustive traversal.

Register [[Native Binary Kernels]] with the existing runtime families.
Resolved Grill Log: the generated codec uses the existing C11 runtime and
requires no additional package or link dependency.

Register Pudu.Core.Keyed and Pudu.Compiler.Lower.WordMap (#810), with existing
dependencies. Resolved Grill Log: domain tags remain backend-independent and
lowering stays compiler-owned; no new runtime linkage or package dependency.

Register Diagnostic.Host, Cli.Memory, Backend.Runtime.Frame and Backend.Emit.Frame
using existing dependencies. Resolved Grill Log (#499): the CLI and generated
runtime share host-failure text; frame generation stays independent of compiler
and frontend modules.

Register [[Compiler Product Publication]] as the bounded cache-admission and
product-lifetime boundary. Resolved Grill Log: preserve compiler phases and
cache identity; full analysis remains available independently of executable reuse.

Register [[Native Host Input]] alongside the other host families. Resolved Grill Log: standard-input lowering and whole-file decoding use the existing host boundary with no new package dependency.

## Purpose and interface

Distribute `lib/Ark/Assets/*.pudu`, including [[Ark Texture Asset]]. Resolved Grill Log: nested
CPU asset modules are shipped library data and must remain present outside the checkout.

Distribute `lib/Ark/Net/*.pudu` with the root net module, including [[Ark Replication]];
[[Ark Net Gate]] checks the archive.

Distribute `lib/Ark/Editor/*.pudu`, including [[Ark Inspect]]; the editor root has no module of
its own yet, so only the nested glob ships it.

Distribute `lib/Ark/Game/*.pudu` with the root game module, including [[Ark Game Camera]];
[[Ark Game Gate]] checks the archive.

Distribute `lib/Ark/Animation/*.pudu` with the root animation module, including [[Ark Animation
Machine]]; [[Ark Animation Gate]] checks the archive.

Distribute `lib/Ark/Physics/*.pudu` with the root physics facade. Resolved Grill Log: the
source archive must retain contact, step and query modules; checkout-only success is insufficient.

`lib/Std/Mobile/*.pudu` ships the native mobile view, stream and host modules (#914); an installed
compiler without it could not resolve `Std.Mobile`.

Distribute `lib/Ark/*.pudu` and `lib/Ark/Math/*.pudu` beside Std in the existing library data
root. [[Ark Math]] and [[Ark Matrix]] are language-distribution data, with no separate package
or native dependency. Resolved Grill Log: source archives must contain both root and nested
Ark modules even when a checkout's library root is unavailable.

Declare package metadata, compiler library modules, executable components, test components, compiler
warnings, language defaults, dependencies, and native bridge linkage for the Cabal build.

## Dependencies and consumers

Cabal consumes this manifest and `cabal.project`. The library includes [[Eval Foreign Resource]] and [[Eval Foreign Result]]
alongside [[Eval Foreign]], [[Foreign Call]], and [[Foreign Ownership]]. Source module registration
must match actual Haskell module declarations. Existing dependency and toolchain policies remain
those in [[grammar/haskell]]. A test module is registered the same way: an unregistered spec compiles
nowhere and runs never, so the suite reports success without it.

## Invariants and negative logic

[[Type Check Derive]] and [[Type Substitution]] are explicit production modules.
[[Derive Catalogue]] is an explicit production module for the graph-local
canonical candidate/request inventory; registration adds no dependency.
Register [[Validated Derive Definitions]] as the abstract definition admission
boundary, reusing semantic resolution and the existing checker.
Register [[Derive Target Application]] for direct bounded type reconstruction.
Register [[Compile-Time Dependency Closure]] as the pure graph cache-dependency
inventory, with no new dependency.
The former validates signatures; the latter is a pure utility shared by ordinary
checking. Resolved Grill Log: register each module without adding dependencies.

Do not introduce Pudu value/effect semantics, implicit network setup, private governance inputs,
or alternate compiler semantics through build metadata. The executable's overrideable GC budget
is an operational policy resolved below. Every new library module must be registered explicitly.
`Std/Audio/*.pudu` and `Std/Ui/*.pudu` are both source-distribution data, including their nested
modules. The macOS desktop adapter and Cocoa/CoreGraphics framework linkage are conditional on
`os(osx)`; other targets compile the typed unsupported implementation in [[Eval Desktop]].
The framework-neutral desktop header is an explicit source-distribution input.
The framework-neutral audio header is likewise distributed explicitly. On macOS the private audio
adapter and AudioToolbox linkage are conditional on `os(osx)`; other targets compile [[Eval Audio
Device]] with a stable unsupported result and no Apple headers.

[[Pudu CLI Init]] is a compiler-library module so both the executable and repository tests exercise
one initialization contract. Its filesystem and text needs are already production dependencies; no
new runtime package is introduced.

[[Pudu Lint]], [[Pudu Lint Config]], and [[Pudu CLI Lint]] are compiler-library modules. They reuse existing syntax,
typing, diagnostic, JSON, directory, text, and filepath dependencies; linting introduces no foreign
tool, plugin runtime, or package dependency.

The production `pudu` package contains the compiler library and executable only. Repository tests
belong to [[Pudu Test Cabal Manifest]], a sibling package rooted where `test/` and `test-fixtures/`
actually live. No component may escape this package through `..`: Cabal source archives reject such
links, which made a clean `cabal install exe:pudu` fail even though in-tree builds worked.

## Grill Log

- **Q:** Give every runtime capability a collector for the interpreter's small
  allocation bursts? **A:** Bound the executable's default GC worker count to
  two with `-with-rtsopts=-qn2`. Paired normal runs show Arrays 947 → 873 ms,
  Loop 714 → 649 ms and MultiMap 922 → 899 ms when collection stops
  synchronizing eight workers. Runtime capabilities and server worker
  parallelism retain their existing policy; explicit RTS flags can override
  collection policy. Validate the ordinary benchmark script and concurrent
  request benchmark after linking the default, rather than reporting flag-only
  experiments as delivered behavior. No library or repository-test default
  changes, additional dependency or hard-coded optimization level is introduced.

- **Q:** Let lane kernel buffers count against the nursery? **A:** No; the executable also
  links `-AL32m`. Each lane kernel allocates a whole pinned buffer, and with the default limit
  nearly every call triggered a stop-the-world collection that waited for the other threads'
  non-allocating kernel loops, so lane work on four workers ran no faster than on one (112 vs
  113 ms). Raising only the large-object limit, not every capability's nursery, lets those
  buffers accumulate up to 32 MB between collections: four workers 103 → 49 ms, one worker
  unchanged (105 → 107 ms) and peak memory 178 → 159 MB. 128 MB made one worker 11% slower and
  added 110 MB; 16 MB left a third of the speedup unrealised. [[Lane Collection Gate]] counts the
  collections; [[Lane Parallel Benchmark]] records the throughput.

- **Q:** Leave an extracted runtime module outside the library module list? **A:** No. Registration
  keeps source distributions and builds aware of the implementation dependency.
- **Q:** Add a dependency for ownership cleanup? **A:** No; the existing base, STM, containers, and
  text dependencies supply the required primitives.
- **Q:** Link Apple frameworks on every target? **A:** No; target-only linkage belongs under Cabal's
  operating-system condition. The public Pudu module remains present and reports unsupported where
  no presenter exists.
- **Q:** Keep the root test tree as `../../../test` in this package? **A:** No. _Rationale:_ Cabal
  emits an unsafe archive link and refuses to reinstall the compiler. _Accepted:_ a separate root
  test package in the same project, preserving `cabal test all` without copying sources.
- **Q:** Put AudioToolbox types in the Haskell FFI declaration? **A:** No. _Rationale:_ the stable C
  ABI uses fixed-width scalars and bytes only. _Accepted:_ link the target framework only where its
  adapter is compiled.
- **Q:** Keep project initialization private inside the executable entry point? **A:** No.
  _Rationale:_ then filesystem safety can only be tested by spawning a separately located binary,
  and the command dispatcher retains another responsibility. _Accepted:_ one focused library module
  consumed by the thin CLI and its tests.

## iOS host and application modules (#916)

`cbits/pudu_ios_host.m` joins the extra source files. It is embedded by [[Native Toolchain Host Sources]] and is not a C source of the compiler. [[Backend Toolchain App]] joins the exposed modules. Resolved Grill Log: the host is a data input to application builds, so it needs no compiler linkage.

## Method lowering (#551)

Resolved Grill Log: register [[Compiler Lower Method]] with existing
dependencies only.

## Generic lowering (#552)

Resolved Grill Log: register [[Compiler Lower Generic]]; no new dependency.

## Try lowering (#553)

Resolved Grill Log: register [[Compiler Lower Try]]; no new dependency.

## For lowering (#554)

Resolved Grill Log: register [[Compiler Lower For]]; no new dependency.

## Lambda lowering (#555)

Resolved Grill Log: register [[Compiler Lower Lambda]]; no new dependency.

## Arrays (#556)

Resolved Grill Log: register [[Compiler Lower Array]], [[Compiler Lower Call]],
[[Backend Emit Array]], [[Backend Emit Cell]] and [[Backend Runtime Array]]; no
new dependency.

## Sort and slices (#558)

Register Pudu.Compiler.Lower.Sort and Pudu.Compiler.Lower.Slice.

## Text pieces and numbers (#559)

Register Pudu.Backend.Runtime.Text.Number and Pudu.Backend.Runtime.Text.Pieces.

## Conversion (#560)

Register Pudu.Backend.Runtime.Integer.Convert and Pudu.Compiler.Lower.Convert.

## Maps and sets (#561)

Register Pudu.Backend.Emit.Keyed, Pudu.Backend.Runtime.Tree and
Pudu.Compiler.Lower.Keyed.

## Range values (#564)

Register Pudu.Backend.Emit.Range, Pudu.Backend.Runtime.Range and
Pudu.Compiler.Lower.Range.

## Bytes (#565)

Register Pudu.Backend.Emit.Bytes, Pudu.Backend.Runtime.Bytes and
Pudu.Compiler.Lower.Bytes.

## WebView adapters (#833)

macOS compiles the WebKit adapter ([[Pudu Webview macOS Adapter]], [[Pudu Webview macOS View]],
[[Pudu Webview Records]]), links the `WebKit` framework and defines `PUDU_NATIVE_WEBVIEW`. The manual
`webkitgtk` flag, off by default, compiles [[Pudu Webview GTK Adapter]] on Linux against
`webkit2gtk-4.1` and `gtk+-3.0` and defines the same symbol; without it Linux answers
`unsupported`. The manual `webview2` flag compiles [[Pudu Webview Windows Adapter]] on Windows
with the SDK headers supplied through `--extra-include-dirs`. `Pudu.Eval.Webview` joins the library; Ed25519 signing uses the shared `Std.Crypto` builtins.
## Resolved Grill Log for #877 — Native loan wrapper

Register [[Backend Emit Foreign Loan]] in the library module inventory so
compiler and CLI builds use the same C wrapper renderer. [[Foreign Extent]]
provides the common checked extent representation.

## Resolved Grill Log for #877 — Run marshalling

Register [[Foreign Run Storage]] with the interpreter library so the installed compiler uses the same C layout bridge as the test executable.

## Pickers and system touches (#991)

The iOS pick source `cbits/pudu_ios_pick.h` and the Android source `PuduPick.java` are listed with the host sources. The frameworks ContactsUI, Contacts and UniformTypeIdentifiers are linked always.

## System sheets (#994)

The iOS sheet source `cbits/pudu_ios_compose.h` and the Android sources `PuduCompose.java` and `PuduFiles.java` are listed with the host sources. The frameworks StoreKit, EventKit, EventKitUI and MessageUI are linked always.

## Referenced by

The library exposes [[Resolve Canonical]] for the scoped generated-Impl resolver
boundary; it introduces no surface-language dependency.
[[Derive Graph Coherence]] shares the isolated trait evidence matcher for request
ownership and typed overlap admission.
[[Derive Graph]] publishes admitted conditional evidence before ordinary compiler
interfaces and body checking.
[[Derive Capture Inference]] admits ordinary unwritten private contracts once
through resolved transitive dependencies before generic template checking.

[[src/_MOC]] · [[Eval Foreign Resource]] · [[Eval Foreign Result]] · [[Eval Desktop]] ·
[[Pudu Test Cabal Manifest]] · [[Pudu Cabal Project]]

## Bounded device-audio adapter

Register [[Eval Audio Device]] and [[Eval Audio Stream]], distribute [[Pudu Audio Header]] plus
[[Pudu Audio Stream Header]], and compile [[Pudu Audio Adapter]] plus [[Pudu Audio Stream Adapter]]
only on macOS with AudioToolbox. Resolved Grill Log: the public modules exist on every target while
native source and framework linkage remain target-conditional.

Register [[Eval Audio Kernel]] as a portable Haskell module with no new package or native-library
dependency. Resolved Grill Log: acceleration of pure sample arithmetic is cross-platform and must not
be hidden under the macOS adapter condition.

## SQLite native adapter

Compile `cbits/pudu_sqlite.c` beside the libffi bridge. SQLite itself is loaded only on demand, retaining the existing POSIX dynamic-loader dependency and requiring no SQLite development headers.

### Resolved Grill Log
- **Q:** Link every compiler invocation against SQLite? **A:** No; bundle the small ABI adapter and load SQLite only when its driver connects.

## Internal collection kernel integration

[[Runtime Collection Kernels]] owns reusable pure storage construction/enumeration; evaluator adapters supply value projections. The module is registered in the compiler library.

### Resolved Grill Log
- **Q:** Duplicate storage loops in each value adapter? **A:** No; share the internal generic kernel without changing public STD behavior.

## Word-map cardinality kernel

`wordMapPopCount[K](Map[K, UInt64]) -> UInt128` is a pure wired-in reduction consumed by
[[Std BitSet]]. It counts payload bits independently of keys, including zero payloads, and avoids
entry-array materialization. The runtime checks UInt64 kind/range before conversion and reports
E7001 for invalid payloads or receiver, E7003 for wrong arity. Registration covers semantic names,
type signatures, installation, builtin naming and pure dispatch. No IO or FFI capability is required.

Resolved Grill Log: Use an explicit primitive rather than recognize a library function by name,
so shadowing and ordinary calls retain their meaning. Result width is UInt128; an Int-sized host
map cannot contain enough 64-bit words to overflow it. This remains unvalidated.

## Buffer and SwissTable runtime integration

Registers [[Runtime Buffer Kernels]], [[Eval Buffer]], [[Runtime SwissTable Kernels]], and [[Eval SwissTable]]
in `pudu.cabal` library exposed-modules.

### Resolved Grill Log
- **Q:** Rely on dynamic reflection or untyped FFI for low-level memory operations? **A:** No; register explicit Haskell modules with checked boundaries.

## Columnar runtime integration

Registers [[Pudu/Runtime/Column]] and [[Pudu/Eval/Column]] in `pudu.cabal` library exposed-modules for vectorized columnar aggregations and filtering.

### Resolved Grill Log
- **Q:** Implement columnar operations through dynamic interpreted loops? **A:** No; expose compiled native Haskell runtime kernels and evaluator primitives with strict bounds validation.




## TLS and binary compression implementation contract

Registers Pudu.Eval.Compress and pins zlib >=0.7.1 && <0.8. The adapter uses the documented incremental API of zlib 0.7.1.0.

Resolved Grill Log: protocol bytes must remain bytes; verified transport cannot downgrade. Errors remain explicit and resource ownership transfers once. Implementation is code-only; no validation or readiness claim.


## Evaluation lifecycle modules

Register Pudu.Eval.Runtime and Pudu.Eval.Context. Resolved Grill Log: one-shot and persistent evaluation share the same resource owner, with no new package dependency.

## REPL execution adapter

Register Pudu.Repl.Evaluation. Resolved Grill Log: checked entry selection and
compatibility guards live outside the terminal loop and source assembly module.

## Version enforcement and bundle execution

Register Pudu.Version in library exposed-modules for Cabal-derived package versioning. Add temporary >=1.3 && <1.4 dependency to the pudu executable component for isolated bundle module extraction.

### Resolved Grill Log

- **Q:** Hardcode version numbers across tools? **A:** No; derive the language version and constraints directly from Cabal metadata via Pudu.Version.
- **Q:** Reuse a global bundle cache directory across runs? **A:** No; withSystemTempDirectory ensures isolated per-process extraction without collisions or left-behind artifacts.

## Reading numbers from text (#349)

Registers `Pudu.Eval.Builtin.TextNumber` in the library's exposed modules; no new dependency.

## Source digest (#352)

Registers `Pudu.Version.Digest` and adds `template-haskell` (a GHC boot package) to the library so
the digest is computed while the compiler is compiled.

## Native checksums (#343)

Registers `Pudu.Eval.Checksum` in the library's exposed modules; it needs no new dependency.

## Runtime packs (#355)

Registers `Pudu.Cli.RuntimePack`; it uses the already-linked `zlib` and the package HTTP client.

## Alias dependency ordering (#372)

Register [[Type Formation Order]] as a library module. Resolved Grill Log: transparent aliases
are formed in dependency order before record/sum fields, with deterministic cycles left for
existing formation diagnostics; no new package is required.

## Imported constant dependencies (#373)

Register [[Compiler Constants]] for transitive checked dependency selection. Resolved Grill Log:
selection is bounded and cycle-safe, and folds use existing dependency products without new IO.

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

Register Eval.Loop.Kernel for bounded pure scalar/MultiMap loop regions and
Eval.Foreign.Binding for unchanged foreign metadata extracted from Eval.Value.
Resolved Grill Log: both are runtime implementation modules; no dependency or
public Pudu package interface changes.
Register [[Eval Loop Step]] for the kernel's internal unboxed success/refusal
channel. Resolved Grill Log: use only base primitives and existing Eval types,
with no new dependency, production flag, evaluator mode or native toolchain.
Resolved Grill Log: relocate the former MultiMap kernel to its general loop
ownership without adding dependencies or broadening admissible calls.

Register Eval.Call.Argument and Eval.Call.Needs for the pre-existing call helper
extraction included in the complete pending-work delivery.

## Derive resolution hardening

Register Resolve.Reflection and Resolve.Bindings. Resolved Grill Log: pure
import classification and the existing pattern walk require no new dependencies.

Register [[Type Check Reflection]] and [[Type Check Receiver]]. Resolved Grill
Log: typed descriptors and receiver specialization reuse existing checker and
canonical type primitives without introducing dependencies.

## Derive record expansion modules

Register [[Type Check Bound]] for declaration-time application validation.
Register [[Type Formation Builtins]] for the fixed type/carrier inventory.
Resolved Grill Log: ordinary generic definitions and derive members consume the
same canonical parameter-kind inventory without a new package dependency.

Register [[Type Implementation Rules]] and [[Type Trait Proof]] without new
dependencies. Resolved Grill Log: formed heads and bounded proof serve ordinary
checking and derive field publication through one semantic path.
Register [[Type Formation Shells]] for the unchanged pure nominal shell pass.
Register [[Trait Evidence Matching]] for isolated conditional-parameter inference.

Register [[Derive Record Residualizer]], [[Derive Residual State]],
[[Derive Reflection Facts]] and [[Compile Time Limits]] without new dependencies.
Resolved Grill Log: the pure phase kernel is independently testable while graph
publication and field proof remain explicit subsequent consumers.

Register [[Syntax Cache Provenance]] for the checked-product storage boundary.
Resolved Grill Log: validate authored identity before deferred encoding, without
changing the warm-reader format or adding dependencies.

Register [[Type Literal Frontier]], a pure bounded pending-constraint selector;
no dependencies or public Pudu syntax change. Resolved Grill Log: the checker
retains ownership and uses its existing monotone fresh-variable invariant.

Register [[Runtime Series Map]] without dependencies or flags. Resolved Grill Log:
internal persistent numeric compression belongs to a pure storage module; ordinary
compiler/evaluator modes and public library interfaces remain unchanged.

Register [[Derive Field Callbacks]], [[Derive Residual Context]], [[Derive
Expansion Output]], [[Syntax Printer]] and [[Statement Inlining]] without new
dependencies. Resolved Grill Log: callback unrolling and the shared context
split the residualizer below 500 lines; printing and inlining are pure syntax
passes the CLI and the residualizer share.

Register [[Lsp Impl Members]] without new dependencies. Resolved Grill Log: completion and code actions share one unwritten-member computation.

## Native backend modules

Register [[Pudu Core]], [[Compiler Lower]], [[Backend Emit]], [[Backend Runtime]],
[[Backend Toolchain]], [[Diagnostic Arithmetic]] and [[Diagnostic Native]] in the
library's exposed modules; register [[Backend Emit Tests]] and [[Backend Native
Tests]] in the test suite. Resolved Grill Log: the toolchain uses only the
existing `process`, `directory` and `filepath` dependencies; the runtime is
Haskell text, so no data files or extra-library linkage are added; the emitter
imports no frontend or semantic module.

Register [[Resolve State]] for the private pure resolver action and state boundary. Resolved Grill Log: preserve the abstract [[Resolve Context]] facade and existing state/diagnostic ordering without a new dependency.

Register [[Backend Wide Integer Values]] explicitly without new dependencies. Resolved Grill Log:
exact value and minimal-selection properties contribute to the complete suite
and its aggregate failure status. The release gate is unchanged.

Register [[Backend Word128 Kernel]] as the unchanged pure prerequisite.
Resolved Grill Log: this dev-based projection must build independently.
Register [[Backend Word128 Kernel]] explicitly without new dependencies. Resolved Grill Log:
the compiled kernel corpus runs in the complete suite and contributes to its
aggregate failure status. The full release gate remains unchanged.
## Native diagnostic contracts (#486)

Resolved Grill Log: Register Pudu.Diagnostic.Native with existing dependencies, without adding CLI integration.
## Native Core contracts (#486)

Resolved Grill Log: Register Pudu.Core with existing dependencies; this data-contract partition adds no native command.
## Native function hardening (#488)

Register [[Backend Emit State]], [[Backend Emit Support]], [[Compiler Lower Body]], [[Compiler Lower State]], [[Compiler Lower Signature]], and [[Diagnostic Evaluation]] without new dependencies. Register the native function-program test corpus. Resolved Grill Log: these pure boundaries keep files reviewable and share the existing runtime diagnostic text; no dependency or toolchain policy changes.

## Native control flow (#489)

Register the loop-control lowering helper and native control-flow property/corpus modules through explicit module lists and the existing test aggregator. Resolved Grill Log: no new dependency or source discovery; focused and full suites execute the same control-flow evidence.


## Solved native type inputs (#491)

Register Pudu.Compiler.Lower.Types explicitly beside the existing native lowering modules. Use existing type and containers dependencies; no backend dependency on semantic modules is introduced.

Resolved Grill Log: consume canonical settled checker facts; preserve structural Never, print carrier refusals and existing runtime representations. Rejected: re-inference, display-name ABI selection, offset-only identity or silent fallback.


## Explicit scalar runtime refusals (#494)

Register Pudu.Compiler.Lower.Scalar explicitly with existing dependencies; no implicit module discovery or new package.

Resolved Grill Log: reproduce actual interpreter dispatch, canonical settled kinds, operand order and diagnostic spans; never classify print Result as unit or implement invalid operations as integer arithmetic. No syntax/inference change.

## Platform Int operators (#495)

Register Backend.Runtime.Integer with existing dependencies. Register the native integer-program corpus in the test manifest; no new package.

Resolved Grill Log: use defined unsigned bit patterns, validate counts before shifts, and prove signed arithmetic bounds before evaluation. The actual interpreter determines results, effect order and exact diagnostic vocabulary. No syntax or type-inference change.

## Exact integer carrier integration (#498)

Register Runtime.Integer.Value, Runtime.Integer.Arithmetic and
Runtime.Integer.Bits explicitly using existing dependencies. Their Text-only
catalogues introduce no extra native library or packaged data-file lookup.

Resolved Grill Log: implement [[Exact Native Integer Carriers]] without changing the oracle. Preserve positive boundary values, exact diagnostic provenance, Never transfers, and warning-free helper selection. The internal carrier is not a public type-layout promise; full native coverage remains open.

## Pure frame lowering (#499)

Register Core.Frame, Compiler.Frame, Compiler.Frame.State and Compiler.Frame.Body
using existing dependencies. Resolved Grill Log: this pure compiler partition
does not allocate runtime frames or change the native calling convention yet.

Register Backend.Emit.Frame.Value and Backend.Emit.Frame.Body with existing
dependencies. Resolved Grill Log: generation returns typed faults and requires
no allocator; generated bodies suspend through steps instead of recursive calls.

## Portable wide-word prerequisite

Register [[Backend Word128 Kernel]] with existing Text dependency; no runtime selection or ABI change yet.
Resolved Grill Log: actual strict C11 execution must validate the prerequisite without claiming typed emission admission.

## Exact wide values (#502)

Register [[Backend Wide Integer Values]] using Text only.
Resolved Grill Log: helper-selection and exact-sign checks must execute without admitting source types early.

## Typed wide operation registration (#503)

Register [[Backend Wide Operations]] using Text only, without selecting it for ordinary production emission before integration.
Resolved Grill Log: execute independent mathematical/refusal and minimal-closure evidence; source admission remains a later obligation.

## Wide runtime integration (#504)

Register [[Backend Wide Integer Display]] with existing Text dependency.
Resolved Grill Log: actual production runtime selection/output/failure evidence must execute before wide-frame/source admission.

## Floating natural prerequisite (#508)

Register [[Native Floating Natural Kernel]] and [[Native Floating Natural Tests]]
as appropriate to production/test components, using existing dependencies.
Resolved Grill Log: execute exact C11 helper evidence without admitting Float
source, changing the active runtime ABI or adding a native dependency.

## Third-party notice metadata (#509)

Declare [[Native Floating Notices]] alongside LICENSE through license-files.
Preserve the project license; source archives retain the complete upstream
attribution/terms. Resolved Grill Log: notice delivery precedes the adapted
formatter partition and adds no native dependency or source admission.

## Exact binary64 formatting (#509)

Register [[Native Binary64 Formatter]] and [[Native Binary64 Formatter Tests]]
in the appropriate production/test components with existing dependencies.
Resolved Grill Log: preserve the project license and upstream attribution,
without source admission, runtime file lookup or a new native dependency.

## Floating values (#510)

Register [[Native Floating Values]] and [[Native Floating Value Tests]] in their
production/test components using existing dependencies. Resolved Grill Log:
raw-bit arithmetic evidence precedes source admission; runtime selection and
ABI revision remain unchanged in this prerequisite.

## Floating runtime selection (#511)

Register [[Native Floating Runtime]], [[Native Runtime Dependencies]] and
[[Native Floating Runtime Tests]] in the appropriate components with existing
dependencies. Resolved Grill Log: execute actual catalogue/output evidence
without changing source admission or the represented runtime ABI.

## Text runtime module (#515)

Register Pudu.Backend.Runtime.Text in exposed-modules beside the other runtime catalogues; no new dependency.

## Text method modules (#516)

Register Pudu.Compiler.Lower.Text and Pudu.Backend.Runtime.Text.Methods in exposed-modules; no new dependency.

## Case module (#517)

Register Pudu.Backend.Runtime.Text.Case in exposed-modules.

## Char runtime (#518)

Register Pudu.Backend.Runtime.Char in exposed-modules.

## Tuple modules (#521)

Register Pudu.Backend.Emit.Aggregate, Pudu.Backend.Runtime.Aggregate and
Pudu.Compiler.Lower.Tuple in exposed-modules.

Register Pudu.Compiler.Lower.Record in exposed-modules (#521).

## Shared pattern binding enumeration

Resolved Grill Log: register [[Syntax Pattern Bindings]] without a new package
dependency; resolution and typing share syntax enumeration only.

## Folded constant projection (#543)

Resolved Grill Log: register [[Compiler Lower Constant]] using existing
compiler, evaluator-value, text and containers modules, with no new dependency.

## Shared reference lowering (#544)

Resolved Grill Log: register [[Compiler Lower Reference]] using existing
compiler/type/Core dependencies. No C runtime module or ABI change.

## Output Results (#566)

Resolved Grill Log: Register Pudu.Backend.Runtime.Output with the existing dependencies. See [[Native Output Results]].

## Missing inherited descriptor context (#566)

Resolved Grill Log: Register Pudu.Backend.Runtime.Process using existing dependencies.

## First-class output builtins (#569)

Resolved Grill Log: Register Pudu.Compiler.Lower.Intrinsic using the existing dependencies.

## Stopping builtins (#633)

Resolved Grill Log: Register Pudu.Compiler.Lower.Stop using the existing dependencies.

## Default parameters (#638)

Resolved Grill Log: Register Pudu.Compiler.Lower.Default using the existing dependencies.

## Method values (#644)

Resolved Grill Log: Register Pudu.Compiler.Lower.MethodValue using the existing dependencies.

## Place assignment (#649)

Resolved Grill Log: Register Pudu.Compiler.Lower.Place using the existing dependencies.

## Mutable loans (#651)

Resolved Grill Log: Register Pudu.Compiler.Lower.Loan using the existing dependencies.
## Capsule support (#722)

Ship `lib/Ark/Physics/*.pudu` for [[Ark Capsule Support]].
Resolved Grill Log: verify the executable behavior and shipping before delivery.
## Swept movement distribution (#720)

Ship `lib/Ark/Physics/*.pudu` for [[Ark Swept Motion]].
Resolved Grill Log: verify the module in the actual source archive.
## Capsule cast distribution (#716)

Ship `lib/Ark/Math/*.pudu` and `lib/Ark/Physics/*.pudu` for [[Ark Segment Box Distance]] and
[[Ark Capsule Box Cast]]. Resolved Grill Log: verify both nested modules in the actual archive.
## Capsule movement distribution (#714)

Include `lib/Ark/Physics/*.pudu` as shipped library data for [[Ark Character Movement]].
Resolved Grill Log: validate the actual source archive; passing from a checkout alone cannot
prove an installed client can resolve this nested module.

Register [[Eval Binary]] without a new dependency. Resolved Grill Log: native wire functions are tested directly before public builtin/facade integration.

## Qualified concrete methods (#763)

Register Type Check Qualified as a shared semantic boundary without adding dependencies.

Resolved Grill Log: known concrete identity, lexical admission, module-export priority and provider ambiguity must agree for called and retained methods. See [[Qualified Record Method Delivery]].

## Named sum publication (#761)

Register [[Eval Record Construction]] using existing containers/text dependencies.

Resolved Grill Log: carry checked owner and field order through syntax; preserve authored effects, diagnostics and cache identity. See [[Named Sum Publication]].

## Imported variant candidates (#775)

Register Resolve Ambiguity using existing dependencies only. Candidate policy is pure invocation-local resolver behavior; no new runtime or package surface is introduced.

Resolved Grill Log: preserve complete declaring-owner ambiguity at uses across imports, lexical shadows and generated syntax. See [[Imported Variant Delivery]].

## Imported providers (#734)

Register Type.Check.Method.Binding with existing dependencies only; formed method registration is internal checker behavior.

Resolved Grill Log: binding identity and admitted source spellings determine provider selection and help; registration order and schemes do not. See [[Imported Provider Delivery]].

Register [[Runtime Implementation Head]] and [[Eval Type Witness]] with existing
base/containers/text dependencies only. Resolved Grill Log: the head metadata
depends on syntax, Value depends on it, and the witness evaluator depends on Value;
no recursive module or new native dependency.

## BigInt (#800)

Resolved Grill Log: Register Pudu.Backend.Runtime.Integer.Big.Value and .Operations using the existing dependencies.

## Decimal (#802)

Resolved Grill Log: Register the Decimal runtime modules and Pudu.Compiler.Lower.Decimal using the existing dependencies.

## Nested view modules (#527)

Ship lib/Std/MdSpan/*.pudu and lib/Std/StringView/*.pudu in source and binary
distributions, including [[Std MdSpan Layout]] and [[Std StringView Search]].
Resolved Grill Log: checkout-only resolution is insufficient; verify the
source archive contains each nested module. No package dependency is added.

Ship lib/Std/Iter/*.pudu for [[Std Iter Views]]. Resolved Grill Log: optional adapter imports must work from the installed archive.

## Desktop window controls (#833)

Resolved Grill Log: register the macOS window translation unit alongside the adapter, view and
native units, conditional on macOS, without changing other platform linkage.

Resolved Grill Log (#833): register GTK window and interaction units under the existing Linux webkitgtk condition, with no new package dependency.

Resolved Grill Log: require WebKitGTK API 2.40 or newer for authenticated script-message replies; the package remains the existing webkit2gtk-4.1 SDK.

Resolved Grill Log: register GTK Context for explicit storage isolation and named sharing using the existing SDK.

Resolved Grill Log: register Windows window geometry under the existing Windows webview2 condition.

Resolved Grill Log: register the extracted Windows environment and request units under the same
webview2 condition, preserving existing libraries and public entry points.

Resolved Grill Log: register portable policy JSON and Windows policy under webview2 with the existing native libraries.

Resolved Grill Log: ship the portable policy JSON header in source distributions, alongside existing native headers.

Resolved Grill Log: ship the Windows SDK wrapper, enable Microsoft extensions for the bundled Windows Clang compiler, and depend on system-cxx-std-lib ==1.0 for runtime selection. Include uuid among native Windows system libraries; do not assume stdc++ with a libc++ toolchain.

Resolved Grill Log: the `webview2` flag compiles `cbits/pudu_webview_win_profile.cpp`; store
digests use the already linked certificate library, so no library is added.

Resolved Grill Log: the `webview2` stanza compiles [[Pudu Webview Windows Control]] beside the
window unit; it needs no library the stanza did not already link.

## Native byte views (#827)

Register Pudu.Backend.Emit.Frame.TextView with the existing library dependencies; no new package or runtime ABI. See [[Native Text Views]].

## Indexed stores (#840)

Register Pudu.Compiler.Lower.Store, Pudu.Compiler.Lower.MultiMap and Pudu.Backend.Runtime.Hash. Resolved Grill Log: no new dependency.

## Desktop OS integration units (#833)

Register `cbits/pudu_webview_macos_os.m` under `os(osx)`, `cbits/pudu_webview_gtk_os.c` under `flag(webkitgtk)`, and `cbits/pudu_webview_win_os.cpp` under `os(windows) && flag(webview2)`. `cbits/pudu_webview_win_cookieless.cpp` is compiled under `os(windows) && flag(webview2)` as well, and `winhttp` joins the extra libraries for it ([[Pudu Webview Windows Cookieless]]). Resolved Grill Log: each platform OS unit reuses existing platform frameworks (`Cocoa`, `UserNotifications`, `LocalAuthentication`, `WebKitGTK`/`GTK3`, `Win32`/`DWM`/`Shell32`) and adds no new Haskell package dependency. `LocalAuthentication` joins the macOS frameworks for the verification record ([[Std Desktop Auth]]); on Windows the Hello prompt needs `runtimeobject` only where the SDK verifier headers are present.

## CLI Banner (#833)

Register [[Pudu CLI Banner]] (`Pudu.Cli.Banner`) in the library `exposed-modules` list using existing `text` dependency; no new package dependency.
## Host services and type abstractions (#846)

Register Pudu.Backend.Runtime.Host and its Concurrent, File, Handle, Lanes,
Math, Process, Scope and State parts in exposed-modules, after the kernel
families. Register Pudu.Compiler.Lower.Dynamic, Concurrent, Scope,
FunctionBody and the Kernel Host, Lanes and Shape parts beside their existing
families.

Resolved Grill Log: the host runtime is one more self-contained family after
the codecs; the compiler modules stay compiler-owned. Generated programs link
`-lm` and `-pthread` through [[Native Toolchain]]; the Haskell package gains no
dependency.

## Native host sources (#856)

Register [[Native Toolchain Host Sources]], keep its embedded inputs in the source distribution, and use the existing temporary directory package for private staging.

## Native desktop (#856)

Resolved Grill Log: Register [[Native Host Desktop]] alongside the native host runtime.

## Native audio (#857)

Resolved Grill Log: Register [[Native Host Audio]] and ship the embedded AudioToolbox sources in the source distribution.

## Foreign handles (#853)

Register [[Backend Emit Foreign Handle]] and [[Core Text Operations]] using existing dependencies.

## Shared native runner (#878)

Register [[Backend Toolchain Process]] with the existing toolchain
dependencies. Resolved Grill Log: the process runner needs no new package.

## Embedded native entry (#878)

Register [[Backend Emit Entry]] with existing dependencies. Resolved Grill
Log: the emitter uses the existing text and containers packages.

## Native target policy (#878)

Register [[Backend Native Target]]. Resolved Grill Log: the policy needs
only the existing text and containers dependencies.

## Apple SDK archive builder (#878)

Register [[Backend Toolchain Library]]. Resolved Grill Log: staging and
invocation use existing toolchain dependencies.

## Export emission (#899)

Register [[Backend Emit Export]] with existing dependencies.

## iOS layout header (#919)

Resolved Grill Log: include `cbits/pudu_ios_layout.h` in the source distribution because the host embedding reads it at compiler build time. See [[iOS Host Layout]].

`cbits/pudu_ios_theme.h` is added to `extra-source-files` beside `cbits/pudu_ios_layout.h`, for the same reason: the host embedding reads it at compiler build time. See [[iOS Host Theme]].

`cbits/pudu_ios_events.h`, `cbits/pudu_ios_controls.h` and `cbits/pudu_ios_list.h` are added to `extra-source-files` beside the layout and theme headers, for the same reason: the host embedding reads them at compiler build time. See [[iOS Host Events]], [[iOS Host Controls]] and [[iOS Host List]].

`cbits/pudu_ios_material.h` is added to `extra-source-files` in the same list, for the same reason. See [[iOS Host Material]].

## iOS capability headers (#930)

The six capability headers `cbits/pudu_ios_gesture.h`, `cbits/pudu_ios_feedback.h`, `cbits/pudu_ios_access.h`, `cbits/pudu_ios_scene.h`, `cbits/pudu_ios_motion.h` and `cbits/pudu_ios_capability_test.h` join the iOS host sources. They are data inputs embedded by [[Native Toolchain Host Sources]] and staged beside the host translation unit, so they need no Cabal component of their own. The four `lib/Std/Mobile/*.pudu` modules [[Std Mobile Gesture]], [[Std Mobile Scene]], [[Std Mobile Access]] and [[Std Mobile Feedback]] ship with the other mobile modules.

The node header `cbits/pudu_ios_nodes.h` ([[pudu_ios_nodes.h]]) is listed in `extra-source-files` after the motion header and before the navigation header, for the same reason: the host embedding reads it at compiler build time. It is staged between `pudu_ios_motion.h` and `pudu_ios_navigation.h`.

The navigation header `cbits/pudu_ios_navigation.h` ([[pudu_ios_navigation.h]]) is listed in `extra-source-files` beside the other iOS headers, for the same reason: the host embedding reads it at compiler build time. It is staged between `pudu_ios_nodes.h` and `pudu_ios_refresh.h`.

The refresh header `cbits/pudu_ios_refresh.h` ([[pudu_ios_refresh.h]]) is listed in `extra-source-files` after the navigation header, for the same reason. It is staged between `pudu_ios_navigation.h` and `pudu_ios_capability_test.h`.

The network header `cbits/pudu_ios_fetch.h` ([[pudu_ios_fetch.h]]) is listed in `extra-source-files` after the refresh header, for the same reason. It is staged between `pudu_ios_refresh.h` and `pudu_ios_capability_test.h`.

The reader header cbits/pudu_ios_stream.h ([[iOS Host Stream]]) joins the staged iOS host headers with the six capability headers.

## Mobile TLS verification (#935)

Register [[Native Mobile TLS Trust]] with existing dependencies.

## Checked foreign callbacks (#876)

Register [[Foreign Callback Signature]] alongside [[Foreign Crossing]].
Resolved Grill Log: declaration validation uses the existing source, text,
containers, and literal decoders.

## Foreign callback store (#876)

Register [[Foreign Callback Store]]. Resolved Grill Log: reuse the existing
STM and containers packages for per-run ownership.

## Interpreter callback values (#876)

Register [[Eval Foreign Callback]] against the existing evaluator and callback
store. Resolved Grill Log: no added package dependency.

## libffi callback adapter (#876)

Compile [[Pudu FFI Callback Bridge]], ship [[Pudu Private FFI ABI]], and
register [[Foreign Callback Native Adapter]].
Resolved Grill Log: use the same installed libffi library as outbound calls.

## C11 callbacks (#876)

Register [[Native Host Callbacks]]. Resolved Grill Log: reuse the native
runtime's pthread gate, frame ABI and diagnostic boundary.

## Resolved Grill Log for the portable loader

Package the portable loader header so source distributions can compile the bridge and embed the native loader.

## Physical slot allocation (#821)

Register [[Backend Frame Slots]] and [[Backend Frame Slot References]] with
existing dependencies. Resolved Grill Log: keep traversal and allocation
separate while sharing one exhaustive reference projection.

## Device facts (#983)

The extra-source-files list adds `cbits/pudu_ios_device.h` ([[pudu-ios-device]]) and `android/org/pudu/PuduDevice.java` ([[PuduDevice]]), so source distributions carry both. Resolved Grill Log: no added package dependency; the Network framework is a system framework.

## Location (#986)

The extra-source-files list adds `cbits/pudu_ios_location.h` ([[pudu-ios-location]]) and `android/org/pudu/PuduLocation.java` ([[PuduLocation]]), so source distributions carry both. Resolved Grill Log: no added package dependency; CoreLocation is a system framework, linked only when a location permission kind is declared.

## Service sources (#989)

The package lists the new service sources with the existing host sources: `pudu_ios_media.h`, `pudu_android_services.h`, and the Java sources `PuduNotify.java` and `PuduMedia.java`, with the other service sources of [[Native Toolchain Host Sources]].
## Cross-layout comparison helpers (#956)

Resolved Grill Log: register the native comparison emitter with the library
so packaged builds include the same dependency closure.

## Selected invocation arguments (#956)

Resolved Grill Log: register [[Compiler Lower Arguments]] as an internal compiler module.

## Traversal callback lowering

Resolved Grill Log: register [[Compiler Lower Array Loop]] as an
internal compiler module. Its boundary is the held receiver and
the evaluated traversal operands.
