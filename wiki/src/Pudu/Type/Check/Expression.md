---
type: module
path: "@root/src/Pudu/Type/Check/Expression.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.7
depth_status: DEEP
coupling: 6.0
interface_stability: 0.75
tags: [module, deep]
aliases: [Type Check Expression]
---

# Type Check Expression

Compile-time loop bounds validate through [[Type Check Bound]] under their fresh
rigid field parameters. Invalid bounds withhold the loop body while retaining
source/element checks. Resolved Grill Log: a malformed capability cannot become
an abstract assumption merely because no concrete request exists yet.

## Purpose

Decide what an expression's type is.

After a general call's type is known, `checkStaticArguments` from [[Type Check Static]] runs over its arguments. It refuses, with `E3103`, any argument of a `@static_function` constructor that is not a module-level function's name.

In derive checking, a call whose callee is a field callback is checked by `checkBuildCall`. A generated multi-segment name naming a canonical variant is typed as that variant's constructor even when the defining module does not import its owner.

## Interface

```haskell
data CheckSurroundings = CheckSurroundings
  { aroundBlock          :: DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
  , aroundDiscardedBlock :: DeclaredTypes -> [(Text, Int)] -> Located Block -> Checker Type
  , aroundAgainst        :: DeclaredTypes -> [(Text, Int)] -> Type -> Located Expression -> Checker Type
  , aroundParameter      :: DeclaredTypes -> [(Text, Int)] -> Located Parameter -> Checker Type
  }

checkExpression :: CheckSurroundings -> DeclaredTypes -> [(Text, Int)] -> Located Expression -> Checker Type
```

### Governance

- An expression contains blocks and blocks contain expressions, so **one of the
  two directions has to be an argument rather than an import**. This is that
  direction — the same shape [[Parser Expression]], [[Type Check Call]], and
  [[Type Check Record]] already use for their own recursion.
- The record carries exactly three things, and each is decided where statements
  and declarations are: a block's type is the statements in it, a value checked
  *against* an expected type may push that type inward, and a function literal
  binds parameters. Nothing else was needed, which is why nothing else is there.
- **Every expression's type is recorded**, both for a use of a name and for the
  name that introduces one. An editor asked about `text` in `let text = "hello"`
  has to be answered about `text`, and a reader points at the place a name is
  introduced at least as often as at a use of it.
- A literal is given the kind inference settles on rather than the kind it was
  spelled, which is what makes a declared width hold for a value that did not
  come from a suffixed literal.
- `if let` checks its subject once, looks through a borrow exactly as `match` does, binds the pattern
  in a fresh then-branch type scope, and unifies its branch values exactly as ordinary `if` does.
  Without else it has unit type. No separate pattern checker exists for this form.
- An assignment's target, a `&mut` argument, a call's loans, a captured name, and a type application's
  arguments are handed to [[Check Place]]; a call admits its own `&mut` arguments before checking them
  and compares its loans with the callee's parameter types before unifying them.
- A non-empty `SetExpression` unifies all member types and produces `Set[T]`. The empty form creates
  one local inference variable; expected-type contexts may determine it before a statement boundary.
- A compile-time loop that reaches checking is `E3090` outside a derive definition, where
  instantiation has nothing to unroll. Inside one it checks generically: the `where` subjects bind
  rigid, the element binds at its ascribed type, and the body checks under both.
  Its source checks before the element is bound. Ordinary sources must have
  Array[Element] type; canonical Std.Meta.Fields[T] and Variants[T] validate
  their descriptor and owner through [[Type Check Reflection]]. An unbound F in
  canonical Field[T, F] binds rigidly even when no capability is required.
  The source check is mandatory even in an unused derive. New rigid subjects
  are deduplicated, enclosing identities and bounds persist, and local obligations
  discharge before those bounds are restored. The binder retains error poison on
  a source mismatch so body uses do not repeat the same defect.

