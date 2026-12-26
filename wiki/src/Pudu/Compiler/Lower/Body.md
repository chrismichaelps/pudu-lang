---
type: module
path: "@root/src/Pudu/Compiler/Lower/Body.hs"
fidelity: Active
domain: "[[Core IR]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, backend, compiler]
aliases: [Compiler Lower Body, Native Body Lowering]
---

# Compiler Lower Body

Word-map algebra (#810): delegate recognized direct builtins after local,
function and variant resolution to [[Compiler Lower Word Map]]. Explicit
type applications on calls use the existing checked-call desugaring. Resolved
Grill Log: nearer names retain precedence; this does not introduce a new
standalone type-application value syntax.

## Fixed signed admission (#497)

Use canonical admission predicates for literals, locals and display. A literal
or its negation must fit its admitted kind; retain its exact Integer payload.
Entries and explicit entry returns admit any supported integer kind, preserving
the existing IntValue status policy. Bool entry reporting remains pending.
Resolved Grill Log: preserve annotation fact checks, print Result guards, Never
and scopes; no narrowing at transfers, calls or stored values.

## Purpose and interface

Lower the reachable function bodies selected by [[Compiler Lower]]. Exports
`lowerEntryBody`, `lowerFunctionBody` and `lowerExpression`. The two body
boundaries delegate to [[Compiler Lower Function Body]], supplying the block
and expression callbacks; this module keeps the mutually recursive block,
statement, expression and call traversal. [[Compiler Lower State]] owns scopes,
local numbering and program context; [[Compiler Lower Signature]] owns
signature validation.

```haskell
lowerEntryBody :: Located Function -> LowerState -> (LowerState, Maybe CoreFunction)
lowerFunctionBody :: Located Function -> CoreSignature -> LowerState -> (LowerState, Maybe CoreFunction)
```

## Algorithm and invariants

- Entry functions have no parameters and obey shared function admission. Their
  result comes from the trailing body expression or observed explicit returns,
  and must be an admitted integer, unit, or Never; a Never-only entry uses the unit ABI. A resultless outer block cannot erase an explicit
  integer return. Non-entry functions retain their settled validated signature result.
- Blocks push a lexical scope, lower statements left to right, lower their
  trailing expression and pop the scope. Locals resolve nearest-first and are
  numbered independently per function. Assignments become CoreAssign and yield
  unit; declarations carry admitted integers, Bool, unit, or Never. An explicit annotation
  requires an exact initializer fact matching the structural Core type, with
  represented facts preserving structural Never.
- Return operands must match the declared non-entry result, or Int/unit for
  the entry (including fixed signed and unsigned integers). The first explicit entry return records its type. Bare returns
  carry no Core operand. The checker already proves return agreement.
- Print's internal Core unit representation is effect-only. An entry's
  recursively print-valued final expression and every explicit print-valued
  return refuse E6001: print's actual Result[(), Str] must never escape as
  unit. This includes nested blocks and conditional branches. Discarded print
  statements and discarded print-valued branches retain their effects.
- Supported values are admitted platform/fixed integers, Bool, literal text and display of
  admitted integers/Bool/unit. Print accepts literal text or display; text locals and function
  results remain outside the subset. A discarded text/display expression can
  still lower. Integer syntax must already carry a supported ResolvedInteger kind;
  unresolved integers and other numeric kinds refuse. Arithmetic, comparisons,
  equality and short-circuit booleans retain source spans.
- Statement if lowers with explicit blocks; an if without else in value position
  discards the taken branch result and carries unit, or Never when its condition transfers. Value if with else joins
  supported branch types, joining Never with the reachable branch type. While
  yields unit and loops carry their scalar/unit break type, or Never without
  a local break. Labels, break and continue resolve through Control.
  Assignment-as-value remains an explicit refusal.
- Calls resolve print/display first, then refuse local callable values and
  calls to the entry, then consult the top-level function table. Signatures
  are memoized. Arguments lower left to right; calls enqueue their callee and
  carry the settled result type. A refused signature does not duplicate its
  diagnostic at each call.
- Printable arguments are literal text or display of Int/Bool/unit; the emitter
  can fuse these without introducing text allocation or ownership semantics.

## Negative logic

Unsupported expressions and statements refuse at their own span, never execute
at compile time, approximate an operation, or defer representation failure to
the C compiler. Imports and reachability are driver concerns. Signature
inference, semantic rechecking and C emission are outside this module.

## Dependencies and consumers

Requires [[Compiler Lower Control]], [[Compiler Lower State]], [[Compiler Lower Signature]], Frontend Syntax,
[[Pudu Core]], and [[Integer Literal]]. Consumed by [[Compiler Lower]].

## Always-fitting conversions (#1004)

- A call that resolves to `Std.Option.unwrapOr` first offers itself to `lowerFittingUnwrap`; only a call it declines goes through the ordinary function call path.

## Grill Log

- **Q:** Where do `if let` and `while let` go? **A:** To [[Compiler Lower Match]]; an `if let` statement drops its value even with an `else`, as a match statement does (#540).

- **Q:** How is a call to another module's function lowered? **A:** `callFunction` admits its signature under that module's facts, then lowers the arguments in the caller's module and emits `CoreCall` by canonical name. A qualifier that names a module is tried before any variant reading of it (#539).

- **Q:** How does the body lowering reach sums? **A:** A name or call is a variant through [[Compiler Lower Sum]], `match` through [[Compiler Lower Match]], and a sum result gets a destination slot like any boxed value (#525).

- **Q:** Why keep blocks and expressions together? **A:** Their mutual recursion
  is one traversal responsibility; state and signature admission are independent
  seams. All three implementation modules remain below 500 lines. _Rejected:_
  circular expression modules or one oversized body module.
- **Q:** Why refuse a trailing print or an explicit return of print? **A:**
  Print produces Result[(), Str] and the interpreter observes that carrier.
  CorePrint's unit is valid only when the result is discarded. _Rejected:_
  silently erasing Result or baking an Ok string into emitted code.
- **Q:** Can an empty outer result turn `return 1` into a void function? **A:**
  No; the observed explicit entry return type determines the Core function
  result. _Rejected:_ deriving unit from the absence of a trailing expression.
- **Q:** Why are argument types not inferred here? **A:** The checker already
  proves arity and argument compatibility; settled schemes provide the
  representation. _Rejected:_ backend inference duplicating the checker.

## Method calls (#551)

Resolved Grill Log: a member call tries [[Compiler Lower Method]] before the
built-in Str/Char lowering, and `Owner.member(...)` tries the qualified form
after variants. A call to a module function enters the callee with no
bindings and restores the caller's afterwards.

## Generic calls and stopping (#552)

Resolved Grill Log: a call passes its callee's span to [[Compiler Lower Generic]], which names the function or its copy. A statement or result that
stops without a recorded refusal is refused as `this construct`, so no
branch can drop code silently.

## Try (#553)

Resolved Grill Log: `TryExpression` lowers through [[Compiler Lower Try]].

## For (#554)

Resolved Grill Log: `ForExpression` lowers through [[Compiler Lower For]].

## Function values (#555)

Resolved Grill Log: lambdas, named functions used as values and calls through
locals or any other function-typed callee go to [[Compiler Lower Lambda]]. An
entry may return a function value.

## Arrays (#556)

Resolved Grill Log: literals, indexing and array methods go to [[Compiler Lower Array]], and assignments pass through `takeReceiver`. Direct calls and
`print`/`display`/`show` moved to [[Compiler Lower Call]].

## Range indexing (#558)

`IndexExpression` tries [[Compiler Lower Slice]] first, then array and Str
indexing, then tuples.

## Type applications (#560)

A call through a type application lowers as the call it wraps, since the
checker solved its copy at that span; `convertInteger[T]`, when the name is
the prelude's, goes to [[Compiler Lower Convert]]. Type arguments only appear
on names in call position, which the checker enforces.

## Maps and sets (#561)

`mapOf` and `setOf` (when the names are the prelude's), `#{...}` and map and
set methods go to [[Compiler Lower Keyed]]; an entry may return a map or set.

## charFromCode (#562)

`charFromCode`, when the name is the prelude's, goes to [[Compiler Lower Convert]].

## Field calls and assignment values (#563)

With no method of its name, `value.field(args)` calls the function the field
holds, arguments first, as `callMemberSelecting` falls back to `readMember`.
An assignment in expression position runs as its statement and is unit (or
Never when it cannot finish).

## Range values (#564)

A range expression in value position goes to [[Compiler Lower Range]], as do
methods on a range.

## Bytes (#565)

`bytesOf`, when the name is the prelude's, and byte methods go to
[[Compiler Lower Bytes]]; an entry may return Bytes.

## Calls through constants (#846)

A call whose callee names a module constant, bare or qualified, is a call
through a value: the constant is read as [[Compiler Lower Constant]] reads it
(its folded value or its written initializer) and called with the arguments.

Resolved Grill Log: route through `lowerValueCall` rather than a constant-only
call path, so ordering, defaults and loans match every other value call.

## Tuple and callable values

Lower a single-member tuple through the ordinary tuple constructor. Resolve a dotted name as a constant, function value, or variant using the checked module scope. Apply recorded type arguments before lowering a named value.

## Resolved Grill Log for #876 — Native callback lowering

Recognize direct, imported and retained callback registration and unregister
operations in the ordinary expression traversal. Evaluate the receiver or
handler once, before dispatch.

## Multi-index refusal (#534)

A `MultiIndexExpression` that reaches lowering was never accepted by checking, which rewrites every accepted one into an `Std.Index` call; lowering refuses it, as the evaluators answer E7001. Resolved Grill Log: lowering a surviving multi-index directly would bypass the trait selection checking owns.

## Index subscript lowering

A call named `#index(target, key)` or `#setIndex(&mut target, key, item)`, which is what `[]` becomes on a type implementing Std.Index, lowers as the receiver's own `index` or `setIndex` method call. The method name is found through the const table `subscriptMembers`. `subscriptReceiver` strips the `&mut` from the target, because the method lends its own receiver.

Resolved Grill Log: Why lower `#index` as a method call instead of a new primitive? The explicit method call already resolves the impl and lends the receiver for `setIndex`; the subscript is that call, so it takes the same path and cannot drift from it.

## Tuple parts and array items (#1408, #1409)

A call of a tuple part that holds a function is lowered as a call of that function (#1408).

## Referenced by

[[src/Pudu/Compiler/_MOC]] · [[src/Pudu/_MOC]] · [[Compiler Lower]] ·
[[Compiler Lower State]] · [[Compiler Lower Signature]] · [[Core IR]] · [[Backend]]

## Scalar loop-control extension (#489)

[[Compiler Lower Control]] owns nearest labelled target resolution, break-type joins,
while/loop values and direct terminal Never detection. State resets loop numbering
and frames per function. Body delegates through traversal callbacks; if branches
join Never with reachable types. Print-valued break operands refuse Result erasure.

Resolved Grill Log: while conditions lower before their frame; operands lower
before break observation; labels become numeric identities; only scalar/unit
results are admitted. Rejected silent Result erasure and source-label C names.

## Never operand admission (#489)

Resolved Grill Log: Never operands are admitted in scalar expected contexts
without retagging their Core type or inventing an inhabited value. Eager unary,
binary and call expressions remain Never when an operand cannot return; logical
right operands remain guarded and therefore do not make the whole expression
Never. A Never condition makes its conditional Never. Never initializers bind
a Never local, and Never assignments and return operands retain their transfer.
Result-valued print expressions remain effect-only: bindings, call arguments,
explicit returns, break operands and function results cannot erase their carrier.
A divergent block's unreachable trailing print does not produce a value.

Resolved Grill Log: an admitted if without else has unit value and can be represented by
a Core block containing its conditional statement; no new literal or runtime
representation is needed. A Never condition preserves divergence.

## If-without-else unit boundary (#490)

Resolved Grill Log: [[ADR-0025-if-without-else-unit-results]] repairs the evaluator
oracle to return unit after normal completion. Value lowering wraps the existing
CoreIf statement in a resultless Core block, regardless of the discarded branch
value. Condition evaluation and branch effects run exactly once; transfers and
runtime failures remain intact. A Never condition remains Never. Print's Result
is discarded within this boundary and cannot escape through it. With-else
branches retain their value and print-result admission rules. Rejected: native-only
coercion or retaining the temporary #489 refusal after oracle agreement.

## Unit local admission (#489)

Resolved Grill Log: unit-valued initializers may bind a unit local; the emitter
runs their effects before producing its unit sentinel. Unit assignments retain
their right operand's effects. Reads retain unit type. Print-valued initializers
and assignment operands still refuse because Result[(), Str] cannot become unit.
Unit literals and unit-typed parameters are admitted by #492 through empty Core blocks and settled unit signatures.


## Solved native type inputs (#491)

Admit explicit local annotations only when the initializer exact complete Span has a represented solved type compatible with structural Core type. Structural Never still propagates without retagging. Print Result escape guards remain first; missing facts refuse E6001, with no offset lookup, annotation-name expansion or second unifier. Non-entry results use the settled signature, not declared spelling.

Resolved Grill Log: consume canonical settled checker facts; preserve structural Never, print carrier refusals and existing runtime representations. Rejected: re-inference, display-name ABI selection, offset-only identity or silent fallback.


## Unit literals and parameters (#492)

Lower TupleExpression [] to CoreBlockValue (CoreBlock [] Nothing) with CoreUnitType. Keep nonempty tuples refused. Unit literals then work in locals, returns, branches and break operands through existing scalar/unit paths. Print Result guards remain unchanged.

Resolved Grill Log: preserve the single unit inhabitant and every effect without allocating a new representation. Reject void-valued C initializers, Result erasure and omitted argument evaluation. Nonempty tuples remain pending; #493 implements unit display/equality.


## Unit display and equality (#493)

Admit display of unit alongside Int/Bool in the existing inline printer path. Admit matching unit equality/inequality and Never joins. Preserve all effect-only Result guards and continue refusing unit arithmetic/ordered comparisons rather than inventing integer semantics.

Resolved Grill Log: unit has one value but its operands still execute. Reject skipped/repeated effects, void C initializers, wrong runtime printer selection and accidental ordered/arithmetic unit admission. Owned text representation and E7001 invalid-operation lowering remain separate obligations.

#493 carrier audit: explicit display and equality guards reject Core print carriers, including nested blocks/conditional values, before unit admission. Refusal regressions use checked Result-valued source, so print is never silently formatted or compared as unit. Genuine no-else unit boundaries remain admitted.


## Explicit scalar runtime refusals (#494)

Delegate unary/binary operations to Compiler Lower Scalar, importing eagerType for call propagation. Keep scopes, calls, unit/display carrier guards and syntax dispatch here. Extraction prevents the body from exceeding 500 lines.

Resolved Grill Log: reproduce actual interpreter dispatch, canonical settled kinds, operand order and diagnostic spans; never classify print Result as unit or implement invalid operations as integer arithmetic. No syntax/inference change.

## Deferred Int literal carrier admission (#498, hardening partition)

The initial no-loss guard refused deferred positive-boundary literals. The
exact-carrier integration below supersedes that temporary boundary: magnitudes
through 2^63 are represented directly, including accepted block/local paths.
Larger unrepresented magnitudes still refuse at the literal's complete span.
The checker and interpreter remain unchanged.

### Failed-block diagnostic containment

foldStatements returns a stopped flag and ends that block after the first
statement whose lowering produces Nothing. lowerBlock skips its trailing
expression after that failure and always pops the scope. When a block is used
as an expression, compare refusal counts across lowerBlock; if new refusals
were added, propagate Nothing instead of presenting the recovery block as a
real unit value to unary/binary consumers. This prevents a refused literal from
causing a fabricated unit-operator or unknown-local refusal. Other functions
and independent admitted blocks retain ordinary worklist validation.

Resolved Grill Log: recovery IR is never a successful value. Stop within the
failed lexical scope, preserve the original located refusal, and test block
and local cases independently rather than weakening the exact-one diagnostic
assertion. This changes native diagnostic recovery only, not Pudu execution.

## Exact integer carrier integration (#498)

Admit canonical platform Int literal magnitudes through 2^63 in the exact
carrier; keep a located refusal outside that representable domain. The accepted
deferred positive boundary must now lower through blocks/locals without the
interim E6001 guard. Failed-block containment stays unchanged. No checker or
interpreter changes, new primitive kinds or ownership-bearing values.

Resolved Grill Log: implement [[Exact Native Integer Carriers]] without changing the oracle. Preserve positive boundary values, exact diagnostic provenance, Never transfers, and warning-free helper selection. The internal carrier is not a public type-layout promise; full native coverage remains open.

When any call argument is structurally Never, lower the eager argument sequence
to a Never Core block and do not record/emit the call. The arguments retain
source order; no call-depth check or callee body executes after an argument
transfers. This avoids passing an unreachable scalar dummy to a struct integer
parameter and keeps a callee used only by that impossible call out of emission.
The ordinary signature checks before arguments remain unchanged.
Resolved Grill Log: Never carries no C argument value. Sequence its effects,
then preserve the transfer; do not invent a numeric payload or unused wrapper.

## Floating literals and entry results (#512)

A `FloatValue` literal goes through `parseFloatLiteral` and lowers to
`CoreFloatLiteral` with `castDoubleToWord64` of the parsed value. A literal the
checker accepted always parses and fits; anything else refuses. The entry now
also admits `Bool` and either float width as its result: `pudu run` renders
those values followed by a newline and exits 0, unlike integer statuses.

Resolved Grill Log: entry rendering follows `reportResult`, not the integer
status path. A print-valued entry (`Result[(), Str]`) still refuses; its
failure text needs its own slice.

## Call name resolution order (#513)

A call by bare name resolves the way the interpreter's environment does: a
local first, then a function the module declares, and only then the prelude
`print`/`display`. Before this, lowering matched the builtin spelling first,
so a module `fn display` was silently replaced by the builtin rendering.

Resolved Grill Log: shadowing is the interpreter's rule, not a lowering
choice. _Rejected:_ refusing shadowed builtin names, which would still hide
the declared function the program asked for.

## Text values (#515)

Str bindings, assignments, returns and entry results lower like scalars. A
`print` argument may be any Str expression; a literal or a display of a
scalar still fuses into the printer without building text. `display` of Str
is the text itself, matching `callDisplay`; `show(x)` lowers to `CoreShow`
after the same local/module shadowing check as `print` and `display`. A Str
entry result is shown (quoted and escaped) and exits 0, as `reportResult`
does for any non-integer, non-unit value.

## Method calls (#516)

A call on a member delegates to [[Compiler Lower Text]], which admits built-in
Str methods; every other method call still refuses.

## Char literals (#518)

A character literal lowers to `CoreCharLiteral`. A Char entry result is shown
and exits 0, like Str, because `reportResult` renders every non-integer,
non-unit value.

## Tuples (#521)

Tuple literals and indexing delegate to [[Compiler Lower Tuple]], and so does
a `let` pattern, which may lower to several statements; `foldStatements`
splices them in. A tuple entry result is shown and exits 0.

## Records (#521)

Record literals, updates, field reads and field-path assignment (statement or
trailing position) delegate to [[Compiler Lower Record]]. A record entry
result is shown and exits 0.

## Refutable binding dispatch

Resolved Grill Log: a LetElseStatement delegates to `lowerLetElse` in
[[Compiler Lower Match]]. The returned CoreMatch is an evaluated statement;
its successful pattern locals remain in this block's lowering scope. No new
Core form, inference rule, or runtime binding failure is introduced.

Resolved Grill Log (#541): when a let-else subject itself is Never, retain its
transfer and stop lowering the unreachable suffix of that block. No pattern
binding exists on that path, so resolving a later source read into an
uninitialized Core local would fabricate a refusal after a completed transfer.

## Folded constant references (#543)

Resolved Grill Log: after local reads and before variant fallback, delegate
names and module-qualified members to [[Compiler Lower Constant]]. A member
on a local value remains an ordinary field read. Calls keep function dispatch;
constants are values and never turn into functions merely by matching a name.

## Output Results (#566)

Resolved Grill Log: The four output builtins delegate to lowerPrint with their name. Their represented Result can escape through every ordinary sum path; the old effect-only carrier guards apply only to legacy CorePrint. See [[Native Output Results]].

## Expression bodies (#567)

Resolved Grill Log: Normalize expression bodies to empty located blocks retaining the original trailing expression. Both entry and reachable helpers reuse lowerBlock and unchanged result selection. No extra callable or runtime call-depth increment. See [[Native Expression Bodies]].

## First-class output builtins (#569)

Resolved Grill Log: After local/constant/module-function value resolution, delegate builtin names to Compiler Lower Intrinsic. Keep call and shadowing dispatch order intact.

## Rendering builtin values (#575)

Delegate builtin value resolution to lowerIntrinsicValue after the existing
local/constant/module-function precedence. Resolved Grill Log: broaden only the
intrinsic set; direct calls and shadowing order remain unchanged. See
[[Native Rendering Callables]].

## Stopping builtins (#633)

Direct calls to panic and to convertInteger without a type argument go to
[[Compiler Lower Stop]] after nearer locals, functions and variants.
Resolved Grill Log: dispatch order is unchanged, so source declarations named
panic still win.

A binding whose value is the prelude's bare panic asks [[Compiler Lower Intrinsic]]
for annotatedPanic before the usual fact check.
Resolved Grill Log: Body stays under its size budget; the rule lives beside
the other builtin values.

Export lowerExpression for the defaulted-body prologue. (#638)

## Qualified function values (#641)

`Lib.twice` or `L.twice` as a value, where the receiver is a module
qualifier and not a local, lowers through lowerFunctionValue exactly as the
bare name does: canonical key, admission, rendering and identity, defaults
included.
Resolved Grill Log: the guard sits after module constants and before
variants and fields, the same order calls through qualifiers already use, so
a local named like the module still reads its field.

Member expressions ask [[Compiler Lower Method Value]] before field access. (#644)

## Place assignment (#649)

Field and index targets go to [[Compiler Lower Place]]. Any other target
refuses with E6001; expression lowering hands an assignment back to
statements only when the statement has a case for it.
Resolved Grill Log: the two used to call each other forever on an index
target (#649).

## Mutable loans (#651)

Each `return`, with or without a value, is built by `loanedReturn`, which
returns the finals of a loaned function beside the value. See
[[Compiler Lower Loan]].

## Checked constructor references (#798)

A `::constructor::` record with no fields is the variant itself, and a call
of one constructs its payload, both through [[Compiler Lower Sum]]; any
other record expression names its type through `writtenLabel`.

## Decimal (#802)

A decimal literal lowers through [[Compiler Lower Decimal]], whose primitives a call by name reaches; an entry may answer a Decimal.

## Native byte views (#827)

After nearer name/function/variant resolution, delegate the six text-view primitive calls to lowerTextPrimitive. Keep canonical builtin identity, explicit type facts and source-order transfers; no fallback or source inference. See [[Native Text Views]].

## Indexed stores (#840)

Dispatch `bucketsOf`, `hashOf`, `mixHash`, `multiMapAdd` and `multiMapContains` to [[Compiler Lower Store]] after the word-map primitives. Result admission uses treeType. Resolved Grill Log: local and module functions of the same name still win, as for every prelude name.

## Host services, tasks and dynamic values (#846)

An async function answers the task of its body: its Core body is the lifted
task, and nothing runs until an await. An async entry is awaited immediately,
with a Result unwrapped into the entry's own answer and a failure printed or
turned into the exit status. `async with scope` delegates to [[Compiler Lower Scope]], and every `return`, failure, `break` and `continue` joins the scopes
it leaves.

Values widen to a `dynamic` expectation at every place a literal or operand is
built: bindings, assignments, call arguments, array items, record fields, sum
payloads and `match` arms. A static member on a written type such as
`Option[Str].decode(json)` goes to [[Compiler Lower Method]] as an owned
method. A `let` whose pattern tests a sequence length, at any depth, goes to
[[Compiler Lower Match]]'s `lowerLetSequence` and stops with E7013 when the
length differs. Constants dispatch through [[Compiler Lower Constant]], whose
callback lets an unrepresented initializer lower where it is read.

## Function-boundary split (#846)

The entry and named-function shaping now live in [[Compiler Lower Function Body]]; this module passes `lowerExpression` and `lowerBlock` to it and keeps
the single block/expression traversal. Resolved Grill Log: the traversal and
the function boundary are separate responsibilities, so the split removes
dispatch growth from this module instead of adding another concern. The module
stays under the 500-line target. Written type-argument facts moved to
[[Compiler Lower Generic]] with `writtenTypeArguments`.

## Qualified foreign calls (#873)

A call `Qualifier.f(...)` whose qualifier is a module tries the module's
foreign declarations right after its functions. Resolved Grill Log: the
order matches the evaluator's qualified lookup; a local qualifier still
reaches method and field lowering.

## Diverging pattern bindings (#935)

A tuple, record, or sequence binding whose subject transfers control stops
block lowering at that subject. It introduces no bindings or projections.

## Foreign callable lookup (#956)

After closer names and declared functions, a bare or qualified foreign
declaration can be read through [[Compiler Lower Foreign]] as a value.

### Resolved Grill Log

The existing qualifier and local lookup rules apply to a callable read.

## Checked aggregate branch joins (#956)

Resolved Grill Log: when branch carriers differ, try the checked result
carrier for both. A tuple, array or variant can widen dynamic members in
place. Individual branch results and Never retain their original effects
and transfers.

## Local bindings with runtime alternatives (#956)

Resolved Grill Log: a checked annotation remains the source contract.
A local initialized from a runtime selection holds its concrete native
alternatives. Subsequent reads and writes use that local carrier.

## Explicit runtime return carriers (#956)

Resolved Grill Log: internal synchronous bodies report the carrier their
explicit returns produced. A replay projects it to the settled native
signature. Return still preserves scope joins and unreachable operands.

## Compound local carriers (#956)

Resolved Grill Log: an annotation may retain native alternatives nested
inside its initializer's carrier. The local and reads agree on the layout.

Resolved Grill Log: ordinary assignments use the same projection as
held-place assignments. Both statement and tail-position forms store
through the local's established carrier.

## Array callback inputs (#956)

Resolved Grill Log: array lowering can request an expected native
parameter layout while checking's facts continue to govern source name
resolution and annotations. Ordinary expression lowering remains the
entry for receivers and arguments with unchanged layouts.

## Stored callable dispatch (#956)

Resolved Grill Log: Indirect calls and array callbacks share callable adaptation. Written and stored callbacks keep their source name resolution.

Resolved Grill Log: supply the bound traversal specializer to collection
dispatch along with the source callback lowerer. A saved callback uses the
retained operands rather than re-lowering their source expressions.

## Runtime layouts in products (#956)

Resolved Grill Log: An if joining different product carriers gives both branches a shared native product layout. Branch effects and transfers still run only on their original paths.

## Runtime layouts in sum payloads (#956)

Resolved Grill Log: Conditionals treat sums with the same declared type as aggregates and join their physical payload layouts.

## Native task result layouts (#956)

Resolved Grill Log: Await selects the held task and its result layout, then propagates a Result failure through the same continuation as try.

## Mutable slot layout discovery (#956)

Resolved Grill Log: Initialize a mutable binding with the settled layout required by its writes. The initializer still runs once at the declaration.

Resolved Grill Log. Concrete held replacements and runtime alternatives
both contribute when they cannot project to the current slot.

Resolved Grill Log. Pass the written binding kind into both
destructuring paths. [[Compiler Lower Place]] owns local publication.

## Held runtime conditions

Resolved Grill Log. Pass the written record name into native update
lowering so a held non-record reports the source diagnostic.

Resolved Grill Log. A checked positional constructor reference
uses [[Compiler Lower Sum]] for its callable or nullary value form.

Resolved Grill Log. Statement and value conditions share
[[Compiler Lower Control]]'s held-value validation. If a condition
transfers, its branches are unreachable.

Resolved Grill Log. If results use [[Compiler Lower Control]]'s
branch layout join. Project the selected arm after its effects and
leave the other arm unevaluated.

## Selected receiver layouts (#956)

Resolved Grill Log: Pass the callee span separately from the invocation span on text and byte method calls.

## Exact dynamic Int payloads

Resolved Grill Log: An annotated binding projects selected payloads into the declared dynamic layout. The stored value retains its exact payload.

## Held collection member selection

Resolved Grill Log: Choose collection builtins from the held receiver family. The checked element or key layout still guides typed arguments when the actual receiver belongs to that same family.

## Held declared method receivers

Resolved Grill Log: Selected declared receivers can resolve builtins, record fields or another declared method from the held layout without replaying the source receiver.

Resolved Grill Log: a declared call's held receiver can carry its
original place into the selected method. A field read or collection
builtin consumes only the value.

Resolved Grill Log: builtin-first and declared-first lookup both
deliver the original receiver place to a selected nominal method.

Resolved Grill Log: [[Compiler Lower Slice]] selects a bracket
operation after the receiver and key run. Both scalar and range
checking use that entry.

Resolved Grill Log: tuple-checked reads use the same bracket entry
and retain the direct slot operation for held tuples.

Resolved Grill Log: sequence and let-else binding declarations
enter the enclosing block together, and an impossible binding
stops lowering subsequent statements.

Resolved Grill Log: a held member call passes the written member name to member dispatch. A trait-qualified member names neither a record field nor a builtin collection method, so only declared lookup can answer it.

## Markup and module constants (#1021, #1020)

Named, module-qualified and method call sites route through `keepMarkup` in [[Compiler Lower Markup]] (#1021), which keeps a closed markup call. A qualified call through another module's callable constant, such as `Geo.DOUBLE(21)`, is a value call (#1020) and compiles natively instead of stopping.

Resolved Grill Log: `keepMarkup` only wraps a call that resolution has already produced, so the order of local, constant and function lookup is unchanged.
## Owned values and drops (#1028)

A statement whose value checking marked as owned is dropped where the
statement ends. `let _ = value` is a discard: the value is dropped where the
statement ends rather than bound, and it is lowered apart from the tuple and
record path, which would keep the subject in a root local a wildcard has no
use for. An assignment over an owned local drops the old value before the
store, with the new value already in hand. `return`, `break`, `continue` and
`?` drop every open scope before they leave.

Resolved Grill Log: a wildcard keeps nothing, so the statement owns the
value; the tuple path publishes a root local for a pattern that binds no name.
