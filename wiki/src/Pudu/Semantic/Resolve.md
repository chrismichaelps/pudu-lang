---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Semantic/Resolve.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.84
depth_status: DEEP
coupling: 7.0
interface_stability: 1.0
tags: [module, deep]
aliases: [Name Resolution]
---

# Name Resolution

## Purpose

Resolve every name in a parsed module to a symbol, or diagnose it, producing the symbol table and reference map that typing and ownership consume.

Inside a derive definition, a function literal binds a Meta `Field[T, F]` parameter's F and its `where` subjects rigidly before walking, as a compile-time loop does; this is what a build or collect callback needs. Other literals resolve unchanged.

## Interface

### Signatures

```haskell
data Resolution = Resolution
  { resolutionSymbols :: ![Symbol]
  , resolutionReferences :: ![Reference]
  , resolutionExports :: ![Symbol]
  , resolutionScopes :: !ScopeIndex   -- the frames the walk opened; see [[Scope Index]]
  }
resolveModule :: Module -> (Resolution, [Diagnostic])
resolveModuleWith :: ExportIndex -> Module -> (Resolution, [Diagnostic])
```

### Governance

- Every frame the walk opens is recorded with the source extent a cursor may stand in while inside
  it: a function or closure from its span, a braced block inside its braces, a match arm from its
  span, an `if let` / `while let` / `for` from its pattern through its body, and a type, trait, or
  impl declaration from its span. A `let`, `let … else`, or destructuring `let` becomes visible
  after its statement ends, matching the rule that an initializer sees the outer binding.

- Resolution is lexical, deterministic, and independent of declaration and import order: every module-scope declaration is collected before any body is walked, so a function may call one declared later without a forward declaration.
- Value and type namespaces are separate. A type name and a value name may spell the same word in one scope without conflict.
- A block binding takes effect *after* its declaration, matching [[architecture/SEMANTICS]]: in `let x = x`, the initializer sees the outer `x`, not the one being declared. Functions are the admitted exception and are visible throughout their scope so recursion works.
- Duplicate declarations in one frame report `E2001` with a related span pointing at the first declaration.
- An unresolved value name reports `E2010`; an unresolved type name reports `E2011`. Each is reported at the offending segment, once.
- Only the first segment of a dotted path is resolved. Later segments are field, member, or variant selections whose meaning requires types, so resolution neither invents nor rejects them.
- A plain value expression resolves its head in the value namespace only. The type-namespace
  fallback is reserved for constructor and member qualification, where `Point { ... }` and
  `Shape.Circle` intentionally begin with a type. A bare or called type therefore reports `E2010`
  instead of passing `check` and reaching evaluation as an undefined value.
- Imports never re-export. With no export index, `resolveModule` retains isolated-source opaque imports for compatibility. In a loaded program, `resolveModuleWith` delegates to [[Semantic Interface]]: selections bind only exported namespaces, bare/aliased imports bind one qualifier, and private or absent selections report `E2013`.
- Variants live in their declaring type namespace. A local unqualified spelling resolves while one owner offers it; multiple owners require qualification and report E2012 at the use. Qualified paths such as `Result.Ok` resolve through the type.
- Shadowing a `var`, a parameter, an import, or a type name warns with `W2001`; an immutable local shadowing another immutable local is silent and legal. Borrow-sensitive shadowing rules belong to ownership checking.
- Scope layering follows Haskell's shape: wired-in names from [[Semantic Prelude]] occupy the outermost frame, the implicitly imported prelude module the next, and the module's own imports and declarations the innermost. An inner layer shadows an outer one silently, so a program that imports nothing still resolves `Int64` and a module may still define its own `Drop`.
- `Self` is bound inside a trait or implementation body only.
- A foreign block contributes each declared handle to the type namespace and each function to the
  value namespace under the block's visibility. Signatures therefore resolve their handles through
  the ordinary type namespace, and editor definitions point back to the declaration.
- A recovered `InvalidDeclaration`, `InvalidExpression`, or `InvalidPattern` introduces no symbol and no reference, so a parse error never produces a second resolution error for the same defect.
- An `if let` subject resolves before its pattern binds. The successful bindings occupy one fresh
  frame around the then block only; the else expression resolves outside that frame.
- A `derives` entry resolves as a type reference, and so do a derive's trait and a request's trait
  and target. A derive binds its type parameter rigidly and walks its member bodies, without
  declaring them callable: collection declares nothing for either derive form. A compile-time
  loop walks its source, binds its `where` subjects as rigid loop-local type variables, then
  walks the element type, the bounds, and the body with only the element value bound. The
  subjects are declared by the clause the way a generic header declares its parameters, so
  every position naming them resolves without leaking outward.
  A canonical Meta.Field[T, F] annotation also introduces an unbound F without a
  where capability. The import must resolve in TypeSpace; a same-spelled local
  Field cannot introduce a type parameter.

### Linkage