- Branches of `if`, `if let`, and `match`, and the elements of arrays and sets, are joined through `joinTypes` of [[Type Check Expression Control]], so a disagreeing one is reported where it is written.

### Linkage

- **Requires:** [[Type Env]], [[Type Formation]], [[Type Unify]], [[Type Check Rule]],
  [[Type Check Call]], [[Type Check Record]], [[Type Check Method]],
  [[Type Check Pattern]], [[Type Check Safety]], [[Type Check Iteration]],
  [[Type Exhaust]], [[Type Check Expression Control]].
- **Consumed by:** [[Type Check]], which ties the knot.

## Algorithm

Dispatch on the expression, ask the closed rules in [[Type Check Rule]] for the
ones with a fixed shape, and reach blocks, pushed-down types, and parameters
through the record.

## Negative Logic (Prohibited Paths)

- No declaration or statement checking, and no importing [[Type Check]] — the
  record is the path back, and importing would make the cycle real.
- No deciding what a declaration owes about itself; that is [[Type Check Signature]],
  which runs before any body is looked at.

## Grill Log

- **Q:** Which `[]` goes through `index`? **A:** One whose target's settled type is a declared type or a type parameter ([[Type Check Subscript]]); built-in targets keep their rules, and several indices on one are `E3115` (#534).

- **Q:** Why a record rather than moving blocks here too? **A:** Because that
  trades one module over the limit for another. _Rationale:_ statements, blocks,
  and pushed-down checking are about six hundred lines together with expressions,
  so the cut has to fall between them, and then something has to cross the gap.
  _Rejected:_ one large module; an `hs-boot` file, which hides the cycle rather
  than stating it.
- **Q:** Why does the record carry `aroundParameter`? **A:** Because a function
  literal binds its parameters and a parameter's type is formed where
  declarations are. _Rationale:_ it is the only part of a lambda that is not an
  expression. _Rejected:_ duplicating the binding here, which would put one rule
  in two places.
- **Q:** Default an empty Set's element type here? **A:** No. _Rationale:_ expression inference must
  first let annotations, arguments, and returns constrain it; a boundary diagnostic is more honest
  than a type chosen without evidence. _Rejected:_ `Int`, unit, or an implicit bottom element.
- **Q:** Why decompose match arms, lambdas, and loop control into `Pudu.Type.Check.Expression.Control`?
  **A:** To satisfy file length contracts (< 500 lines) and isolate sub-expression scope and branch checking
  from expression AST dispatch. _Rationale:_ arms, closures, and loops represent distinct control-flow boundaries
  that can be checked via parameterised runners without cyclic dependencies.
- **Q:** Require the defining module to import every target? **A:** No; generated constructions name owners canonically.

## Resolved Grill Log for #877 — Direct nullable loans

Permit a nullable foreign signature in direct callee position. Reuse the ordinary reference type for present arguments, and contextualize a bare None only at the declared positions.

