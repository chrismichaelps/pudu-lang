---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Semantic/Resolve/Context.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.72
depth_status: DEEP
coupling: 5.0
interface_stability: 0.9
tags: [module, deep]
aliases: [Resolve Context]
---

# Resolve Context

## Purpose

Own the resolver primitives over the pure invocation-local action and state in [[Resolve State]]: scope-frame management, symbol introduction with same-frame duplicate and outer-shadow classification, owner-scoped variant candidate collection, and the value/type name resolution that the [[Name Resolution]] facade walks.

## Interface

### Signatures

```haskell
data ResolverProducts = ResolverProducts
  { producedSymbols     :: ![Symbol]
  , producedReferences  :: ![Reference]
  , producedDiagnostics :: ![Diagnostic]
  }
newtype Resolver a
runResolver     :: Maybe Text -> Resolver a -> ResolverProducts
inScope         :: Resolver a -> Resolver ()
inScopeOver     :: Maybe (Int, Int) -> Resolver a -> Resolver ()
visibleAfter    :: Int -> Resolver a -> Resolver a
bindsAgain      :: Text -> Resolver Bool
replacingFrom   :: Int -> Resolver a -> Resolver a
insideLoop      :: Maybe (Located Text) -> Resolver a -> Resolver a
outsideLoops    :: Resolver a -> Resolver a
resolveLoopTarget :: Text -> Span -> Maybe (Located Text) -> Resolver ()
declareBuiltin        :: Namespace -> Text -> Resolver ()
declarePreludeName    :: Namespace -> Text -> Resolver ()
declareNamed          :: Namespace -> SymbolOrigin -> Visibility -> Bool -> Located Text -> Resolver ()
recordVariantSymbol   :: Text -> Located Text -> Resolver ()
resolveValueName :: Span -> Text -> Resolver ()
resolveExpressionName :: Span -> Text -> Resolver ()
resolveTypeName  :: Span -> Text -> Resolver ()
```

### Governance

- The `Resolver` is a hand-written `State -> (a, State)` monad with explicit `Functor`, `Applicative`, and `Monad` instances. It threads `ResolveState` explicitly so the resolver never mutates shared state and a discarded scope leaves nothing behind.
- `runResolver` is the single exit: it runs the action from a fixed `initialState` and freezes the reversed accumulator lists into the products consumed by [[Name Resolution]]. Diagnostics are sorted through `sortDiagnostics` here, once, so every consumer sees the same ordering without re-sorting.
- Loop labels live on their own stack rather than in the lexical scope, because they are not names: nothing evaluates a label, nothing shadows a value with one, and a label is legal only in the two statements that can name it. The stack runs innermost first, which is the order `break` searches.
- `resolveLoopTarget` reports `E2016` for a `break` or `continue` outside every loop and `E2017` for one naming a label no enclosing loop carries. Both were previously runtime failures; a jump with no loop to act on is not a program that works on some input, so it is rejected before it runs.
- `insideLoop` warns `W2002` when a label repeats one already enclosing it. The program still means something definite — the inner label is nearer and wins — but the outer loop has become unreachable by name, which is a mistake in the making rather than a plan.
- `outsideLoops` clears the stack for a function body, so a closure written inside a loop is not treated as inside it. The closure may outlive the loop entirely, and a `break` in one has nothing to leave.
- `inScopeOver` is `inScope` for a frame with a known extent. Each frame receives an identity and
  its parent's; every introduced symbol records the frame it entered and the offset it is visible
  after. Parameters, locals, pattern and type-parameter bindings are visible after their names, or
  after the offset `visibleAfter` sets while they are declared; every other origin is visible
  throughout its frame. `runResolver` publishes them as `producedScopes`.
- `inScope` pushes a lexical frame for the duration of an action and pops it on exit. A nested scope's declarations cannot leak outward, which is the structural guarantee that makes `let x = x` see the outer binding.
- `declareBuiltin` binds a wired-in name at `BuiltinOrigin` with `Private` visibility; `declarePreludeName` binds a prelude name at `PreludeOrigin`. The origin distinction is what lets a module declaration shadow a prelude name without conflict or warning while a wired-in name is never displaced.
- `declareNamed` is the general introduction path. It delegates to `introduce`, which reports a same-frame duplicate as `E2001` with the earlier declaration attached as a related span, and an outer shadow as `W2001` only when the displaced binding is one the language warns about — a `var`, parameter, import, or type name. An immutable local shadowing another immutable local is silent and legal. So is a binding written in another file, which reaches a module inside a copy of an imported function ([[Expand Template]]): its author had no view of the names it shares.
- `recordVariantSymbol` records the candidate under its declaring type and installs the first bare alias. A repeated variant in that type reports E2001; a different owner adds a candidate without a duplicate-declaration error.
- `resolveValueName` selects the lexical value first. A variant alias with multiple owner candidates reports `E2012` once with every candidate span. Other values resolve normally; an absent value falls through to the type namespace, which is how a qualified path such as `Outcome.Ok` reaches its declaring type. An unresolved value name reports `E2010`.
- `resolveExpressionName` is the stricter value-position operation. It accepts only a value binding;
  a name found solely in the type namespace reports `E2010` with help that it is a type rather than
  recording a reference that evaluation cannot satisfy. Constructor paths keep using
  `resolveValueName`, because their leading type is intentional.
