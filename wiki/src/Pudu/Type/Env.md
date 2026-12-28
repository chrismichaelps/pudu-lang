---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Env.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Env]
---

# Type Env

## Purpose

Own checker state, name frames, declared shapes, trait obligations, deferred integer-literal constraints, rigid bounds, and diagnostics for [[Type Check]].

`withAdditionalRigidBounds` answers its action's value. `noteStaticTrait`/`isStaticTrait` track traits declaring a member without `self`; `recordSelection` keeps, by reference span, the types an instantiation chose, produced zonked as `producedSelections`. `recordInstantiation` keeps, by reference span, the types every instantiation of a generic value other than a constructor chose; `finalInstantiations` answers them in checking order with the final substitution applied.

## Interface

The exported signatures are the module header's export list.

### Governance

- `recordDeclaredMethod` collects the methods this module's own declarations provide — each impl
  method, each trait default an impl inherits, and each member of a trait the module declares —
  beside the owner the checker binds them under, with the span of the method's name — for a
  generated method, its anchor in the derive that wrote it. `runChecker` publishes them as
  `producedMethods`, so a tool can answer where a call's method is declared.
  Interface methods are installed from the graph and are not recorded here: each module reports its
  own, and a program's methods are the union of its modules'.

- Nominal types are equal by declaration identity and equal arguments; tuples, functions, and references are structural, matching [[architecture/SEMANTICS]].
- `Never` unifies with every type, which is the rule it is given for unreachable control-flow joins, and the error type absorbs so one mistake never cascades.
- An absent annotation becomes a fresh inference variable rather than a default, because defaulting would decide something the reader did not write.
- A type alias expands transparently; a declared generic parameter stays rigid inside the declaration that introduced it.
- Trait obligations are registered when a scheme is instantiated at a call site and discharged after the enclosing function's body is checked, while the parameter's own bounds are still in scope and inference has solved the argument types.
- `withRigidBounds` installs the enclosing declaration's parameter bounds so a generic body can call another generic that demands the same trait; a rigid parameter satisfies a bound its own declaration declared. Bounds from the parameter list and the `where` clause are merged with `(<>)` so a parameter carrying bounds in both places keeps all of them rather than the last entry overwriting the first.
- `withAdditionalRigidBounds` extends the existing lexical bounds for compile-time
  loops and restores them on exit. `withLocalObligations` isolates obligations
  introduced in that scope; discharge them while loop-local bounds still exist,
  then restore unresolved enclosing obligations. A loop must not discharge or
  satisfy obligations raised before its own bounds were introduced.
- `withDeriveChecking` scopes compile-time loops to generic checking for one definition, restoring
  the previous setting on exit like `withComptime`. Outside the scope a surviving loop is refused,
  because instantiation has not run for it.
- `lookupImplementations` reads full [[Type Implementation Rules]] by canonical
  target/trait identity. [[Type Trait Proof]] decides satisfaction, including
  concrete arguments and recursive conditional requirements.
- Trait obligations retain whether a generic call or dynamic widening requires
  them. Both discharge after inference under the enclosing bounds; dynamic
  failures preserve E3032 while call-bound failures preserve E3012.
- Declared shapes, implementation relationships, and method keys use canonical nominal/trait identity rather than basenames. Imported interface state and module signatures share the final module frame; block and parameter bindings occupy nested lexical frames.
- Imported concrete method keys are marked separately from ordinary name bindings. Local implementation installation can therefore diagnose an imported-plus-local provider collision without treating two local declarations as an import-order ambiguity or replacing coherence's duplicate-head diagnostic.
- A loop frame records the loop's label, the type it produces, and whether it may carry a value out at all. `loop` produces what its `break` statements carry, so every `break` leaving one unifies against the same result variable; `while` and `for` can finish on their own condition without reaching a `break`, so a value carried out of one would exist on some runs and not others, and `E3029` says so rather than inventing a default. A `loop` no `break` leaves is `Never`.
- `withoutLoops` clears the loop stack for a function body, mirroring [[Resolve Context]]: a closure defined in a loop is not inside it.
- `DeclaredTypes` carries `declaredStaticFunctions :: Set NominalId`: the sum types declared `@static_function`, keyed by declaration identity so an import alias cannot hide one. [[Type Check Static]] reads it to refuse a constructor argument that is not a module-level function's name.
- Diagnostics use the `E3xxx` family and name the expected type first, because that is the one the reader declared. Coverage diagnostics use `E5xxx`, and a warning is available for rules that are advisory rather than prohibitive.
- An operand whose type is still open is kept as an `OperandUse` (`keepOperand`) and taken once, in source order, when inference has finished (`takeOperands`). See [[Type Check Operand]].
- Each integer literal receives a fresh variable plus its mathematical value and optional suffix-selected type. A type-variable creation frontier lets a semantic construct select only constraints created within its own walk or operand range. Validation checks solved constraints while retaining unresolved ones; forced finalization additionally defaults unresolved constraints to `Int`. Body finalization drains the remainder, and final products rewrite tooling types through the completed substitution.