Resolved Grill Log (#1277): call arguments are paired with their written spans before the call is typed. _Rationale:_ the written span is the only place a mismatch can be shown where the reader wrote it. _Rejected:_ recovering spans from the parameter list.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check]]

## Complete trait evidence

Compile-time loop where bounds are formed under enclosing and fresh loop-local parameters and retain their full trait applications.

Resolved Grill Log: fields bounded by a generic trait must not receive arbitrary trait arguments during generic derive checking.

## Static field owner selection (#457)

Delegate explicit method applications on a selected nominal owner to [[Type Check Call]] before
the ordinary dotted-name application path. That path retains existing type argument count, kind,
bound and inference checks. Resolved Grill Log: method-local arguments cannot overwrite the owner's
implementation selection; the settled full selection still uses ordinary literal elaboration.

## Lexical member admission (#471)

A dotted explicit type application whose first name is a nearer local cannot select an unrelated imported function. Route it through the existing E3028 expression-application refusal and check its actual receiver. Bare local function names and explicit nominal type owners retain current behavior. Resolved Grill Log: repair the qualification bypass without silently introducing a new generic receiver-method surface.

## Visible qualified constructors (#717)

Authored qualified names and member chains are tested as complete constructor paths before
recursing into their intermediate type owner as a value. Reuse [[Type Check Pattern]]'s
`canonicalVariant` metadata and fresh parameter instantiation. A nearer lexical value head
withholds namespace selection; ordinary functions/fields/methods retain their existing path.
Named-field variants retain E3034 in value/call position. Generated canonical paths retain their
existing origin-qualified admission. Result types are real nominal sums, never silent ErrorType.

Resolved Grill Log: do not evaluate or type an intermediate `Module.Sum` as a value when its
complete path names a visible constructor. Do not search the global bare variant table or bypass
lexical shadowing, missing members, exported-type visibility or named-field construction rules.

## Constructor pattern ownership (#761)

Pass the current DeclaredTypes to checkExhaustive so usefulness resolves constructor identity in the same scope as pattern typing.

Resolved Grill Log: preserve declaration identity through checking, executable projection and usefulness; no per-match span lookup. See [[Constructor Pattern Owner Delivery]].

## Named payload field ownership (#761)

Consume qualified constructor admission directly; ordinary namespace member lookup owns exported named-payload refusal. Remove the global member-basename precheck, preserving generated constructor admission.

Resolved Grill Log: field names and payload types come from one resolved owner/variant key. No runtime representation or field evaluation order changes in this partition. See [[Named Payload Field Delivery]].

## Checked constructor values (#766)

Pass the generated constructor reference span to canonicalVariant so generated full-owner references retain their checked constructor identity.

Resolved Grill Log: checked canonical identity must survive lowering even when a type and a bare variant share text. No runtime owner inference or source syntax change. See [[Variant Namespace Delivery]].

## Parameter-qualified methods (#782, #735)

parameterStaticCallee selects a simple lexical rigid type parameter's member
through methodScheme before namespace fallback, unless a nearer ordinary value
head shadows it. Retain provider facts at the inner member span; instantiate
written or inferred method parameters at the whole application span through
instantiateWith. Missing members report positioned E3005; ambiguity and complete
bound/result/argument checking use the shared scheme path. Expression selection
uses the same helper for called, retained and explicitly applied members.
Resolved Grill Log: T.member must not fall through as ErrorType or flatten to
an unbound T.member value key. Self specializes from the bound's receiver;
method-local parameters remain real parameters and publish ordinary selections.

## Written type-argument facts (#846)

`TypeApplication` records the formed written arguments as a tuple at
`typeArgumentsKey spanValue` after checking them, before the target is
selected. Lowering reads that fact so a callee can bind a parameter its own
signature never mentions. Resolved Grill Log: the written list is a fact of
the application, not of the selected scheme; an empty key keeps it out of
source-position lookups and leaves every existing selection unchanged.

## Resolved Grill Log for a group constructor

Check a group argument as a nominal record and project the required handler types in declaration order. Retain the actual record type for lowering.

## Discarded block routing (#1145)

`CheckSurroundings` carries `aroundDiscardedBlock` beside `aroundBlock`. Loop bodies (`while`, `while let`, `loop`, `for`) and the `then` branch of an `if` / `if let` without `else` route through `aroundDiscardedBlock` so a trailing non-mutating collection call reports `W3002`. An `if` / `if let` with `else` continues to use `aroundBlock` because its branch value is read.

Resolved Grill Log: keep discarded-block routing in `CheckSurroundings` rather than inspecting the AST after `aroundBlock`, so the warning fires inside the block's scope without duplicating scope handling.

## Argument checking (#1255, #1256)

Calls check their arguments through [[Type Check Argument]], so a function literal passed to a call can take its parameter types from the callee's declared input types.

Resolved Grill Log. The argument order is decided per call from the callee's declared types and the call's other arguments, never from the caller's context.
