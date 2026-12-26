---
type: architecture
semantic_version: "2.0.1-draft"
status: NORMATIVE_DRAFT
tags: [architecture, semantics]
aliases: [Semantic System, Pudu Semantics]
---

# Pudu Semantic System

This page defines the normative semantic model of [[Pudu Language]]. [[grammar/pudu]] defines surface syntax; this page defines meaning. Implementation behavior that disagrees with this page is a compiler defect unless a superseding ADR changes the semantic version.

## Semantic Purpose

Pudu programs should be locally readable, memory-safe in safe code, deterministic absent explicit concurrency/IO, and predictable about evaluation order, failure, cleanup, numeric behavior, and cancellation.

## Semantic Layers

1. **Elaboration:** surface sugar becomes a smaller untyped core while preserving source provenance.
2. **Resolution:** names bind to stable declaration and local symbol identities.
3. **Typing:** expressions receive types and typed failure obligations.
4. **Ownership:** moves, borrows, initialization, and destruction are proven valid.
5. **Lowering:** checked programs become [[Core IR]] with explicit control and cleanup.
6. **Evaluation:** interpreter and native backend implement the same Core IR observations.

No layer may repair an invalid state that an earlier layer was obligated to reject.

## Judgement Notation

- `Σ` — global module/type/trait environment.
- `Γ` — lexical value environment mapping symbols to types, mutability, and initialization.
- `Ω` — ownership state mapping places to `Available`, `Moved`, `Shared(n)`, or `Exclusive`.
- `Φ` — possible recoverable failure type of the current function.
- `κ` — async/cancellation capability (`Sync` or `Async`).
- `e ⇝ e'` — one dynamic evaluation step.
- `v` — a fully evaluated value.
- `p` — an assignable place.

Primary static judgement:

```text
Σ ; Γ ; Ω ; Φ ; κ ⊢ e : T ▷ Ω' ! E
```

Meaning: under environments `Σ`, `Γ`, and ownership state `Ω`, expression `e` has type `T`, leaves ownership state `Ω'`, and may propagate recoverable failures `E`, within capability `κ`.

Supporting judgements:

```text
Σ ⊢ T well-formed
Σ ; Γ ⊢ pattern : T ⇒ Γ_bindings
Σ ⊢ impl coherent
Σ ; Γ ; Ω ⊢ p readable | writable | movable
Σ ⊢ match_arms exhaustive for T
```

## Binding and Scope Rules

- Lexical scope begins after a successful binding declaration and ends at its containing block.
- A declaration cannot read itself during initialization unless it is a function declaration admitted for recursion.
- Shadowing is permitted for immutable locals only when the previous binding is not borrowed; shadowing a `var`, parameter, import, or type name is a lint error initially and may become a hard error for public code.
- `let x = e` evaluates `e` before binding immutable `x`.
- `var x = e` evaluates `e`, binds initialized mutable `x`, and makes `x` a writable place.
- `const x = e` uses the compile-time evaluator and substitutes an immutable typed value.
- Every read requires definite initialization on all incoming control-flow paths.

## Name Resolution Rules

- Resolution is lexical, deterministic, and independent of import order.
- Local value names shadow module declarations; type and value namespaces are distinct; variants live in their type namespace but can be imported explicitly.
- A value expression must resolve to a value binding. Type-namespace fallback exists only while
  resolving a constructor or qualified member path; a bare or called type name reports `E2010`
  before typing, and a non-variant member through a type reports `E3034` during typing.
- A module qualifier names a namespace and has no runtime value. Bare value use reports E2010; selected exported values and ordinary lexical shadows retain their value identity.
- Imports never re-export implicitly.
- A module can export a type alias. Qualified constructor lookup still requires
  a constructor export from the named module. A missing export reports
  `E3033`, including when the module exports only types.
- Ambiguous unqualified references are errors with related spans for every candidate.
- Trait method lookup considers inherent methods first, then in-scope traits; multiple applicable trait methods require qualification.
- A trait's method for a built-in type answers under a built-in method name as under any other name, and only where that trait is in scope. Where it is in scope, its method is the one called and the one read as a value, also on a literal (`(-7).abs()`), with the result type the trait declares. The checker writes the trait into the member's name, and every engine follows that name. Where the trait is not in scope, a plain built-in name is the built-in method, so a declaration in one module never changes what another module or the standard library computes. `toText` is the exception: a type says how it is shown by implementing it. A tuple's part names (`first`, `second`) are fields and come before any method (#1409).
- Cyclic module imports are allowed only for declaration signatures. Module-scope values are compile-time constants, so initialization cycles and module-load execution do not exist.