- `resolveTypeName` looks in the type namespace only; an unresolved type name reports `E2011`. There is no value-to-type fallthrough, because a type position never names a value.
- `freshId` is the sole source of `SymbolId` values, so every symbol has a unique identity and every reference points at exactly one symbol.
- A recovered `InvalidDeclaration`, `InvalidExpression`, or `InvalidPattern` never reaches these primitives, so a parse error cannot produce a second resolution diagnostic for the same defect.
- `replacingFrom offset` marks one statement whose binding may replace an earlier binding of the same name. `introduceSymbol` skips the duplicate-declaration diagnostic for an earlier symbol that starts before that offset. `bindsAgain` admits this only in the function named by `runResolver`'s first argument, which is the prompt's session function; an ordinary program keeps the diagnostic.

### Linkage

- **Requires:** [[Resolve State]], [[Scope Model]], [[Symbol Model]], [[Diagnostic Model]], [[Semantic Prelude]], [[Syntax Tree]], [[architecture/SEMANTICS]].
- **Consumed by:** [[Name Resolution]] (the facade that drives the walk).

## Algorithm

`ResolveState` holds three reversed accumulators — symbols, references and diagnostics — plus owner-indexed variant candidates, the scope stack and a monotonic identifier counter. Each declaration or reference call appends to the head of the relevant list; `runResolver` reverses them once at the end. Scope changes go through `modifyScopes`, which applies a `ScopeStack -> ScopeStack` transform to the state field. Name resolution reads the current stack through `lookupCurrent`, which delegates to [[Scope Model]]'s innermost-first `lookupSymbol`.

## Negative Logic (Prohibited Paths)

- No type inference, no trait method selection, no exhaustiveness, no ownership or borrow analysis, no constant evaluation, and no cross-module loading. These primitives resolve names and classify conflicts; meaning that requires types is left to typing.
- No reordering of declarations: the facade decides collection and walking order; this module only records what it is told.
- No partial functions: a pop on an empty stack yields an empty stack, and an unresolved name reports a diagnostic rather than crashing.

## Edge Cases

- A duplicate in the same frame reports `E2001` with the first declaration's span as a related note; a shadow across frames warns `W2001` only for the origins [[architecture/SEMANTICS]] lists, so an immutable-over-immutable shadow is silent.
- Complete candidates are collected before bodies. A selected alias with multiple owners reports E2012; a nearer value shadows it, and qualified selection remains available.
- A value name that is also a type name resolves in the value namespace first, which is why an unqualified variant (a value) and its type (in the type namespace) do not collide.
- A bare type name in an expression is not rescued by the value-to-type fallback used for
  constructor qualification; it is refused before typing so `check` and `run` cannot diverge.
- `ResolverProducts` is produced exactly once per module; a partial run is impossible because `runResolver` runs the full action from `initialState` to completion.

## Depth

DEPTH 0.72 (DEEP). It hides the monad threading, the three accumulators and candidate map, the duplicate-versus-shadow classification, the ambiguity gate, and the value-to-type fallthrough behind a small set of named primitives.

## Grill Log

- **Q:** Should the resolver be a `ReaderT` over `IO`, or a pure state monad? **A:** Pure state monad. _Rationale:_ resolution must be deterministic, total, and free of side effects; a discarded scope must leave no trace, and a pure state value makes that structural. _Rejected:_ `IO`-based resolution; a mutable `IORef` environment with an undo log.
- **Q:** Separate the context/state primitives from the walk, or keep them in the facade? **A:** Separate. _Rationale:_ the facade's responsibility is the walk order and the policy decisions about what each declaration form binds; the state threading and conflict classification are a distinct concern that grew past the facade's clarity budget. Splitting keeps the facade readable and the primitives testable in isolation. _Rejected:_ inlining everything in `Resolve.hs`, which would push the facade past the 500-line delivery limit and entangle walk order with monad mechanics.
- **Q:** Should `runResolver` sort diagnostics, or leave that to the consumer? **A:** Sort here, once. _Rationale:_ the diagnostic model's ordering contract is total and deterministic; sorting at the single exit guarantees every consumer sees the same order without re-sorting or risking divergence. _Rejected:_ deferring sort to [[Name Resolution]] or to [[Compiler Pipeline]].
- **Q:** Should an ambiguous variant resolve to the first declaration seen? **A:** No; report `E2012`. _Rationale:_ picking one silently would make the resolved symbol depend on declaration order, which the two-pass design exists to avoid, and a later refactor would silently change meaning. _Rejected:_ first-wins; last-wins; a warning that still resolves.
- **Q:** Use one permissive operation for value expressions and constructor paths? **A:** No.
  _Rationale:_ a constructor path deliberately starts with a type, while a bare expression must
  produce a runtime value; sharing the type fallback made type-only symbols pass checking and fail
  in evaluation. _Rejected:_ type-to-value fallback in every expression position.