- **A variant's declared field names are held apart from its payload types.** A variant is present in `declaredVariantFields` only when its declaration gave names; one that gave none is absent rather than present and empty, because writing `Circle{}` for a positional variant is a different mistake from leaving a field out.

- **What inference settled on for each integer literal is published, keyed by its whole span.** A literal written without a suffix is not a platform `Int` merely because it was written plainly, and only the checker knows what it became; without this the evaluator built every such literal as a platform integer and the width a declaration promised was never enforced on it. The key is the span rather than its offsets, because two files hold a literal at the same offsets all the time and one table serves a program and everything it depends on.

- **This is over the 500-line default deliberately.** It is seventy-three definitions with a median of seven lines, more than fifty of them accessors over one record. Splitting it means either exporting the state's representation so a second module can reach it, or writing the accessors twice — both trade the encapsulation that makes the state safe for a smaller number. The limit is there to stop a module holding several subjects; this one holds exactly one.

- **A second name for a function inherits the first one's restrictions.** `inheritRestrictions` is
  how a qualifier or an alias keeps what the declaration asked for: the tables are keyed by the
  spelling a call resolves against, so a value bound under two names needs its restrictions recorded
  under both or the second one is unguarded.

- **Installed names are a snapshot a module starts from.** `installedNames` captures the frame,
  restriction tables, and next variable after [[Type Interface Graph]] installs a graph's shared
  declarations once; `installNames` begins a module from it. The frame is a persistent map shared
  by every module, and carrying the variable counter keeps installation variables distinct from the
  module's own. `evalChecker` runs work whose only product is its value, such as that
  installation, discarding what it recorded.
- `isMethodKey` answers from `stateDeclaredMethodKeys`, the declared methods' qualified keys kept
  beside the list: it is asked on every call on a built-in type, and scanning thousands of
  generated methods there made derive-heavy modules quadratic.
- The snapshot carries the imported traits with a member that takes no `self`
  (`installedStatic`). A reference whose bounds name such a trait records the types it chose, so
  `T.decode(json)` in a function whose `T` is inferred at its call still reaches the chosen owner;
  without the set, only a trait the module itself declared was known to be static, and an imported
  one ran only when the caller wrote the type argument.

- **`qualifiesSomething` finds a qualifier with one ordered lookup.** A frame's keys are sorted, so
  every name under `Q.` starts at the first key not below it; listing every key of every frame per
  question was a quarter of all compile allocation.

- **What is known about folding is a map, not a list of the compile-time ones.** The call site asks a
  three-way question and a list can only answer two of them; the map also turns the lookup from a
  scan into a lookup, which matters because it is asked at every call inside a compile-time body.

### Instantiation record

- `recordInstantiation :: Span -> [Type] -> Checker ()` prepends one entry to `stateInstantiationsRev`, which is kept newest first.
- `finalInstantiations :: Checker [(Span, [Type])]` reverses that list and applies the completed substitution to every chosen type, so each entry reads as the type inference settled on rather than a variable.
- Entries cover every instantiation of a generic value except a constructor's: a call, a qualified name, a function value, or a method's own type parameters. [[Type Check Rule]] makes the recording calls and [[Type Ownership]] reads the result.

### Linkage

- **Requires:** [[Type Value]], [[Type Readable]], [[Type Interface]], [[Syntax Tree]], [[Diagnostic Model]].
- **Consumed by:** [[Type Check]], [[Type Check Rule]], [[Type Check Method]].

## Algorithm

Direct structural recursion over the type or syntax shape, with the checker's substitution consulted whenever a variable is reached. Obligations accumulate until body inference completes. Literal constraints are selected in source order by their creation frontier: solved constraints may be validated locally, a concrete-shape operand range may be forced, and the body boundary drains the remainder. Rigid bounds are saved and restored around each declaration's body. Final products recursively apply the completed substitution to recorded expression types.

