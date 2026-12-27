---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/Check/Method.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.55
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Check Method]
---

# Type Check Method

## Purpose

Give an implementation's functions the types they have as methods of their target, let an implementation inherit the trait defaults it does not override, bind trait members under the trait's own name so a bounded parameter can find them, register and discharge the trait obligations a call raises, and resolve a method on a nominal type or a bounded rigid parameter.

Declaring a trait member whose first parameter is not `self` marks the trait static.

## Interface

### Signatures

```haskell
declareMethods :: DeclaredTypes -> Map NominalId Trait -> Set (NominalId, Text) -> Impl -> Checker ()
declareInterfaceMethods :: DeclaredTypes -> Map NominalId Trait -> Set (NominalId, Text) -> Impl -> Checker ()
declareTraitMembers :: DeclaredTypes -> Trait -> Checker ()
declareBounds :: DeclaredTypes -> Function -> [(Text, [Type])]
declareBuiltinConstructors :: Checker ()
dischargeObligations :: Checker ()
methodScheme :: Span -> Type -> Text -> Checker (Maybe Scheme)
implementationMethodKey :: NominalId -> NominalId -> Text -> Text
functionRigid :: Function -> [(Text, Int)]
implAliases :: DeclaredTypes -> Impl -> DeclaredTypes
traitTable :: DeclaredTypes -> [Located Declaration] -> Map NominalId Trait
```

### Governance

- Every method a module's own impl declares, inherited defaults included, and every member its own
  traits declare is recorded with `recordDeclaredMethod` under the same owner and scheme it is bound
  with, and the name's span, so tooling offers exactly what `methodScheme` would find and can say
  where it was written. An imported impl's methods are
  bound with `bindImportedMethod` and recorded by the module that declared them.

- A trait's own type parameters are rigid inside its members, exactly as a function's are inside its body. Without that they were formed as nominal types named after the parameter, so `trait Holds[T]` gave `get` a result of some type literally called `T` that nothing could be, and every use reported `expected Int, found T`.

- Two traits may declare the same member for one type. Declaring both is legal; only an unqualified call has to choose, so the ambiguity is recorded when the second implementation binds and reported at the call that cannot resolve it, naming both qualified forms.
- `formBoundType` forms one written bound as a complete canonical application for bound installation, including from compile-time loop `where` clauses.

- A bound naming a compiler-controlled marker is proved by [[Type Marker]] from the type's structure when no implementation was written, which is what lets `Int` satisfy `Copy` without any module declaring it.