## Variants

- Cross-module resolution replaces the opaque import symbol with a real one; the `Resolver` monad and its accumulators do not change shape, only the `SymbolOrigin` values that reach `introduce`.

## Referenced by

## Canonical generated syntax scope

`withCanonicalTypes` scopes an internal flag read by `canonicalTypesInScope`.
Only the ordinary Impl walk enables it, and only for an Impl carrying generated
provenance from graph elaboration. [[Resolve Canonical]] uses it to recognize
already formed generated qualified paths; ordinary names still resolve normally.
The flag is restored after each implementation, including nested scopes.
Resolved Grill Log: generated targets cannot require new lexical imports, while
authored code must retain import privacy. Reject global qualifier installation
and admitting authored paths based on spelling alone. Concise comments retain
the existing resolver invariants while keeping this state owner below 500 lines.

[[src/Pudu/Semantic/_MOC]] · [[Name Resolution]] · [[Scope Model]] · [[Symbol Model]] · [[Semantics]]

## Reflection and rigid-scope hardening

Reflection import classification is computed once by [[Resolve Reflection]],
including selected names as well as aliases. E2018 is attached once when the
resolved symbol is a Std.Meta import outside a derive. Each reference uses its
actual namespace, so an unrelated value shadow cannot disable a type refusal.
[[Resolve Bindings]] owns the unchanged pattern walk. Repeated loop constraint
subjects bind once; an enclosing type parameter is reused rather than shadowed.

`declareReflectedTypeParameter` checks a Field annotation candidate against the
resolved TypeSpace import and the precomputed reflection set. Only a canonical
Meta import can introduce the annotation's F; aliases, selections and lexical
shadowing obey the same rule as runtime-reflection refusal.

Resolved Grill Log: enforce the restriction on resolved references, not only
member syntax; selected and first-class imports cannot bypass it. Preserve
unknown-name diagnostics and ordinary lexical shadowing.

## Qualifier refusal and state boundary (#470)

[[Resolve State]] owns the pure state record, action instances and initial state; this module retains the abstract facade, scope primitives and sorted products. `declareModuleQualifier` introduces the ordinary ValueSpace import and records its resolved SymbolId. Plain expressions check that identity before accepting a runtime value. E2010 names the namespace and asks for an exported member; no runtime reference is recorded for it.

Resolved Grill Log: track identity in invocation-owned state so selected exports and legitimate local shadows remain values. Both declaration namespaces remain intact. Reflection E2018 takes priority outside derives, with no second E2010; qualified paths still record their references. Failed loaded interfaces remain opaque. See [[Scoped Import Design]].

## Pattern diagnostics

Resolved Grill Log: export the existing `emit` diagnostic accumulator for the
phase-owned [[Resolve Bindings]] helper. Its sorting, invocation ownership and
location contracts are unchanged; no second diagnostic store is introduced.
## Variant namespaces (#766)

recordVariantSymbol :: Text -> Located Text -> Resolver (). Keep candidates by owner, diagnose same-owner duplicates, install the first bare alias only, and preserve ordinary conflicts. Resolve E2012 only for an actually selected variant alias with multiple owners; include every candidate span and permit nearer lexical values.

Resolved Grill Log: declaration identity is owner-scoped; ambiguity belongs at an unqualified use and respects the selected lexical binding. See [[Variant Namespace Delivery]].

Normal value uses retain one lexical lookup; candidate metadata is read only after selecting a variant alias. Resolved Grill Log: admission must not add a second scope walk to every ordinary expression.

## Qualified head identity (#766)

resolveQualifierName selects an actual lexical value normally; a variant alias yields to a known TypeSpace qualifier. Bare value/constructor uses keep ambiguity diagnostics. Reuse the already selected value in resolveSelectedValue.

Resolved Grill Log: an already qualified path must not be refused as a bare variant. Only an alias yields to a known type; ordinary values and import privacy retain their lookup. See [[Variant Namespace Delivery]].

## Imported variant candidates (#775)

Delegate E2012 candidate policy to Resolve Ambiguity. Pass the already selected lexical symbol into refusal; normal single-name resolution retains one scope lookup. Imported ambiguous aliases may yield to a known type qualifier like local variants, while ordinary values retain precedence.

Resolved Grill Log: preserve complete declaring-owner ambiguity at uses across imports, lexical shadows and generated syntax. See [[Imported Variant Delivery]].

Resolved type-head control: imported candidates retain an export-index TypeSpace flag; PathUse preserves C.First.Chosen qualification without admitting ambiguous value fields. Syntactically named member paths preserve head spans. See [[Imported Variant Delivery]].