## Type Formation and Equality

- Nominal types are equal only by declaration identity and equal type arguments.
- Structural equality applies to tuples, functions, and internal anonymous record patterns, not named record declarations.
- A tuple's parts may be read by name: `first` is its first member and `second` its second, for a tuple long enough to hold them. A part is a read and not a place, so assigning to one is refused, and a name the tuple does not have is a missing member. An array has no `second`, because its length is not part of its type. `at(i)`, `first()` and `last()` answer `Option` of the element: `at(i)` is `Some` exactly when `0 <= i < length`, `first()` is `at(0)`, `last()` is `at(length - 1)`, and both are `None` exactly on an empty array (#1408).
- Type aliases expand transparently and cannot be recursive without passing through a nominal data constructor.
- Function types normalize to parameter types, success type, recoverable error type, and async capability. Surface `Result[T, E]` supplies success `T` and failure `E`; absent `Result`, failure is `Never`. Surface `async fn` supplies `Async`, while ordinary `fn` supplies `Sync`.
- `Never` is a subtype of every type solely for unreachable control-flow joins.
- `&mut T` may reborrow temporarily as `&T`; general subtyping and implicit variance are not in v1.
- Generic instantiation substitutes monotypes satisfying every declared trait constraint.

## Inference Boundary

- Literals, local bindings, synchronous private return types, and synchronous private unannotated parameters may participate in bidirectional local inference.
- Exported and asynchronous signatures are fully annotated and checked without inspecting callers. Async annotations form the success/failure channels of every cold `Task` independently of declaration order.
- Inference never chooses an implicit lossy numeric conversion, trait implementation among overlapping candidates, or failure conversion lacking a unique `From` implementation.
- Generalization occurs only for syntactic values at immutable `let` bindings; mutable bindings remain monomorphic to avoid unsound value restriction interactions.
- Unresolved type variables at a public or statement boundary produce a diagnostic rather than defaulting, except an unsuffixed integer-literal variable defaults to `Int` when the value fits. Context may instead select any compiler-wired integer type; a suffix fixes that selection before context unification.
- A function literal's unwritten parameter types come from the function it is passed to. A member read on a value whose type never settles is the warning `W3008` at the end of the module, not reported when the module already has an error, and `join` on an array whose elements are neither `Str` nor `dynamic` is `E3121`. A `dynamic` element may hold text, which only the running program knows, so there the checker accepts and `join` stops with `E7001` at run time when a member does not hold text. Every other element type is `E3121` at check time, a type parameter and an empty array of a known non-text type included.

## Expression Evaluation Order

- Evaluation is strict and left-to-right.
- In `f(a, b)`, evaluate `f`, then `a`, then `b`, then call.
- Record and collection elements evaluate in source order. A record value holds its fields in declaration order, so the order a literal writes them in changes when each runs but never equality or rendering.
- A set literal evaluates every written member in source order, then constructs the existing ordered `Set` value. Duplicate members collapse only after their expressions have run, so duplication never removes an effect or changes failure order. Iteration and rendering remain key-ordered.
- Set membership evaluates its candidate before its Set operand and performs one lookup in the ordered Set. It neither iterates user code nor defines a general collection protocol.
- Boolean `&&` and `||` short-circuit.
- A block evaluates statements sequentially and yields its final expression. A resultless block whose final statement directly transfers control with `return`, `break`, or `continue` has type `Never`; every other resultless block yields unit.
- Assignment evaluates the target place once — its root and every index key — then the right side, then stores. A place is a `var` binding, a `mut` field of a place, an element of an array place, or `*r` for an exclusive reference. A `&mut` argument lends a place for the length of its call: the callee is given the value, and on every exit — its last expression, `return`, or `?` — each `&mut` parameter's final value is stored back into the place it was lent from. Because an exclusive reference can only be a parameter and loans to one call cannot overlap, nothing observes the place during the call, and this is exactly writing through it. See [[ADR-0022-lending-a-place]].
- Compound assignment `place op= value` (`+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`, `&+=`, `&-=`, `&*=`, `+|=`, `-|=`, `*|=`) means `place = place op value`. Each index of the place is evaluated once, before the value, and the operation, its overflow checks and its type errors are those of the written-out form. A failure of the operation is reported from the operator through the value. The whole has type `()` and no value. `++` and `--` are not operators.
- Pattern guards evaluate only after structural pattern success.
- A range has a finite extent only when both ends are present. `length()` on `a..`, `..b`, or `..`
  reports `E7004`; `isBounded()` exposes that boundary, `isEmpty()` is false when the extent is
  unknown, and `contains(value)` remains defined because an absent end removes a restriction. A
  sequence pattern applies to an array, while a tuple is taken apart by a tuple pattern. See
  [[ADR-0023-bounded-range-extent]].
