---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Literals.hs"
fidelity: Active
domain: "[[Compiler Pipeline]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.6
depth_status: DEEP
coupling: 2.0
interface_stability: 0.9
tags: [module, performance, lowering, constants]
aliases: [Compiler Literals]
---
# Compiler Literals

`resolveLiterals :: Map Span Text -> Map Span [Type] -> Map Span ProviderSelection -> Map Span OwnerSelection -> Module -> Module` rewrites every integer literal in expression
position into `ResolvedInteger kind value` once, after type checking. The kind is the checker's
answer for the literal's span, else the literal's own suffix, else the platform `Int`; the value is
the parsed number. The evaluator then builds the value directly, with no parsing and no `Map Span`
lookup. A literal the parser cannot read is left unchanged, so the evaluator's own answer for it
stands.

The rewrite is a `GHC.Generics` traversal over the syntax tree that stops at `Located Expression`
holding an integer literal. Only the module handed to the evaluator (`compileModule`) is rewritten;
`compileSyntax`, which tooling reads for positions and text, retains authored literals and selections.
Generated owner annotations lower through `resolveOwnerSelections :: Map Span [Type] -> Module -> Module`.

See [[Compiler Pipeline]] · [[architecture/PERFORMANCE]] · [[Eval Match]].

## Grill Log