- A method is bound under a key naming the type it implements for, not at module scope. A trait method is reached through a value, which is why `show(user)` does not resolve while `user.show()` does.
- `Self` inside an implementation is its target type. That is what lets a method read the fields of the value it was called on, and it is why the alias is installed before the body is checked.
- `Self` inside a trait member body is a rigid parameter added to the rigid list, so `formType` produces `RigidType "Self"` and method calls route through `rigidMethod` and the trait bound `selfBoundAsBound` installs. The implementing type is unknown while the trait is checked, so `Self` cannot be aliased to a nominal type there.
- A trait member that carries a body is a default. An implementation that does not provide its own gets it, bound at the target type exactly as an overriding method would be.
- `Self` inside an implementation is its target, formed as any written type is, so the two spellings name one type whatever module declares its arguments and whichever name a built-in type is written by.
- A written method is compared with the scheme of the trait member it provides, in the implementation's own names, by [[Type Check Conform]].
- An inherited default takes the scheme its trait member was declared with — formed once, in the trait module's own names, with `Self` and the trait's parameters rigid — and then all of them are replaced at once: `Self` by the target with the implementation's arguments, and each trait parameter by the argument the implementation's trait reference gives it. `twice` from `trait Holds[T]` is `(Int, Int)` on `impl Holds[Int] for Box`. A default's own parameter that shares a name with one of the implementation's is renamed apart first ([[Type Check Inherit]]). The trait table therefore carries each whole `Trait`, parameters included (#528).
- An implementation that inherits a trait default records an instantiation at its own target, with `Self` and the trait's parameters, because the default is one body written for any type. [[Type Ownership]] refuses that instantiation when the target needs drop (E4011). An implementation that overrides the default inherits no body and records nothing.
- `declareTraitMembers` binds a trait's own members under the trait's name with `Self` rigid, so a call on a parameter bounded by that trait finds them through `methodScheme`'s rigid path.
- `declareBounds` collects the trait bounds a function's generic parameters carry from both the parameter list and the `where` clause, since [[grammar/pudu]] gives them the same meaning; these become the obligations a call must prove.
- A method scheme retains both the implementation's parameter bounds and the method's own bounds.
  Dropping the implementation bounds made `impl[N: Integer] Sequence[N, N] for Range[N]` enforce
  `Integer` inside the method body but not when a caller selected that method, so a floating range
  incorrectly satisfied the protocol.
- `dischargeObligations` proves every obligation a call registered, after the enclosing function's body is checked and while the declaration's own parameter bounds are still in scope. A rigid parameter satisfies a bound its own declaration declared; a nominal type satisfies one through its implementations; an unsolved variable proves nothing and is left alone; `E3012` reports an unsatisfied bound.
- Obligations are deduplicated after substitution is resolved. Two protocol methods may impose the
  same bound through different fresh variables that both settle to `Float64`; the caller made one
  mistake and receives one `E3012`, not one per method inspected.
- `declareBuiltinConstructors` binds `Some`/`None`/`Ok`/`Err` before the module's own declarations, so a module that declares its own `Ok` shadows the binding rather than colliding with it.
- `methodScheme` finds a method on a nominal type through its implementations or on a rigid parameter through the traits its bounds declared, which is what a bound is for. When two or more bounds provide the same member, the lookup is ambiguous and reports `E3013` rather than silently picking the first.
- [[Type Check Coherence]] rejects orphan implementations and duplicate implementation heads after method signatures are collected; general unification overlap remains a separate resolved-type slice. Nothing here silently picks between candidates.
- [[Type Interface]] supplies complete body-free imported method schemes keyed by canonical target and trait identity. They are installed only for traits the consumer placed in scope, before local method signatures are added. Distinct imported or source providers retain separate schemes and mark the shared slot ambiguous for call-site E3013. Same/unknown-provider imported collisions preserve their existing refusal; exact duplicate local heads remain [[Type Check Coherence]]'s E3015 responsibility.

### Linkage

- **Requires:** [[Type Env]], [[Type Interface]], [[Type Formation]], [[Type Value]], [[Syntax Tree]], [[Type Check Inherit]], [[Type Check Conform]], [[architecture/SEMANTICS]].
- **Consumed by:** [[Type Check]].

## Algorithm

Concrete nominal obligations pass their complete resolved type to
[[Type Trait Proof]]. Specialized targets and conditional requirements cannot be erased to
constructor identity. The same proof serves derive field publication.
The queue distinguishes generic-call bounds from dynamic widening. Discharge
both after inference; preserve their E3012/E3032 diagnostics and real source spans.

Form the implementation's target, bind each of its functions under the target's method key with `Self` aliased to the target and with implementation-plus-method bounds retained in its scheme, then bind every trait default the implementation did not override. For a trait, bind its members under the trait's own name with `Self` rigid and retain trait-plus-member bounds. For a function, collect its parameter bounds; at each call site, instantiation registers the obligations the bounds impose; after the body, discharge them by checking the resolved argument type against the trait, through [[Type Trait Proof]] for complete nominal and scoped rigid applications.

## Negative Logic (Prohibited Paths)

- No general unification-overlap checking, dynamic dispatch, associated types or constants, or filesystem/module traversal. Cross-module schemes arrive through [[Type Interface]]; orphan ownership and exact duplicate-head rejection are delegated to [[Type Check Coherence]].

## Edge Cases

- An implementation whose target is not a named type contributes no methods rather than inventing a key.
- A default and an override with the same name bind once, with the override winning, because the override is bound first and the default is filtered out.
- Imported default lookup uses the combined canonical trait table, so the trait declaration and implementation may be owned by different modules.
- A local implementation colliding with an imported visible provider is ambiguous even though local signatures are installed later; binding order is never a dispatch preference.
- An unsolved variable at discharge time proves nothing and is left alone rather than guessed at.
- An `ErrorType` at discharge time is skipped, because the argument's own error already explains the failure.

## Depth

DEPTH 0.55 (MEDIUM). It hides method keying, `Self` aliasing, and default inheritance behind two calls.

## Grill Log

- **Q:** Why not build `Self` from the target's name and its written arguments? **A:** That loses the module that declares an argument, and keeps `Float` where the target is `Float64`, so a correct method was refused (#1449).
- **Q:** Form an inherited default again in the implementing module's scope? **A:** No. An imported trait's default is written in its own module's names: `Std.Iter`'s `map` returns `Mapped[Self, T, B]`, and the importing module need not see `Mapped`. Reusing the member's declared scheme keeps the trait module's resolution and forms each signature once. A local implementation now sees its module's traits and every imported one (`consumerTraits`), with imported defaults known from the interfaces (`consumerDefaults`), and the module's traits are declared before its other signatures so an implementation above its trait still finds the member schemes (#530).

- **Q:** Alias the trait's parameters to the implementation's arguments while forming the default? **A:** No. A rigid name wins over an alias during formation, so `impl [T] Holds[Array[T]] for Wrap[T]` would read the trait's `T` as the implementation's. Forming in the trait's terms and substituting every rigid name at once has no such collision. _Rejected:_ alias insertion (#528).

- **Q:** Where does a method of a built-in type come from? **A:** Only from a declared method: `isMethodKey` answers whether a key is one an imported module's impl provided or one this module declared. _Rationale:_ a built-in type's key has no module in it, so `import Std.Option as Option` put the module's `map` at `Option.map`, and `maybe().map(f)` checked and then failed when run. _Rejected:_ renaming built-in keys, which every impl and qualified call relies on.

- **Q:** Should methods live at module scope? **A:** No; they are keyed by their target type. _Rationale:_ two types may implement the same trait, and a flat scope would make one shadow the other. _Rejected:_ flat method names; a global method table keyed by name alone.
- **Q:** Field or method when both spell the same name? **A:** The method, in callee position only. _Rationale:_ `value.name()` reads as a call, and a field holding a function can still be called by parenthesizing it. _Rejected:_ field always wins, which makes a method unreachable; method always wins, which hides a field.
- **Q:** What should `methodScheme` return when bounds are ambiguous? **A:** `Just (monotype ErrorType)`, not `Nothing`. _Rationale:_ `checkCallee` falls through to `checkExpression` on `Nothing`, which re-enters `rigidMethod` and reports `E3013` a second time. Returning an error scheme keeps the call site typed as an error and stops the duplicate. _Rejected:_ returning `Nothing`, which duplicated the diagnostic; suppressing `E3013` in `rigidMethod`, which would lose the diagnostic for non-call member access.
- **Q:** Can imported methods reuse `Owner.Method` basename keys? **A:** No; keys carry canonical owner identity and member spelling. _Rationale:_ `A.User.show` and `B.User.show` must never collide. _Rejected:_ last-segment owner keys; import-local aliases in method keys.
- **Q:** Infer staticness from uses? **A:** No; from the declaration, so imported traits agree.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check]] · [[Type Check Coherence]] · [[Evaluator]]