- Optimizations must preserve all observable ordering: IO, mutation, panic, failure propagation, destruction, and cancellation points.

## Control-Flow Typing

- `if` conditions have `Bool`. With `else`, reachable branch values unify to one result type. Without `else`, the expression has unit type: evaluate the condition once, run the taken block completely when true, discard only its normal result, and yield unit on either normal path. Return/break/continue unwinds, diagnostics, effects, and existing scope cleanup are preserved. Expected types, including dynamic expectations nested in aggregates, apply to unit rather than widening the discarded branch result. [[ADR-0025-if-without-else-unit-results]] records this conformance correction.
- A dropped value is one that nothing reads. The value of a statement, of a loop body, and of an `if` without `else` is dropped. An `if` with `else`, an `if let`, a `match`, or a block in statement position drops each of its branches, so the branches need not share one type. A function or function literal declared `-> ()` drops what a call, an `await`, a conditional or a match at its final position answers; any other final expression must still have type `()`. A dropped plain value is `W3004`, and a discarded collection result is `W3002`. This is a rewrite of the parsed tree, so later phases see no new form.
- `if let p = e` evaluates `e` exactly once and tests `p` with the same pattern semantics as a match arm. On success its immutable bindings scope only over the then block; on failure the optional else expression runs, or the form yields unit when absent. Reachable branch values unify as for ordinary `if`. Syntactically irrefutable `p` is `E1056`, because ordinary `let` states an unconditional binding directly.
- `match` scrutinee evaluates once. Arms are tested top-to-bottom; the first matching pattern with a true guard executes.
- Closed sum, boolean, tuple/record, and finite literal-domain matches are statically checked for usefulness and exhaustiveness where decidable.
- `return e` requires `e` compatible with the enclosing function success type and transfers cleanup through every exited scope.
- `break` and `continue` target the nearest loop and transfer cleanup for exited inner scopes.
- Code after an expression of type `Never` is unreachable and warned unless compiler-generated.

## Function and Call Semantics

- Arguments bind by value unless their parameter type is a reference.
- By-value non-`Copy` arguments move; `Copy` arguments duplicate their value.
- Calling a synchronous failing function produces `Result[T, E]`. Calling an `async fn` produces a cold `Task[T, E]`; its surface `Result[T, E]` return is normalized into the task's success/failure channels rather than nested as `Task[Result[T, E], Never]`.
- Default expressions are type-checked at the declaration in its lexical environment and may reference only module constants plus earlier parameters. A call evaluates the callee and supplied arguments left-to-right, binds those parameter values, then evaluates omitted defaults in parameter order. Defaults cannot observe caller locals or ambient mutable state; their declared recoverable failures propagate as failures of the call expression.
- Recursion is permitted. Tail calls are not guaranteed to be optimized in v1.
- Trait-bounded generic calls use static monomorphization for native compilation; the interpreter may use equivalent dictionaries internally without observable difference.
- Exported functions form compatibility boundaries: changing parameter order/type, return type, failure type, async status, or generic constraints is breaking.

## Recoverable Failure and Panic

- Recoverable failures are values, canonically `Result[T, E]`.
- `?` elaborates to an exhaustive match that returns `Err(convert(error))` early; it never catches panic or cancellation. At the prompt, each entry's `?` is checked against its own carrier, so an entry may use `?` on `Option` or `Result` whatever an earlier entry used; a failure ends that entry with E7001 and binds nothing.
- A function returning ordinary `T` cannot propagate recoverable failure.
- `panic` aborts the current task after deterministic cleanup of initialized safe resources. It is intended for violated invariants, not expected input/domain failure.
- Double panic during cleanup terminates the process with a runtime diagnostic; it cannot be represented as `Result` because the original invariant is already lost.
- Foreign exceptions are caught at the boundary and mapped to declared errors or panic only when the foreign contract marks them unrecoverable.