- **Requires:** [[Semantic Interface]], [[Resolve Context]], [[Symbol Model]], [[Scope Model]], [[Semantic Prelude]], [[Syntax Tree]], [[Diagnostic Model]], [[architecture/SEMANTICS]].
- **Consumed by:** [[Semantic]] and future typing, ownership, and lowering phases.

## Algorithm

Push the builtin frame, collect module declarations and imports into the module frame reporting conflicts, then walk each declaration: functions push a frame with type parameters and parameters bound left to right, type declarations push their parameters, traits and implementations bind `Self`. Blocks push a frame and bind each local after its initializer is resolved. Every resolved name appends a `Reference`; every unresolved name appends a diagnostic. Array and Set expressions walk each written member in source order so names inside collection literals resolve like any other expression context. State threading, scope management, and conflict classification are delegated to [[Resolve Context]]; the facade owns walk order and the policy for what each declaration form binds.

## Negative Logic (Prohibited Paths)

- No type inference or checking, no trait method selection, no exhaustiveness, no ownership or initialization analysis, no constant evaluation, no filesystem loading, and no reordering of user declarations. Cross-module facts arrive only as a pure export index.

## Edge Cases

- A module whose header failed to parse never reaches resolution; the phase runs only on a module the parser admitted.
- Default arguments resolve against parameters declared before them, so `fn f(a: Int, b: Int = a)` resolves and `fn f(a: Int = b, b: Int)` reports `E2010`.
- A pattern binding shadows an outer binding for the arm body only; alternation binds each alternative's names in the same arm frame, and whether the alternatives agree is a typing rule.
- The same arm-local rule applies to `if let`: its pattern bindings cannot escape into else or the
  containing block.
- A generic parameter shadows a module type of the same name for the declaration that introduced it.
- A type and a value may share one spelling; the value wins in expression position. If only the
  type exists, the expression is rejected without disturbing record and variant constructor paths.

## Depth

DEPTH 0.84 (DEEP). One entry point hides collection order, namespace policy, scope construction for six declaration forms, pattern binding, shadow classification, and reference recording.

## Declared attributes

Resolution does nothing with an attribute declaration. Attribute names have their own namespace and bind no value, so no name enters a scope.

## Grill Log

- **Q:** Why does resolution publish its frames instead of tooling rebuilding scope from spans?
  **A:** Resolution is where scope is decided. _Rationale:_ an editor asking what is visible must
  get the answer resolution gives, including shadowing and activation. _Rejected:_ selecting locals
  by declaration offset, which offered a sibling block's `let` and another arm's pattern names.

- **Q:** One pass or two? **A:** Two: collect module declarations, then walk bodies. _Rationale:_ [[architecture/SEMANTICS]] requires order independence at module scope, which a single forward pass cannot provide. _Rejected:_ single-pass with forward declarations; lazy fixpoint resolution.
- **Q:** May local sums share a variant spelling? **A:** Yes; declaration identity includes the owner. _Rationale:_ qualification is required only at ambiguous uses. _Rejected:_ declaration-time rejection, owner selection by order, or admitting ambiguous bare uses.
- **Q:** What happens to the second and later segments of a path? **A:** They are left unresolved by design. _Rationale:_ member and variant selection needs the receiver's type; guessing here would produce errors that typing would have to contradict. _Rejected:_ resolving segments against the module table; rejecting unknown members.
- **Q:** Should a plain expression fall through from the value namespace to the type namespace?
  **A:** No. _Rationale:_ a type produces no runtime binding, so recording it as a value reference
  makes a checked program fail during evaluation. _Rejected:_ preserving the constructor-path
  convenience in ordinary value positions; repairing the divergence in the evaluator.
- **Q:** Error or warning for shadowing? **A:** Warning `W2001` for the origins [[architecture/SEMANTICS]] lists, silence otherwise. _Rationale:_ the rule is stated as a lint that may harden later, and hardening it now would reject valid programs. _Rejected:_ hard error; unconditional warning on every shadow.
- **Q:** Do imports resolve to real symbols? **A:** They become opaque external symbols in both namespaces. _Rationale:_ no cross-module loading exists yet, and treating an imported name as unresolved would flood every real program with errors. _Rejected:_ resolving imports against the filesystem; ignoring imports entirely.
- **Q:** What changes once a program export index exists? **A:** Imports bind authoritative exported namespaces and module qualifiers; the opaque behavior remains only for isolated `runCompile`. _Rationale:_ loaded interfaces make privacy decidable without IO. _Rejected:_ continuing to guess both namespaces; filesystem lookup in resolution.
- **Q:** Does resolution interpret duplicate Set members? **A:** No. _Rationale:_ equality and
  ordering require values and types; resolution only walks every expression the writer supplied.
  _Rejected:_ syntactic duplicate detection.
- **Q:** Bind callback type variables only when the callee is `Meta.build`? **A:** No; resolution has no types. A genuine Meta field annotation is the signal, and ordinary literals have none.

## Variants

- Cross-module resolution replaces the opaque import symbol with a real one once a module graph exists; the reference map's shape does not change.