## Negative Logic (Prohibited Paths)

- No subtyping beyond `Never`, no implicit numeric conversion, no general defaulting of unsolved variables, and no evaluation. The sole default is an unresolved unsuffixed integer literal to `Int`.
- No global mutable interface table and no dependency body in checker state.
- No method precedence by binding order: an imported provider marker survives until local signature installation decides whether the key is ambiguous.

## Edge Cases

- An occurs-check failure reports `E3002` rather than building a type that contains itself.
- An unsolved variable at discharge time proves nothing and is left alone rather than guessed at, because defaulting would decide something the reader did not write.
- A literal constrained to a non-integer type reports ordinary `E3001`; a literal outside a selected integer interval reports `E3018` once and becomes error poison for recorded tooling types.

## Depth

DEPTH 0.5 (MEDIUM). It keeps one concern out of [[Type Check]], which the delivery rules cap at 500 lines.

## Declared attributes

`DeclaredTypes` carries `declaredAttributes :: Map Text (Map ModuleName [AttributeParameter])`, every declaration of a name keyed by the module that declares it, and `declaredOwnAttributes :: Map Text [AttributeParameter]`, the declarations of the module being checked. [[Type Check Attribute]] reads both. This is not one program-wide namespace: two modules may declare one name with different arguments.

`emptyDeclared` starts `declaredAttributes` with the lifecycle schemas declared by `Std.Lifecycle` (`lifecycleSchemas` in [[Lifecycle Constants]]). Every module therefore sees the five lifecycle attributes without importing `Std.Lifecycle`.

## Grill Log