## Ownership State Transitions

```text
declare initialized p:      absent → Available
read Copy p:                Available → Available
move p:                     Available → Moved
shared borrow p:            Available/Shared(n) → Shared(n+1)
end shared borrow p:        Shared(n) → Shared(n-1)/Available
exclusive borrow p:         Available → Exclusive
end exclusive borrow p:     Exclusive → Available
replace p:                  Available(writable, unborrowed) → Available
reinitialize p:             Moved(writable, unborrowed) → Available
drop p:                     Available → Moved
```

- Reading, moving, borrowing, or dropping from `Moved` is rejected. Storing a new value into a writable, unborrowed moved place is reinitialization and is permitted.
- Moving or mutating from `Shared(n)` and every access except the active exclusive reference from `Exclusive` is rejected.
- Assignment resolves the destination place once, then evaluates the right side. At the store point, an initialized destination's old value is dropped immediately before replacement; an uninitialized destination is stored without a drop. If right-side evaluation fails, replacement has not occurred and any old destination value not consumed by that evaluation remains in its resulting ownership state.
- Partial moves are tracked by place projection. A partially moved aggregate may use untouched fields but cannot be read or dropped as a whole until every moved field is reinitialized. Partial moves from a type with user `Drop` are rejected because its destructor requires the whole value.
- Borrow regions run from creation through last possible use, constrained by control flow. They do not extend merely to the lexical block end.
- References cannot be stored in a value that outlives the referent; return references must derive from explicitly borrowed parameters, never locals.
- Drop order is reverse declaration order within a scope; aggregate fields drop in declaration order after user `Drop` code completes.
- `Copy` is compiler-controlled: user-written implementations are rejected. A value is copyable only when its representation contains exclusively `Copy` components and has neither resource identity nor `Drop`; mutable references are never `Copy`. Generic copying generates structural `Copy` obligations for all reachable type parameters.

## Resource Safety

- Initialization is all-or-nothing from the caller's perspective; already initialized fields are dropped if later construction fails.
- Cleanup runs on normal exit, recoverable early return, loop transfer, cancellation, and panic where runtime integrity remains available.
- `Drop` cannot be async in v1. Potentially blocking resource closure belongs in an explicit async standard-library operation before ownership ends.
- A `Drop` implementation must not move from `self`, resurrect references, or silently discard an error-bearing close contract.
- Resources whose close can recoverably fail expose explicit `close() -> Result[(), E]`; implicit `Drop` performs best-effort release and reports failure through runtime diagnostics without changing a successful function result.

## Numeric Semantics

- Integer literal magnitude is arbitrary precision until its deferred literal constraint is resolved. Context or a width suffix selects a compiler-wired integer type; otherwise the literal defaults to `Int`. The selected mathematical interval is checked before evaluation, with `E3018` for overflow and no implicit narrowing.
- Floating literals default to binary64. `f32` and `f64` explicitly select binary32 and binary64; `E3019` rejects a finite source spelling outside the selected range. The interpreter retains this width and rounds every `Float32` literal and arithmetic result to binary32, so static precision is observable and honest.
- Integer representations are two's-complement; `Int`/`UInt` width equals the compilation target pointer width and is recorded in artifact metadata.
- Checked fixed-width arithmetic either yields the exact mathematical result or a typed overflow failure; it never invokes undefined behavior.
- Wrapping and saturating operators are separate typed operations and cannot be introduced by optimization.
- Shifts require a non-negative count smaller than the bit width in checked form; library operations provide masked variants explicitly.
- Floating point follows the declared target IEEE behavior. Reassociation, contraction, and fast-math transformations require an explicit future compilation mode and cannot be default.
- Float operators (`<`, `==`, ...) answer as IEEE does. The order that sorts keys and compares aggregates is total: NaN equals NaN and sorts after every number, and `-0.0` equals `0.0`.
- `Decimal` has no semantics until its precision/rounding ADR is accepted; it is reserved but rejected by semantic analysis meanwhile.

## Async and Cancellation Semantics