## Complete trait evidence

declareBoundsWith forms method bounds with the enclosing rigid parameters as well as method-local parameters. Rigid method selection specializes the trait parameters from its scoped application and Self from the receiver before freshening remaining method parameters. Calls and captured methods share this scheme selection. Obligation discharge proves full applications after zonking subjects and bounds.

Resolved Grill Log: a rigid Holds[Int] receiver returns Int from get; a fresh unrelated trait argument would permit a Bool result the declaration never promised.

Ordinary call obligations use inferBound after body inference. Commit only unique,
complete proposals via ordinary unification; ambiguous evidence reports E3012 with
help to state the missing type argument. Marker and dynamic obligations retain
their prior diagnostic distinctions. Resolved Grill Log: unsuccessful evidence
cannot change caller constraints; successful inference is a separate explicit phase.

traitMethodScheme filters rigid evidence by the explicitly selected canonical
trait before shared bound-member lookup. An explicit qualifier disambiguates two
different traits, but two applications of the same trait remain ambiguous.
Resolved Grill Log: immediate, captured and trait-qualified generic receiver
calls must preserve the same full trait application.

## Bound provider evidence (#743)

An unambiguous rigid-bound receiver member records its canonical trait at the member expression span. Explicit trait-qualified calls already carry the provider and do not record a receiver rewrite. Implementation trait syntax records its canonical identity for installation. Ambiguous or absent bounds record nothing.

