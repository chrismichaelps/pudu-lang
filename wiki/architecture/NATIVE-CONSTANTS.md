---
type: architecture
status: IMPLEMENTED
tags: [architecture, backend, constants]
aliases: [Native Folded Constants]
---
# Native Folded Constants

A module constant is the value the compiler already folded with effects denied.
When folding published a portable product, native lowering consumes that
immutable product from CompileResult. When folding leaves no product, such as
for a table of functions, lowering compiles the written initializer in the
constant's own module at the use. It never evaluates an initializer at
runtime, repeats a comptime call, or reads source spelling to reconstruct an
answer. [[Native Emission Coverage]] remains the full completion contract.

## Data and name boundary

NativeModule carries each module's compileFolded map beside its checked syntax
and solved facts. ModuleScope records every declared constant, with its frozen
value when available and its written initializer otherwise. A declared
constant lacking a portable product is lowered from that initializer in its
declaring module when reached, never in the reader's local scope.

Locals resolve first. A module's own constant or a selectively imported one
resolves unqualified; aliases and module qualifiers resolve only constants
actually declared by the selected module. An import never re-exports another
module's constant implicitly. Function and variant dispatch retain their
existing order after constant lookup has declined the name.

## Representation boundary

[[Compiler Lower Constant]] projects the thawed plain data against the settled
Core type at the complete reference span. Boxed products are built once and
kept; see Kept constants below. Existing Core carriers preserve integer kind and exact magnitude, raw Float32/Float64 bits, text, Char, Bool,
unit, tuples, declaration-ordered records and sum tags with ordered payloads,
arrays, maps, sets and range values.
Canonical checked types choose aggregate identity and layout; a display name
never selects another module's representation. Owned values use the ordinary
frame/refcount paths, including repeated reads and transfers.

BigInt, Decimal and bytes use their existing literal carriers. Frozen
collections project each nested value at its checked type (#808); map/set
construction starts from stored ascending entries and preserves their held
representatives. Range endpoint presence and inclusivity remain explicit.
No native runtime ABI change is required for these carriers. Buckets project
through their indexed-store carrier; a callable constant whose folding left
no product lowers its initializer, so a table of functions is native too.
Resources that cannot be written as an effect-free initializer remain
refusals at their use.

Resolved Grill Log (#808): a malformed nested element or unrepresentable
range endpoint refuses at the constant use. No initializer is rerun and no
runtime resource or closure is manufactured from frozen display data.
[[Native Frozen Collection Delivery]] owns the continuation and evidence.

## Kept constants (#999)

Boxed folded products (array, map, set, store, tuple, record, sum) are no
longer projected into Core at every read. [[Compiler Lower Constant]] wraps
each one as `CoreConstant name initial`, where `name` is
`<owner module>.<constant> : <type>`. The initializer is the folded product
that the compiler already produced; the kept build projects that value and
does not re-evaluate the initializer. Scalars and text are still written
where read.

The first read builds the value and keeps it in a file-scope cell from the
`emitConstants` registry; every later read of the same name takes the hit
path and reads that cell. The cell holds one reference for the whole run, so
a kept value is never handed out as an owned copy, and any in-place update
copies it first. In a program built for parallel threads (see [[Native Share Counts]]) two
threads may compute the same kept value at once; the first to finish publishes
it with `PUDU_KEEP` and the other keeps its own equal copy. In every other
program threads take turns through the run gate, so each cell is written once
and never raced. Interpreter semantics are unchanged.

Measured evidence: parsing a typical browser request head natively
(`Std.Http.Message.parseRequest`) went from 21.6 µs to 8.8 µs, because
`isToken`, `parseRequestLine` and `Std.Http.methodFrom` no longer rebuild
their punctuation, version and method tables on each call. The parity test
"a kept aggregate constant is the same value at every read, and updates copy
it" in `test/Pudu/Backend/ModulePrograms.hs` covers the same-value and copy
rules, and an address and undefined-behavior sanitizer run was clean.

Resolved Grill Log (#999): **Q:** Why build a boxed constant once instead of
projecting it per read? **A:** Per-read projection rebuilt every aggregate
table on each call. The kept build reuses the already folded value, so no
initializer runs at runtime. _Rejected:_ re-evaluating the initializer
behind a cache, which would repeat compile-time work the folding already
settled.

Each kept cell holds its reference until the program ends. The first keep registers `pudu_constants_release` with `atexit` once, through `pudu_constants_arrange`, and that function releases every built cell by its type, so a kept value is never counted as memory the program lost and the allocation-balance tests stay exact. `emitConstants` records each cell's name and type, and `FrameConstantReady` carries the constant's type, so whichever read registers a cell first records the type its release needs. `constantRelease` in `Backend/Emit/Frame.hs` is rendered after the aggregate helpers because it calls their drop helpers. The full property suite passes 903 of 903.

## Validation

Use real compiled products, including imported constants, aliases, prior
constants and comptime calls. Compare tree and compiled interpreters with
native output, status and diagnostics. Lock hand-written answers for wide
integers, floating bits/-zero/NaN, text and nested aggregate constants. Cover
same-spelling constants and types in separate modules, transitive imports,
missing folded products and unsupported constant kinds. Compile-time errors
remain compile-time errors. Run Clang, GCC, sanitizers, counted allocation
cleanup and full repository gates.

## Resolved Grill Log

- Re-running an initializer is rejected: the compiler already owns folding,
  effect denial and compile-time diagnostics.
- Name spelling alone cannot select a constant's type or aggregate layout;
  use exact solved expression facts and canonical shapes.
- Pure single-module lowering cannot fabricate compiler products. Provide a
  folded-aware entry for CompileResult consumers, and lower the written
  initializer only when folding supplied no product.
- A frozen value owns no external handle or captured environment; do not
  manufacture a runtime resource or function from its printed form.

## Initializer fallback (#846)

Folding admits no effect, so a constant without a portable product still has
one answer. Lowering compiles that initializer where the constant is read: in
its declaring module, with the reader's lexical scopes, loops and loans
cleared, then restores the reader's context. A callable constant such as
`const STEPS: Array[fn(Int) -> Int] = [...]` therefore runs natively, as does a
table built by a comptime call. The lowered expression keeps the use's source
provenance, and a refused initializer refuses at the use.

Resolved Grill Log: compiling the initializer is not evaluating it at
runtime; each read answers the one folded evaluation because folding denied
effects. The reader's locals never leak into the initializer. A supplied
product is still preferred, and a malformed supplied product refuses rather
than falling back silently.

## Referenced by

[[Native Emission Coverage]] · [[Compiler Lower Constant]]

## Delivery evidence (#543)

All 20 clean repository gates pass, including actual optimized compilation of
339 production modules, 143 test modules and 712 named test groups. Focused
Clang, GCC 15, ASan/UBSan and both interpreter-mode comparisons pass; 71 counted
programs release every allocation. A real CLI native build of imported
constants and same-spelling aggregate types matches both interpreters exactly.
Unsupported folded families above remain explicit full-emission obligations.