- Calling `async fn` constructs a cold task. Await/spawn starts it at most once.
- A scope owns every spawned child. No child remains runnable after scope completion.
- Normal scope exit awaits all children. Failure or cancellation requests child cancellation, executes cleanup, and joins children before propagating.
- Cancellation is a control signal checked at `await`, scope operations, and designated standard-library cancellation points; it is not a user-matchable `Result` variant by default.
- Cleanup regions are cancellation-masked long enough to preserve invariants, but blocking indefinitely is a runtime fault.
- Concurrent mutation requires ownership transfer or synchronized library types. `Send` permits ownership transfer; `Sync` permits shared reference access.
- If multiple child tasks fail concurrently, the lexically earliest spawned failing child supplies the primary failure and remaining failures become structured related diagnostics; this makes aggregation deterministic.

## Compile-Time Semantics

- Compile-time evaluation uses the same pure Core IR operations as runtime evaluation, under a capability set excluding IO, unsafe, time, environment, randomness, and concurrency.
- Evaluation is deterministic across hosts for integer, boolean, text, collection, and user-data operations.
- Target-dependent values such as `Int` width are available only through explicit target queries and become part of cache keys.
- Step, recursion, and memory budgets prevent denial of service; budget exhaustion is a diagnostic with the initiating expression span.
- Macro expansion precedes name resolution for introduced syntax but preserves hygiene identities and expansion provenance.

## Unsafe and Foreign Semantics