- **Q:** How does the rewrite learn a `[]`'s key shape? **A:** `recordSubscript` stores a `SubscriptKey` by the indexing expression's span, published as `producedSubscripts` (#534).

- **Q:** Where does a match learn it stands in result position? **A:** `stateResultSpans`,
  filled by [[Check Propagation]] as bodies and `return` operands are entered, read by
  `isResultSpan` when the match is checked.

- **Q:** Replace the enclosing bounds at a nested compile-time loop? **A:** Merge
  them lexically and restore them after checking. _Rationale:_ nested bodies retain
  the outer field's capabilities. _Rejected:_ replacement or leaking local bounds.
- **Q:** Discharge the enclosing obligation queue at a loop exit? **A:** Isolate
  the loop's queue and discharge only that queue under its bounds. _Rationale:_
  enclosing inference may still be incomplete, and local assumptions must not
  prove earlier calls. _Rejected:_ draining all obligations indiscriminately.
- **Q:** Why `isMethodKey`? **A:** Declared and imported methods are recorded apart from ordinary names, and only that record can tell a method from a module function filed at the same qualified key.

- **Q:** Is one table of variants keyed by name enough? **A:** No; variants are held keyed by their owning type as well. _Rationale:_ a name-keyed table has one entry per name across every module in the graph, so two modules declaring a variant of the same name overwrite one another and the survivor depends on load order. Keyed by owner there is no collision to resolve, and a caller that already knows the type — which a pattern does, once its name has been resolved through the scope — asks a question with one answer. _Rejected:_ a name-keyed table with a tie-break; erroring on a duplicate name, which would refuse two modules that never meet.

- **Q:** Why a second map rather than a fourth component on `declaredVariants`? **A:** Because most variants have no names. _Rationale:_ absence is the answer for every positional variant, and a `Maybe` in a four-tuple would make every reader of the payload destructure a field they do not want. _Rejected:_ widening the existing tuple.
- **Q:** Why a separate module? **A:** Because the checking walk is already deep, and formation, unification, and state are independently testable concerns. _Rationale:_ the split follows a real seam rather than a line count alone. _Rejected:_ one large checker file.
- **Q:** When are obligations discharged? **A:** After the function body, not at the call. _Rationale:_ the argument type may be an inference variable at call time and only solved later; discharging after the body checks what the reader wrote, not a guess. _Rejected:_ discharging at the call site; deferring to module end, which loses the enclosing scope's bounds.
- **Q:** Imported or local signatures first? **A:** Interface bindings and module signatures share the final frame; nested lexical bindings have separate frames. Resolution rejects illegal module conflicts before typing. _Rejected:_ treating a shared bare dependency name as a nearer local.
- **Q:** Model an integer literal as `Int` immediately? **A:** No; retain a deferred literal constraint. _Rationale:_ annotations and call parameters must select narrower or wider integer types before fit checking, while a context-free literal still defaults predictably. _Rejected:_ hard-coded `Int`; caller-wide numeric promotion; a special nominal literal type that cannot record its later solution.
- **Q:** What does a method call on an unsettled integer literal look up? **A:** `settleIntegerLiteral` settles it to `Int` first, and the member is looked up there. _Rationale:_ a member of an open variable was answered with a fresh variable, so `let n = 3` then `n.bogus()` checked and `42.toText()` had no type; `Int` is what finalization would choose for a literal nothing else constrained, so only programs naming a member that does not exist change. The pending constraint is found through its resolved variable, because `let n = 3` has already unified the binding with the literal. _Rejected:_ checking the member against every integer type; leaving the variable open and trusting the name (#366).
- **Q:** May a nested construct finalize every pending literal? **A:** No; it records the next type-variable identity and selects only constraints in the required creation range. Even within that range, branch/result validation retains unsolved constraints for an enclosing context. _Rationale:_ an annotated `if` or `match`, and an expression used beside another literal, must not default before its outer context is applied. _Rejected:_ global finalization at each diagnostic boundary; count-based stack slicing that nested settlement can invalidate; carrying unresolved shape diagnostics to module end.
- **Q:** Why record every instantiation rather than only static selections? **A:** Ownership checking must see every type a generic value was used at, however it was reached. _Rationale:_ a function value, a qualified name, or a method's type parameter reaches a generic without a call shape a check could read. _Rejected:_ inspecting call shapes, which misses function values, qualified names and method parameters.
- **Q:** How are generated record names shown in a type mismatch? **A:** Through [[Readable]], as their fields. Refs #1173.

Resolved Grill Log (#1277): literal variables are recorded in the checker state and a join with one inherits the record; the prompt's entry function and its result are kept for the duration of its body. _Rationale:_ both facts span expressions of one check. _Rejected:_ inferring either from a later binding alone.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check]]

## Places

`DeclaredTypes` records `declaredMutableFields`. The state holds the resolver's `var` use spans, the spans of `&mut` expressions a call admitted as its arguments, and the untyped function literal parameters awaiting judgement, with small accessors for [[Check Place]]. See [[ADR-0022-lending-a-place]].

## Complete checker fact identity

Expression types, writable references, lent arguments and signature diagnostic
suppression use complete Span keys. Same offsets in another snapshot or generated
node do not alias. Diagnostic suppression is a Set (Span, Text) for logarithmic
membership, preserving one diagnostic per authored error.

- **Q:** Keep offset-only keys internally? **A:** No. _Rationale:_ generated nodes
  share authored offsets while holding distinct types and places. _Rejected:_
  artificial offsets or cross-instantiation state leakage.

## Complete trait evidence

`withRigidBounds` preserves and returns its action's result while restoring the
previous bounds. Existing unit-valued body checks keep their behavior; generated
requirement proof can return its closed evidence without mutating the caller.
Resolved Grill Log: scope combinators restore state and preserve results rather
than discarding typed products or requiring a second proof outside their bounds.

Scoped rigid bounds and queued call obligations retain complete trait applications. Dynamic widening retains its separate obligation reason. Proof search may infer implementation-local evidence only, without binding caller variables.

Resolved Grill Log: do not erase generic arguments in checker state; canonical owner keys index candidates, never prove satisfaction.

DeclaredTypes also inventories parameter kinds by canonical declaration identity.
This pure inventory distinguishes constructor-trait shorthand from an omitted
ordinary trait argument. Resolved Grill Log: only a bound on a constructor with
one trait parameter of the same kind may supply that constructor implicitly.

## Creation-frontier selection (#435)

Pending integer constraints remain in strictly decreasing creation-identity
order. Since queries split the recent prefix through [[Type Literal Frontier]],
and interval queries retain newer facts plus a shared older suffix. Validation
partitions only that recent prefix into solved and unresolved facts; it never
walks unrelated older constraints. Selected facts still execute in source order,
and unsolved branch result literals still wait for the enclosing annotation.

Negation targets one unique literal identity and stops when that identity is
found or the decreasing queue has passed it. It does not rebuild the older tail.

Resolved Grill Log: preserve deferred inference and diagnostic order while
exploiting the queue's existing creation invariant. Do not sort, globally drain,
default early or introduce process-global state. The branch-heavy benchmark
exposes the former quadratic scan; [[Type Literal Frontier Spec]] proves suffix
laziness and unchanged integer widths.

## Integer-keyed substitution storage (#435)

The private substitution table uses strict IntMap keys, the exact integer
identity carried by TypeVar. Freshness, graph-installed counters, alias chains,
path compression and final substitution semantics remain unchanged. Textual
name frames and nominal identities continue to use their existing maps.

Resolved Grill Log: the measured checking layer allocates about 172 MB on the
8,000-branch input. Compare a representation specialized to its existing integer
keys before retaining the change. Do not reinterpret source offsets as variable
identities, mutate shared interface state, assign dense array slots to imported
variables, or change the public Checker API. Keep only a measured improvement
with full diagnostic and editor regression evidence.

## Demand-driven expression publication (#435)

`CheckerProducts.producedTypes` is intentionally lazy. Diagnostic admission and
execution still run the complete checker with its live recorded-expression
state, including deferred collection and place checks. Tooling alone demands
the final reversed, substituted expression list through [[Type Boundary]].

Resolved Grill Log: the diagnostic-only phase still allocates the complete
publication spine despite the downstream lookup map being deferred. Defer that
derived list at its producer, preserving its order, substitutions and consumers.
Do not remove live recorded facts, defer checking itself, or drop editor answers.

## Lexical member admission (#471)

Expose lookupLocalName over nested name frames only, excluding the final module/interface frame. Reuse the ordered name search without copying maps or exposing state. Local parameters, constants, patterns and captured blocks count; shared bare dependency declarations do not. Resolved Grill Log: a qualified expression cannot consult an export before a nearer local, and hidden graph names cannot impersonate a lexical shadow. The existing state-owner length exception remains bounded to this accessor.

## Scoped bare declaration (#545)

`preservingName name action` runs `action` and then restores what `name` meant before it in the
current frame — its scheme, or its absence — together with its unsafe capabilities and compile-time
standing. [[Type Check Install]] declares an imported value under its bare name inside it, so the
qualified publication is the only binding that remains. Resolved Grill Log: an imported export must
not replace a prelude or earlier binding the consumer never selected. Restoring only the scheme was
rejected, because the restrictions are keyed by the same name and an imported `unsafe fn show` would
otherwise make the prelude `show` unsafe.

## Bound provider evidence (#743)

recordProvider keeps canonical trait identities by complete source span, separately from static type-argument selections. CheckerProducts publishes these immutable facts; installed graph snapshots do not carry per-module use facts.

Resolved Grill Log: preserve the checker-selected provider through ordinary executable symbols,
including retained methods and receiver aliases. Do not infer a provider from declaration order,
receiver spelling, or runtime type arguments. Existing evaluation order and lending stay intact.
See [[Bound Provider Delivery]].

## Canonical record owners (#761)

Collect canonical concrete-owner facts separately from trait-provider facts, including when generated declarations share source anchors. Publish owners with each module check; never retain per-module facts in interface snapshots.

Resolved Grill Log: separate semantic roles even at identical generated spans. No runtime span lookup, provider overwrite or shortened owner. See [[Canonical Runtime Owner Delivery]].

## Record pattern identity (#761)

Add checker-local recordPatternTest :: Span -> Checker () and patternTests :: Checker (Set Span), with an initially empty set. Do not carry per-module test facts through installed interface snapshots or published executable facts.

Resolved Grill Log: canonical identity and subject-sensitive refutability must agree before evaluation. See [[Record Pattern Owner Delivery]].

## Named payload field ownership (#761)

Key declaredVariantFields and lookupVariantFields by (NominalId, variant label), matching declaredOwnedVariants. Absence still distinguishes a positional payload from a named empty payload.

Resolved Grill Log: field names and payload types come from one resolved owner/variant key. No runtime representation or field evaluation order changes in this partition. See [[Named Payload Field Delivery]].

## Named sum publication (#761)

Publish OwnerSelection facts. recordOwner wraps ConcreteOwner; recordVariantOwner records a canonical named owner, label and declared fields without changing provider evidence or installed snapshots.

Resolved Grill Log: carry checked owner and field order through syntax; preserve authored effects, diagnostics and cache identity. See [[Named Sum Publication]].

## Checked constructor values (#766)

recordVariantOwner also carries positional constructor selections with an empty field list. Record-expression facts retain named storage order; expression shape determines projection. Provider facts remain separate.

Resolved Grill Log: checked canonical identity must survive lowering even when a type and a bare variant share text. No runtime owner inference or source syntax change. See [[Variant Namespace Delivery]].

## Constructor binding identity (#774)

NameBinding distinguishes ValueBinding Scheme and ConstructorBinding NominalId Text Scheme. Frames and InstalledNames retain it; bindName creates ordinary bindings, bindConstructorName marks declarations, aliasName copies complete selected bindings. lookupBinding exposes the nearest role and scheme in one lookup; lookupName/lookupLocalName/finalSchemes preserve their scheme-only interfaces.

Resolved Grill Log: identity belongs to the selected binding; schemes remain type-only and ordinary shadows clear constructor roles. See [[Constructor Binding Delivery]].

## Imported providers (#734)

Add setProviderNames and providerSpelling with an initially empty, intentionally lazy per-consumer inverse map of admitted spellings. Choose shortest then lexical spelling from exact source imports/local traits. Demand only for diagnostic help; no installed snapshot or executable metadata changes. Preserve the existing bounded state-owner exception.

Resolved Grill Log: binding identity and admitted source spellings determine provider selection and help; registration order and schemes do not. See [[Imported Provider Delivery]].

Resolved #734 qualifier contract: retain exact admitted name lookup separately from preferred diagnostic spellings; successful explicit self-taking trait calls publish their canonical qualifier through the existing member owner-fact projection. Preserve argument order and static-member behavior. See [[Imported Provider Delivery]].

## Complete implementation heads (#735)

ImplementationOwner Type is a distinct owner fact for an implementation target.
Form its complete target with implementation rigid parameters, transparent aliases
and canonical nested nominal identities. Env publishes this local immutable fact
separately from provider evidence and interface snapshots. Compiler Literals reads
it only at the structural Impl target field and projects the complete formed type
into executable syntax; source/tooling syntax remains authored. Expression and
pattern projections ignore this role. Preserve source spans, declared parameter
order and the static-selection map; do not infer parameters from runtime values.

Resolved Grill Log: a later runtime matcher needs Pair[Array[B], A] from an alias
Reversed[A, Array[B]], not the authored alias arguments zipped to A/B. Keeping the
complete checked target is a prerequisite, not the #735 dispatch repair itself.
A focused compiler property must assert canonical executable heads, retained
source heads and unchanged target spans. Existing static and derive regressions
and every full gate remain required. See [[Implementation Witness Delivery]].

## Complete provider selections (#735)

ProviderSelection carries canonical trait identity, complete formed trait arguments
and an optional complete receiver type. Existing identity-only recording keeps an
empty argument list and no receiver. Unambiguous rigid-bound selections retain
the selected bound arguments and actual receiver, including F[A] rather than F.
Implementation trait facts retain formed arguments under implementation rigids.
Final checker publication resolves inference in both arguments and receiver.
Detailed products and ModuleTypes preserve this immutable typed evidence.

Compiler Literals continues existing member-symbol projection in this partition.
At the structural Impl trait boundary it projects the complete formed trait,
including expanded aliases and nested canonical owners; tooling syntax stays
authored. Runtime transport/consumption follows separately and #735 remains open.

Resolved Grill Log: trait identity cannot recover a parameter present only in
Choice[B] for Box[A]. Do not fabricate a nominal identity to hold receiver types,
inspect container elements, overwrite target-owner facts, or drop applied receiver
arguments while following a rigid constructor's bounds. Assert actual checker
products, canonical implementation trait projection, authored syntax and spans;
retain full existing dispatch, diagnostic, derive and cache gates.
See [[Bound Receiver Evidence Delivery]].

## Proven dynamic widenings (#956)

Resolved Grill Log: each successful obligation records the full span,
trait identity and payload type. Publication applies the final checker
substitution. Retain rigid parameters for a later specialization and
keep these facts local to this module's analysis.

## Move and ownership facts (#1028)

The checker state gains `producedMoves` and `producedOwned`; `recordMoves` stores the ownership walk's two span sets with the other products. `recordMethodReceiver` stores whether a selected method takes its receiver by value, and `recordExpression` on a pattern binder gives the walk its type.

Resolved Grill Log: facts belong to the same check that produced the types; no second lookup or runtime inference reconstructs them.

## Member waits (#1255, #1256)

`MemberWait` records a queued member: its span, receiver, name, and result type. `addMemberWait` queues one, and `takeMemberWaits` removes the queue so it can be settled and written back.

Resolved Grill Log. Waits live in the checker state beside the other pending facts, so a settled member is typed by the same check that queued it.