## Resolved Grill Log for #876

A foreign callback name introduces a type binding and a registration value in
the block's namespace and visibility. Resolve callback parameter and result
types with the same type walk used for foreign function signatures.

## Referenced by

[[src/Pudu/Semantic/_MOC]] · [[Semantic]] · [[Resolve Context]] · [[Symbol Model]] · [[Scope Model]] · [[Semantic Prelude]] · [[Syntax Tree]] · [[Semantics]]

## Reflection and rigid-scope hardening

Reflection import classification is computed once by [[Resolve Reflection]],
including selected names as well as aliases. E2018 is attached once when the
resolved symbol is a Std.Meta import outside a derive. Each reference uses its
actual namespace, so an unrelated value shadow cannot disable a type refusal.
[[Resolve Bindings]] owns the unchanged pattern walk. Repeated loop constraint
subjects bind once; an enclosing type parameter is reused rather than shadowed.

Resolved Grill Log: enforce the restriction on resolved references, not only
member syntax; selected and first-class imports cannot bypass it. Preserve
unknown-name diagnostics and ordinary lexical shadowing.

## Generic bound scope

Generated implementations remain in the definition module's ordinary lexical
frame. Their fully qualified target/type/static-constructor paths have already
been formed by graph elaboration; [[Resolve Canonical]] recognizes those only
within the scoped generated-Impl boundary. Bind generic parameters, Self, value
parameters and locals normally so writable references and lexical shadowing stay
authoritative. No imports or exported bindings are synthesized.
Resolved Grill Log: reuse the module's lexical frame rather than transplanting
unqualified bodies to the request module. Authored implementations, including
macro-generated expressions within them, never enable this boundary.

Bind all generic parameter declarations before resolving any parameter bound.
Self-referential and forward parameter applications therefore resolve within the
header's complete scope. Value parameters and defaults retain left-to-right
activation. Resolved Grill Log: Mapper[F] in F's own bound names that constructor,
not an unresolved module type or a same-spelled outer declaration.

## Generated static owners (#457)

A generated member target holding a nominal type application resolves its owner and arguments
in the type namespace. Authored values and indexes retain their existing walk. Resolved Grill Log:
owner arguments are type references, while generated provenance confines this exception; canonical
and lexical resolution still enforce visibility. The existing source is slightly above the default
size; this bounded repair adds only this namespace case and leaves extraction to a separate slice.

## Qualifier collection (#470)

Both isolated and loaded imports use [[Semantic Interface]] binding projection and one collector. A ValueSpace qualifier enters through `declareModuleQualifier`; all other bindings keep `declareNamed`. Qualified paths and both declaration namespaces remain unchanged. Record field shorthand reads an ordinary runtime value and uses strict expression resolution.

Resolved Grill Log: remove duplicate import projection from this facade; authoritative qualifier identity belongs to [[Resolve Context]], not spelling in the expression walk. Missing interfaces preserve opaque recovery. See [[Scoped Import Design]].

## Variant namespaces (#766)

Collect each variant with its declaring type name. Complete owner-indexed candidates before walking bodies; remove repeatedVariants spelling tally and markAmbiguousVariant pass. Qualified head-only resolution remains unchanged.

Resolved Grill Log: declaration identity is owner-scoped; ambiguity belongs at an unqualified use and respects the selected lexical binding. See [[Variant Namespace Delivery]].

## Imported variant candidates (#775)

Register prepared import candidate maps after binding introduction. Check directly named module members with their selected suffix once; nested/computed targets keep the existing recursive walk. Resolve Ambiguity owns candidate policy and source locations, with no type/runtime inference.

Resolved Grill Log: preserve complete declaring-owner ambiguity at uses across imports, lexical shadows and generated syntax. See [[Imported Variant Delivery]].

Resolved type-head control: imported candidates retain an export-index TypeSpace flag; PathUse preserves C.First.Chosen qualification without admitting ambiguous value fields. Syntactically named member paths preserve head spans. See [[Imported Variant Delivery]].

## Resolved Grill Log for callback byte runs

Walk the callback type without resolving declaration-local extent names as source bindings.

## Resolved Grill Log for callback groups

Resolve each member signature as a type. The foreign checker owns the member segment of a group trampoline projection.

## Resolved Grill Log for Objective-C delegates

Delegate names are published as values through `foreignValueNames`, the same route foreign functions take. The interface carries the handle type and the constructor so importing modules can construct a delegate without seeing the block's declarations.

## Prompt rebinding (#1260)

The compile context names one function whose own statements may bind a name an earlier statement of that function bound. Inside one statement a repeated name is still E2001, and every other function and block keeps E2001. A `:save`d module opens a nested block where a name is bound again, so the saved file compiles.

Resolved Grill Log: rebinding is admitted only in the prompt's function. _Rationale:_ the admission is a property of where the statement sits, so ordinary programs keep the diagnostic. _Rejected:_ a global relaxation of E2001.