- Unsafe code may assert pointer validity, layout, initialization, aliasing, or foreign-call contracts that the compiler cannot prove.
- The compiler continues to enforce syntax, types, scope, safe-value ownership, and control-flow cleanup within unsafe blocks.
- Safe callers cannot be required to uphold undocumented invariants. A safe wrapper validates inputs or encodes the invariant in its types.
- Foreign integer sizes, calling convention, struct layout, exception behavior, allocation ownership, thread safety, and nullability are explicit in foreign declarations.
- Foreign integers preserve their declared signedness over the complete supported width, including the upper half of `UInt64`. `Str` crosses as UTF-8 independent of process locale; invalid returned bytes are a typed runtime refusal. `()` is result-only, foreign functions have at most 32 arguments, and each record has at most 32 immediate scalar, text, or nested record fields. Opaque handles remain top-level so their liveness lease and owned-result release cannot be bypassed. Every restriction is checked at the declaration.
- A foreign block may declare opaque nominal handle types. An owned or counted handle result names one same-block release function taking exactly that handle and returning unit or a fixed-width integer status. Implicit release discards the status. Borrowed results carry no release obligation. Null results, use after release, and repeated release are runtime refusals. A foreign parameter may be `Option` of a declared handle type: `None` crosses as a null pointer, and `Some` crosses as a handle that must be live, as a bare handle must (#935).
- [[ADR-0019-getting-a-value-back-out-of-a-library]] defines implemented output slots. The Pudu
  result is a tuple of native result followed by slots; scalar and record slots assert total
  initialization, while null text and owned-handle pointers become `None`. Duplicate produced
  addresses refuse the batch. Failure cleanup preserves existing claims and releases each fresh
  address only when its handle identity and destructor are unambiguous. Native text-conversion
  failures retain produced handle addresses for cleanup. A returned slot count that disagrees with the
  declaration is a boundary error rather than a shorter tuple, and a result is converted only into the
  shape its declaration names. Handle values now retain claim generations; lease and release
  admission reject a stale generation after address reuse. Dispatch through ownership settlement
  masks asynchronous cancellation. Destructor failures are retained as `W7027` or related information
  on an existing boundary error, and closing stores defer busy-resource cleanup to the final lease.
- [[Foreign Callbacks and Thread Affinity|ADR-0028]] defines callbacks, accepted and not yet
  implemented. A callback crosses as a function pointer plus a context key. `Name(f)` registers a
  synchronous, non-failing function value as an owned token. `unregister()` refuses new invocations
  and waits for in-flight ones, except inside its own invocation, where it returns at once. A
  callback runs on the invoking thread; a foreign thread attaches for one invocation and inherits no
  capability. A failure stops at the trampoline, the library receives the declared `else` value, and
  the registration retains the failure. A nested failure fails the enclosing foreign call after
  settlement; a detached failure is answered by `unregister()`. Invocations after unregister or
  teardown run no Pudu code. Native foreign dispatch yields the run gate, with counted handle
  leases.
- C++ crosses only through an exported `extern "C"` surface. Mangled names, object layout, templates, and exceptions do not cross the boundary.
- Undefined behavior is confined to violated unsafe contracts; safe Pudu code must not cause undefined behavior through any input.

## Observable Equivalence

Interpreter and native execution are conformant when, for the same target model and explicit inputs, they produce equal:

- success value or typed failure value;
- stdout/stderr byte sequence and exit status;
- ordered externally visible IO calls in the conformance harness;
- panic diagnostic code and primary source provenance;
- deterministic child-failure selection.

Timing, memory addresses, allocation counts, and thread scheduling are not observable unless surfaced through explicit standard-library APIs.

## Soundness Obligations

The implementation is designed toward these properties:

- **Progress:** A closed, well-typed, ownership-valid expression is a value, can take a step, is waiting at a declared async boundary, or terminates with a declared failure/panic/cancellation—not a stuck invalid operation.
- **Preservation:** If a checked expression takes a step, its type and ownership invariants remain valid under the evolved store.
- **Memory safety:** Safe code has no use-after-move/free, double drop, data race, invalid dereference, or out-of-bounds unchecked access.
- **Failure containment:** Recoverable failures do not escape undeclared and host exceptions do not cross safe public APIs.
- **Backend conformance:** Lowering and C emission preserve Core IR observable semantics.

These obligations require executable property/conformance tests now and mechanized proof only if later risk justifies it; the project must not claim formal proof without one.

## Diagnostic Contract

- Static rejection selects the earliest phase capable of explaining the defect accurately.
- Later phases do not duplicate diagnostics caused solely by an earlier error node.
- Recovery nodes preserve spans and suppress cascades through explicit poison types/symbols.
- Diagnostic codes are exactly five ASCII characters: `E0xxx` source/lexing, `E1xxx` parsing, `E2xxx` names, `E3xxx` types, `E4xxx` ownership, `E5xxx` exhaustiveness/effects, `E6xxx` lowering/backend, `E7xxx` runtime/toolchain, with each `x` an ASCII digit; warnings use matching `W` groups. `Error` requires an `E` code, `Warning` requires `W`, and explanatory `Note` diagnostics may retain either family without changing error gating.
- A program is a module with a parameterless `main` in its root. A module without `main` is a library: it checks, formats, imports and publishes. Commands that execute a module (run, explain, test, and the executable and bundle builds) refuse a missing entry with E2020 at the module name, and a `main` with parameters with E2021 at its name, before anything runs. Arguments are read through `Std.Env`, never passed to `main`.

## Semantic Compatibility and History

- Semantic versions use `MAJOR.MINOR.PATCH` independently from compiler binary versions until Pudu 1.0.
- A change to accepted program meaning, evaluation order, type equivalence, ownership validity, failure propagation, layout promise, or concurrency behavior requires an ADR and a semantic version change.
- Breaking semantic changes increment MAJOR before/after 1.0 according to the current compatibility policy; backward-compatible feature additions increment MINOR; clarifications that do not change conforming behavior increment PATCH.
- Every semantic ADR records examples before/after, affected diagnostics, migration, interpreter/native conformance, and review date.
- [[CHANGELOG]] provides the chronological index; this page's `## Revision Ledger` records normative semantic revisions.

## Revision Ledger

- **Unreleased clarification · 2026-12-25:** A tuple's `first` and `second` read its parts by name, and an array's `at`, `first` and `last` answer `Option` of the element (#1408). A trait's method for a built-in type answers under a built-in name where that trait is in scope, called or read as a value, and the checker writes the trait into the member's name, which every engine follows. Where the trait is not in scope, a plain built-in name is the built-in method (#1409). The rules sit under name resolution and type formation.

- **2.0.1-draft design · 2026-11-13:** Accepted the callback and thread-affinity design without
  admitting it: callback types, registration tokens, invoking-thread execution, per-invocation
  attach, trampoline failure boundaries, and native gate yield during dispatch. No accepted program
  changes until #876 lands, which moves the version to 2.1.0-draft. See
  [[Foreign Callbacks and Thread Affinity]].

- **2.0.1-draft clarification · 2026-11-05:** Retain the existing callee-first call rule, including once-held runtime receivers before supplied arguments. Current engine repair remains pending; defaults, invocation depth and loan writeback retain their existing boundaries. See [[Callee First Call Evaluation]].

- **1.0.1-draft · 2026-10-17:** Clarified the existing unit result of an if without else across inference, contextual checking, tree and compiled evaluation, boxed loop regions, derive residualization, constant folding, and native lowering. This corrects implementation paths that leaked a non-unit branch result; conforming unit behavior and with-else values are unchanged. See [[ADR-0025-if-without-else-unit-results]].

- **1.0.0-draft clarification · 2026-10-20:** A record literal's written field order no longer
  leaks into the value: fields still run in written order, then the record holds them in
  declaration order, so `Point{y: 2, x: 1} == Point{x: 1, y: 2}` and both render as declared
  (#519). Programs that wrote fields in declaration order are unaffected.

- **1.0.0-draft clarification · 2026-10-20:** The value order behind keys and aggregate
  comparison is total over floats: NaN equals NaN and sorts after every number (#522). Before,
  a NaN member made a tuple both less and greater than another, and a map could hold one key
  twice. Float operators are unchanged.
- **1.0.0-draft · 2026-09-19:** Corrected open-range extent semantics: `length()` on a range
  missing either end reports `E7004` instead of returning zero, while `isBounded()`, `isEmpty()`, and
  `contains()` retain distinct, consistent meanings. The evaluator also no longer admits a tuple
  where the checker requires an array sequence pattern. See [[ADR-0023-bounded-range-extent]].
- **0.7.0-draft · 2026-09-15:** Admitted places: a `var`, a `mut` field of a place, an element of an array place, and `*r` for an exclusive reference are assignable, and `&mut place` lends a place to one call and receives the parameter's final value on every exit. Assignment to a `let`, a parameter, or a pattern binding, a write through `&T`, overlapping loans, and an exclusive reference anywhere but a parameter are refused. A program that assigned to a `let` or a parameter no longer checks; no committed source did. See [[ADR-0022-lending-a-place]].
- **0.6.0-draft · 2026-09-03:** Added opaque nominal foreign handles, explicit same-block release ownership, pre-dispatch liveness refusals, reusable exported binding modules with canonical handle identity, and C++ interoperability through `extern "C"` only. See [[ADR-0018-calling-a-library-written-elsewhere]].
- **0.6.1-draft · 2026-09-04:** Made every admitted scalar and flat-record foreign crossing exact: full-domain `UInt64`, locale-independent UTF-8 text fields and results, result-only unit, and declaration-time bridge capacity checks. See [[ADR-0018-calling-a-library-written-elsewhere]].
- **0.6.1-draft clarification · 2026-09-04:** Restored the existing namespace rule at expression
  heads: type-only names no longer masquerade as runtime values, while constructor and qualified
  variant paths retain their deliberate type lookup. This changes no conforming program.
- **0.6.1-draft clarification 2 · 2026-09-20:** Clarified that ordinary nested foreign records retain
  their declared aggregate tree when the native bridge asks the target for layout and call
  classification; enumerating scalar leaves for validation never meant flattening the ABI shape.
  [[ADR-0021-a-value-the-library-owns]] separately accepts the design of opaque owned by-value
  resources, but changes no accepted program until its complete implementation slice lands.
- **0.5.0-draft · 2026-08-31:** Added ordered Set literals and Set-only membership expressions, preserving source-order evaluation, key-order identity, contextual typing for the empty literal, and the existing `E7008` key-order boundary. See [[ADR-0013-ordered-set-literals-and-membership]].
- **0.4.0-draft · 2026-08-29:** Corrected resultless direct-transfer blocks to preserve `Never`, admitting previously rejected joins without changing runtime behavior or diagnostics for genuine fallthrough. See [[ADR-0012-diverging-blocks-preserve-never]].
- **0.3.0-draft · 2026-08-28:** Added `?` propagation for both `Result` and `Option`, refutable `let … else`, `while let`, and `W3003` for failure arms that only reconstruct their carrier. See [[ADR-0011-propagation-over-re-matching]].
- **0.2.0-draft · 2026-08-28:** Added refutable `if let` pattern conditions as a backward-compatible surface feature with single subject evaluation, success-branch-local bindings, ordinary branch unification, and `E1056` for syntactically irrefutable patterns. See [[ADR-0010-refutable-pattern-conditions]].
- **0.1.0-draft · 2026-08-21:** Established evaluation order, local inference boundary, `Result` propagation, ownership transitions, deterministic cleanup, structured concurrency/cancellation, compile-time capability restrictions, unsafe containment, and conformance obligations. See [[ADR-0001-language-purpose-and-v1-scope]], [[ADR-0002-compiler-pipeline]], and [[ADR-0003-ownership-and-resource-safety]].
- **0.1.0-draft clarification · 2026-08-21:** Closed pre-implementation ambiguities in default-argument evaluation, module-scope initialization, and compiler-controlled structural `Copy`. No implementation compatibility exists yet; these rules are part of the initial draft review. See [[ADR-0003-ownership-and-resource-safety]].
- **0.1.0-draft clarification 2 · 2026-08-21:** Defined move reinitialization, replacement drop timing, constant naming, and normalized synchronous/asynchronous failure signatures before implementation. See [[ADR-0003-ownership-and-resource-safety]].
- **0.1.0-draft clarification 3 · 2026-08-21:** Fixed the diagnostic-code lexical shape and error/warning family compatibility before phase diagnostics were published. Notes retain their parent `E/W` family and error gating remains severity-only.

## Grill Log

- **Q:** Should Pudu claim formal soundness now? **A:** No; state soundness obligations and test them without claiming mechanized proof. _Rationale:_ honest, actionable guarantees are stronger than an unsupported marketing claim. _Rejected:_ calling the design formally safe before proof.
- **Q:** Can native and interpreter behavior differ for convenience? **A:** Only in explicitly non-observable implementation details. _Rationale:_ a semantic oracle is useful only when both execution paths share meaning. _Rejected:_ backend-specific arithmetic or ordering.
- **Q:** Should exceptions be the hidden implementation of `Result`? **A:** No at semantic boundaries; lowering may use control flow internally but must preserve value semantics and cleanup. _Rationale:_ hidden host exceptions weaken failure containment. _Rejected:_ exception-based public semantics.
- **Q:** How should cleanup failure interact with a successful return? **A:** Recoverable close errors require explicit `close`; implicit drop reports best-effort failure diagnostically. _Rationale:_ silently replacing an already computed domain result is unpredictable. _Rejected:_ arbitrary exception replacement; silent discard.
- **Q:** Should cancellation be a normal error variant? **A:** No; keep it a structured control signal unless explicitly converted at a boundary. _Rationale:_ ordinary catch-all failure handling must not accidentally defeat cancellation. _Rejected:_ universal `Cancelled` error union.
- **Q:** Can local inference use caller information? **A:** No. _Rationale:_ caller-dependent APIs undermine modular compilation and tooling. _Rejected:_ global inference for concision.
- **Q:** Must a discarded value be named, or must every body agree in type? **A:** Neither. Values that nothing reads are dropped by rule, and each branch of a dropped `if`, `if let`, `match`, or block is dropped separately. A `-> ()` body drops its final call, `await`, conditional, or match. Resolved 2026-12-25. _Rationale:_ a branch whose value is discarded has no type that must agree with another, and a rule that required agreement would reject sound programs. _Rejected:_ requiring `let _` to name a discarded value, which adds a binding for a value nobody reads; making every body drop its value whatever its type, which would also hide a plain value that nothing reads.
- **Q:** How is `place op= value` evaluated? **A:** As `place = place op value`, with each index of the place evaluated once and before the value. An index that only reads names, literals, and operators over them is written twice; any other index is bound to a fresh name first. Resolved 2026-12-25. _Rationale:_ the written-out meaning already fixes the order, so the compound form adds no evaluation rule, and binding a call once keeps its effect from running twice. _Rejected:_ reading the index twice, which would run a call such as `next(&mut calls)` twice; a new tree node for compound assignment that every phase would have to learn.

## Variants

- A future effect row may replace explicit `Result` plumbing only after diagnostics and public signature readability are proven better.
- A formal model may mechanize the ownership/core fragment after the executable semantics stabilizes.
- A future `throws`-style surface could elaborate to the same failure judgement but is not admitted without an RFC and migration analysis.

## Referenced by

[[architecture/_MOC]] · [[architecture/OVERVIEW]] · [[Engineering Delivery]] · [[Performance Constitution]] · [[grammar/pudu]] · [[Pudu Type]] · [[Ownership]] · [[Core IR]] · [[Semantics]] · [[ADR-0001-language-purpose-and-v1-scope]] · [[ADR-0002-compiler-pipeline]] · [[ADR-0003-ownership-and-resource-safety]] · [[ADR-0005-performance-and-low-level-optimization]] · [[CHANGELOG]] · [[ADR-0025-if-without-else-unit-results]] · [[Foreign Callbacks and Thread Affinity]] · [[2026-08-21-frontend-foundation]]

Qualified expression paths honor a nearer local value before imported exports or nominal/trait member selection. Explicit type-owner positions retain independent type lookup. [[Qualified Shadow Delivery]] repairs #471 without introducing block-local import syntax.