Resolved Grill Log: preserve the checker-selected provider through ordinary executable symbols,
including retained methods and receiver aliases. Do not infer a provider from declaration order,
receiver spelling, or runtime type arguments. Existing evaluation order and lending stay intact.
See [[Bound Provider Delivery]].
## Qualified provider schemes (#742)

Preserve receiver schemes separately for each admitted trait provider under a canonical trait/receiver/member key,
separate from the shared receiver/member slot used for ordinary ambiguity checks. An explicit
trait call on a nominal receiver selects that provider-specific scheme, retaining implementation
parameters and bounds. Rigid-bound lookup and receiver checking retain their existing paths.

Resolved Grill Log: two local traits may provide the same member with different result types.
Declaration order cannot change explicit-call typing, and a known receiver must behave like a
literal receiver. Wrong result annotations remain E3001 at the call; plain receiver/type calls
still refuse ambiguity. This restores the existing selected-implementation contract and does not
repair imported declaration collision (#734) or conditional generic dispatch (#735).

## Canonical record owners (#761)

Implementation target syntax records its canonical owner beside the existing canonical trait fact. Do not reduce imported or local nominal owners to their basenames.

Resolved Grill Log: identity comes from the checked declaration, never import order or a basename guess. Preserve observable labels, lexical shadowing, field effects and failure provenance; no runtime filesystem lookup. See [[Canonical Runtime Owner Delivery]].

## Imported providers (#734)

Delegate formed method registration and canonical keys to Method Binding. Distinct imported/source canonical providers coexist and mark call-site ambiguity; same/unknown-provider refusal and coherence stay unchanged. Nominal E3013 help asks Env for actual admitted provider spellings, not graph-wide basenames. Preserve Method key re-exports and keep this module below 500 lines.

Resolved Grill Log: binding identity and admitted source spellings determine provider selection and help; registration order and schemes do not. See [[Imported Provider Delivery]].

Resolved nominal-provider boundary (#734): after derive substitution, a field's
receiver is nominal and its bound-directed provider can no longer be recovered
from its type alone. The final checker already selects an unambiguous visible
method and retains its actual canonical provider in methodProvider. Record that
provider at the member span whenever a registered nominal scheme is selected.
Preserve the builtin isMethodKey guard and missing-member behavior. Reuse the
existing provider-marker lowering; do not re-evaluate a receiver, guess from the
scheme, change runtime registries or copy global provider order into generated
syntax. The Wire/Json derive reproducer currently returns Json.Number to an Int
sum in both evaluators; exact 42/JSON/1 output remains required before completion.
See [[Imported Provider Delivery]].

Resolved static boundary (#734): staticMethodScheme shares method admission and
ambiguity checks without recording receiver-provider facts. A complete static
owner selects its implementation arguments through structural head matching; it
is never lowered to a runtime receiver. Existing static/derive suite cases cover
Array, Option, nested and reordered heads in both evaluators.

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

## Dynamic provider identity (#956)

Resolved Grill Log: a successful dynamic member selection records the
canonical trait identity for execution. The static trait view already
selects that provider. Two traits with the same display name can declare
the same member and be implemented by one concrete type.

## Proven widening facts (#956)

Resolved Grill Log: publish a dynamic widening only after its obligation
succeeds. A structurally matching implementation head alone cannot
supply this proof when its bounds fail.