- **Q:** Where does `[]` on a type implementing `Std.Index` become a call? **A:** Here, from the key shapes checking recorded: `value[i, j]` becomes `#index(value, key)` and `value[i, j] = item` becomes `#setIndex(&mut value, key, item)`, with the key the single index, a tuple or an array. Arguments run in order, preserving target, indices, item, and every evaluator, the loop kernel and constant folding see an ordinary call. `#` cannot begin a written name (#534).

- **Q:** Why resolve literals ahead of evaluation? **A:** Measured: evaluating an integer literal
  parsed its text (suffix, radix, an `Integer` multiply and add per digit) and looked its kind up in a
  `Map Span`, every time. On a counting loop that was 42% of the time and 31% of the allocation
  (#317). _Rationale:_ a literal's value and kind are fixed once checking has run, so computing them
  per evaluation is work with no answer to change.
- **Q:** Why a new `Literal` constructor instead of caching in the evaluator? **A:** A cache keyed by
  span keeps the `Span` comparison, which compares the source identity first and was itself 12.6% of
  the loop. The constructor puts the answer where the evaluator already is.
  _Rejected:_ a `Map Span Value` built at load time; a lazy field on `IntegerValue` (it would still
  need the checker's kind by span).
- **Q:** Why not also floats and decimals? **A:** Not until a measurement shows them on a hot path;
  the same constructor pattern applies when one does.
- **Q:** Does this change what a program means? **A:** No. The kind is chosen by the same rule the
  evaluator used: checker's kind, then suffix, then `Int`. The equivalence is covered by the program
  suites, which run every literal form through the rewritten module.


`resolveLiterals` takes the static selections too: a recorded reference becomes an explicit type application of every chosen type, in declaration order, and an explicit application's written prefix is replaced by the full list. Types are written with their canonical keys; a rigid parameter keeps its one-segment name.
- **Q:** Add a runtime channel for selections? **A:** No; the existing post-check rewrite makes them ordinary syntax, cached and evaluated like any other.

## Static field owner selection (#457)

`resolveOwnerSelections` lowers only generated complete static owners into ordinary method
applications with the checker-selected implementation and method arguments. Other authored syntax
and integer literals stay unchanged. Use an existing distinct generated owner-application span for
the lowered callee so the printer retains the explicit selection. Executable lowering erases the
owner application only after transferring its complete checked selection. Resolved Grill Log:
expanded code must reparse without introducing a new bracket ambiguity or a new public syntax.

An empty selection map returns the original module without traversal. Resolved Grill Log:
ordinary modules with no static selections do not pay for the additional owner-only projection.

Both projections retain that distinct callee span. Resolved Grill Log: an execution product reused
for printed expansion must retain the same explicit owner selection as an analysis product.

## Bound provider evidence (#743)

resolveLiterals additionally consumes Map Span ProviderSelection provider facts. Only executable receiver member symbols become ::canonical.trait::member; implementation trait type paths become canonical. Authored tooling syntax remains unchanged. These resolved symbols survive ordinary checked-product serialization; no per-call span lookup or fake type argument is introduced.

Resolved Grill Log: preserve the checker-selected provider through ordinary executable symbols,
including retained methods and receiver aliases. Do not infer a provider from declaration order,
receiver spelling, or runtime type arguments. Existing evaluation order and lending stay intact.
See [[Bound Provider Delivery]].

## Canonical record owners (#761)

Executable record constructor paths and implementation target paths retain the canonical checker owner through the existing post-check fact projection. Tooling syntax and authored spans remain unchanged.

Resolved Grill Log: identity comes from the checked declaration, never import order or a basename guess. Preserve observable labels, lexical shadowing, field effects and failure provenance; no runtime filesystem lookup. See [[Canonical Runtime Owner Delivery]].

Resolved Grill Log: use an independent owner-fact map and rewrite an implementation target at its structural Impl field; trait and target may share a generated span. Generic type walking must not substitute a concrete owner for a trait provider.

Resolved Grill Log: a named-field sum variant carries VariantOwner independently
of concrete record identity. Its executable descriptor retains canonical owner,
short variant label and declared fields; authored tooling paths stay unchanged.

## Qualified concrete methods (#763)

A checked concrete type-member owner fact rewrites only the executable target to one canonical name symbol, preserving member/span and existing type applications. Authored tooling syntax stays unchanged; receiver-bound provider symbols retain their existing projection.

Resolved Grill Log: known concrete identity, lexical admission, module-export priority and provider ambiguity must agree for called and retained methods. See [[Qualified Record Method Delivery]].

## Constructor pattern ownership (#761)

Project resolved positional ConstructorPattern owners into one internal canonical owner/tag path symbol only for executable syntax. Recurse into payload patterns; authored tooling paths and owner-only printable projections remain unchanged.

Resolved Grill Log: preserve declaration identity through checking, executable projection and usefulness; no per-match span lookup. See [[Constructor Pattern Owner Delivery]].

## Record pattern identity (#761)

Project checked ordinary RecordPattern paths with owner facts into one canonical owner symbol only in executable syntax. Preserve fields/rest/spans and recurse into nested patterns; named sum payloads without record facts retain their existing representation.

Resolved Grill Log: canonical identity and subject-sensitive refutability must agree before evaluation. See [[Record Pattern Owner Delivery]].

## Named sum publication (#761)

Project VariantOwner constructors to ::sum::/owner/label/declared-fields and named patterns to ::sum::/owner/label. Concrete projections remain restricted to ConcreteOwner. Tooling syntax stays authored.

Resolved Grill Log: carry checked owner and field order through syntax; preserve authored effects, diagnostics and cache identity. See [[Named Sum Publication]].

## Checked constructor values (#766)

In executable syntax only, a VariantOwner fact on a NameExpression or MemberExpression becomes an empty RecordExpression with the unspellable ::constructor::/owner/label descriptor. This is an owned positional constructor value, not a namespace lookup. Preserve spans and authored tooling syntax; ordinary ConcreteOwner/provider rewrites stay separate.

Resolved Grill Log: checked canonical identity must survive lowering even when a type and a bare variant share text. No runtime owner inference or source syntax change. See [[Variant Namespace Delivery]].

Resolved #734 qualifier contract: retain exact admitted name lookup separately from preferred diagnostic spellings; successful explicit self-taking trait calls publish their canonical qualifier through the existing member owner-fact projection. Preserve argument order and static-member behavior. See [[Imported Provider Delivery]].

Resolved #734 nominal-member contract: unambiguous nominal selections also supply existing provider facts, including concrete fields after derive expansion. The unchanged marker projection must preserve their lexical provider rather than global runtime installation order. See [[Imported Provider Delivery]].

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

Resolved shape boundary (#735): type projection retains nominal/rigid applications,
references, tuples, functions, dynamic traits and capability wrappers recursively.
Only unresolved/error types become invalid syntax; no alias argument reordering
is reconstructed from authored syntax.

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

## Resolved Grill Log for foreign declarations

Walk callback fallback literals with the existing traversal. Class names,
selectors, group names and extent relations are declaration metadata and
carry no expression literals.

## Resolved Grill Log for Objective-C delegates

Literal rewriting has instances for delegate syntax, so delegate declarations pass through the same rewrite as the other foreign forms.

## Ownership moves (#1028)

`resolveLiterals` takes the checker's move-span set. A marked bare local is wrapped in `UnaryExpression "::move"`, and a field shorthand `{name}` becomes the same marked local, so the engines see the move where the reader wrote the use. The operator is not source syntax.

Resolved Grill Log: rewriting the settled syntax keeps a cache hit identical to a fresh check; the traversal does not guess a move from a name or a call shape.

## Referenced by

[[Static Field Selection Repair]] · [[Std Views Delivery]] · [[Bound Provider Delivery]] · [[Canonical Runtime Owner Delivery]] · [[Constructor Pattern Owner Delivery]] · [[Qualified Record Method Delivery]] · [[Record Pattern Owner Delivery]] · [[Implementation Witness Delivery]] · [[Named Sum Publication]] · [[Cache Persist]] · [[Compiler Pipeline]] · [[Compiler Literals Spec]] · [[Compiler Lower Method]] · [[Program Compiler Module Map]] · [[Eval Match]] · [[Syntax Tree]] · [[Ownership Marks]] · [[Type Boundary]] · [[Type Check Subscript]] · [[Std Index]]
