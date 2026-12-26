---
type: module
path: "@root/src/Pudu/Type/Check/Rule.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Check Rule]
---

# Type Check Rule

- **A call's requirement is answered here, once.** Every callee reaches `callType`, whatever
  spelling found it — a name, a module qualifier, an alias, a variable holding the function, a
  parameter it arrived as. Checking here rather than at the name is what makes a stored or passed
  function carry its requirement, and it is why there is one check instead of one per spelling.
- **An empty set is the blanket form.** A declaration that said `unsafe` and named nothing asks only
  that some region be open, and that is the empty set rather than the absence of one; an ordinary
  function has no set at all.

## Purpose

Own the closed operator, call, member, and index rules for [[Type Check]].

Captured nominal and rigid-bound methods use [[Type Check Receiver]] exactly as
immediate calls do: self unifies before it is removed, and default arity survives.

### Governance

- A range's two ends **meet each other before either meets `Int`**, so a range written between two
  values of one wrong type is one mistake and one diagnostic rather than the same complaint about
  each end. Its type is `Range[Int]`: that is the type an index is, and therefore the type a range is
  useful at.

- Indexing by a number reads one element and indexing by a range reads a stretch, and the index
  decides which. A stretch of an array is an array, of text is text, of bytes is bytes; a tuple is
  refused, because its members may differ and the type of a stretch of one depends on which stretch
  — a number the checker does not have.

- Binary `in` requires `left : T` and `right : Set[T]`, returning `Bool`. This closed operator rule
  deliberately does not search methods or trait implementations.

- A shift's count is a **position, not a second operand of the same type**. It answers "how far",
  which is the same question whatever the value's width is; requiring the two to match would mean
  writing `1u8 << 3u8` and would make a generic shift over the integer family impossible to write.

- A tuple is indexed by a **literal** position. Its members have different types, so the position
  must be known when the type is decided; it was not, and `(Int, Str)[1]` reported `Int` while the
  value was text — a type the checker guaranteed and the program did not have. `E3027` reports a
  computed or out-of-range position.

- `Char` carries exactly one built-in method, `code`. Classification — digit, letter, whitespace —
  is `Std.Char`'s work in the language, where the answer can be read and argued with. Building it
  into the compiler would settle Unicode questions the compiler is not yet equipped to answer, and
  would settle them invisibly.

- `Str` carries a closed set of built-in methods, typed exactly, for the same reason `Array` does:
  a method whose semantics the compiler knows can be given a precise type, and an unknown one is
  reported rather than dispatched. This includes `escapeHtml() -> Str` alongside length, indexing,
  slicing, and transformation operations.
- Every text method answers with a **new** value rather than changing its receiver. That is why
  `Str` needs no mutable form, and why the same `W3002` that catches a discarded array result
  catches a discarded text one.
- `indexOf` answers `-1` for absent rather than `Option[Int]`, matching the array method of the
  same name. One vocabulary answering two ways would be worse than either answer; `Std.Text.find`
  provides the `Option` form for callers who want to match on it.

- Indexing follows a borrow rather than rejecting it. Every language with both reads through a
  reference, and requiring `(*items)[0]` would make every function taking `&Array[T]` — which is
  every function that does not want to copy one — read worse than the version that copies. The
  borrow's own mutability is unchanged by reading through it.

- Every rule is the one [[grammar/pudu]] states for that construct; nothing here invents a coercion the language does not have.
- A name is instantiated at every use, so a declared generic serves several types without leaking one use's solution into another.
- An instantiation records the type chosen for every parameter of the scheme, `Self` included. A trait member's receiver is a type parameter like any other, so one body written for `Self` cannot hold a value needing drop; [[Type Ownership]] refuses that instantiation.
- A shape the rules cannot type produces a diagnostic naming the type it found, never a silent error type without explanation.
- These rules never recurse into sub-expressions; the walk in [[Type Check]] owns that, which is what keeps the two modules free of a cycle.
- Qualified value paths are looked up in full rather than by final segment. Trait and concrete-receiver method lookup use canonical `NominalId` keys, keeping same-basename declarations in different modules distinct.
- `qualifiedMemberType` recognizes the parser's module-dot-value shape and, after excluding a nearer local head, instantiates the full qualified binding before ordinary field/method dispatch. `enclosingReturnType` reads the current function signature, and `tryType` owns the closed `Result` propagation rule.
- `callType` normalizes an asynchronous function's already formed surface result into `Task[success, failure]`: `Result[S, E]` supplies both channels and every other `T` becomes `Task[T, Never]`. [[Type Check]] requires complete async signatures before this closed rule is reached. `awaitType` accepts only a `Task`, yields its success channel, and routes a non-`Never` failure through the enclosing async function's `Result` declaration.
- `literalType` decodes integer text through [[Integer Literal]] and registers a deferred checker constraint instead of returning hard-coded `Int`. Unary negation updates that constraint's mathematical value before fit checking, so `-128i8` is admitted while `-129i8` and `-1u8` are rejected.
- Prefix `*` reads through a borrow: `*r` has the referent's type when `r` is `&T` or `&mut T`, an unsolved operand is constrained to a shared reference, and anything else reports `E3020`. There is no implicit conversion in either direction, because [[architecture/SEMANTICS]] admits no general subtyping in v1.
- Floating text decodes through [[Float Literal]]. Unsuffixed/`f64` values are `Float64`, `f32` is `Float32`, and overflow reports `E3019` before an infinity can enter evaluation; no contextual narrowing is invented.

- **A variant that named its payload is refused where a value was wanted** (`E3034`). Its constructor stays bound so the name still resolves — the reader gets this message rather than `undefined name` — but every use of it as a value is the mistake, whether written bare, written through its type, or stored in a binding and called later.
- The refusal is asked once, by `namedVariantAsValue`, using the resolved binding or constructor type. Bare names and namespace bindings check here; complete qualified sum constructors check in [[Type Check Pattern]]. Callee short-circuiting preserves one E3034.
- `namesType`, `declaresVariant` and `typeMemberHelp` are exported so record construction reports a missing variant the same way (refs #1172).

- **This is over the 500-line default deliberately.** It is a table of closed rules — the operator types, the built-in method types, the literal types — thirty-seven of them, none over about forty lines, sharing nothing but the shape of the answer. Cutting it in half puts half a table in each of two files, which is harder to read than one table and no easier to change. The limit is there to stop a module holding several subjects; this one holds a list.

- **Bitwise operators are typed apart.** `|`, `&` and `^` dispatch to [[Type Check Bitwise]] before the shared unify fallthrough, so a `Bool` or other non-integer operand is `E3119` and never reaches the backends, which previously stopped at run time with `E7001`.

### Linkage

- **Requires:** [[Float Literal]], [[Integer Literal]], [[Semantic Prelude]], [[Type Env]], [[Type Unify]], [[Type Value]], [[Syntax Tree]], [[Type Check Bitwise]].
- **Consumed by:** [[Type Check]].

`instantiate` is `instantiateAs True`. `instantiateAs :: Bool -> Span -> Scheme -> Checker Type` records the instantiation when its Bool is True, keyed by the reference's span, with the type chosen for each parameter in the scheme's order. `instantiateWith`, which takes caller-written type arguments, records too. The constructor branch of `bindingType` calls `instantiateAs False`, so a constructor records nothing. `chosenTypes` leaves out the `Self` parameter, which is a trait member's receiver and is handled by the receiver move rules.

## Algorithm

Scheme instantiation and rigid member substitution use [[Type Substitution]],
preserving nested function default arity and unsafe requirements.

Dispatch on the operator, the receiver's type, or the pattern's shape, unifying against what the construct requires. A `NominalType "Array" [element]` receiver routes to `arrayMethodType`, which returns the function type for each built-in array method (`length`, `get`, `indexOf`, `contains`, `push`, `pop`, `insert`, `remove`, `slice`, `reverse`, `map`, `filter`, `reduce`), threading the element type through higher-order methods so `map` and `filter` type-check correctly.

## Negative Logic (Prohibited Paths)

- No expression recursion, no trait lookup, no numeric promotion, and no exhaustiveness reasoning. Literal fitting is a constraint owned by [[Type Env]], not an implicit conversion.

## Edge Cases

- An unsolved receiver produces a fresh variable rather than a diagnostic, so a member access on a not-yet-known type is not prematurely rejected.
- When two or more trait bounds provide the same member on a rigid receiver, the call is ambiguous and reports `E3013` rather than silently picking the first trait.
- An array method on a `NominalType "Array" [element]` receiver returns the method's built-in function type without consulting the trait or declaration table, because array methods are wired into the evaluator, not declared in user code. An unrecognized method name reports `E3005`.
- `.await` outside an async function reports `E3016`; `.await` applied to a non-task reports `E3017`. A failing task awaited in a function without a compatible `Result` carrier uses the existing failure-propagation `E3011` contract.
- A finite float spelling that converts to infinity at its selected width reports `E3019` at the literal with help to choose a wider type or smaller value.

## Depth

DEPTH 0.50 (MEDIUM). It isolates the closed rules from the walk that applies them.

- **A type is written before a dot for one thing: a variant it declares.** A member it does not have
  is refused where it is written. That case was silent, because the check for a module's missing
  member fires only when something already binds beneath the qualifier — and nothing binds beneath a
  type that declares no variants. So `Int.toInt32`, `Thing.missing`, a variant that does not exist,
  and a module that was never imported all compiled and died where they ran.
- The same membership test includes the implicit prelude's type-only names. `Sync.cell` without an
  import is therefore a member on the prelude trait `Sync`, not a module access that may be deferred;
  it receives the same `E3034` as a member written through a wired-in or locally declared type.
- **A type that shares its name with a standard-library module is usually that module unimported.**
  For `Bool`, `Bytes`, `Char`, `Decimal`, `Map`, `Option`, `Result`, and `Set`, the `E3034` help names
  the import (`import Std.Result as Result`) instead of explaining variants; every other type keeps
  the variant help. `typesNamingModules` is that list, and a program spec checks that
  `test-fixtures/stdlib/TypesNamingModules.pudu` imports exactly those modules under those names and
  compiles without a diagnostic.

## Grill Log

- **Q:** Why not search the program's methods at run time? **A:** Because the answer would depend on modules the reader never imported and could differ from the checked type. _Rationale:_ checking records which trait answers and the engines read that name, so each engine computes what was checked. _Rejected:_ a run-time lookup of every method the program declares under a built-in name.
- **Q:** How does `namespaceMemberType` find `Shape.Dot`? **A:** By the written key, and failing that by the canonical key of the type the qualifier names in this module, which is where variants are bound (#536).

- **Q:** Type membership by calling `Set.contains`? **A:** No. _Rationale:_ surface operators are
  typed in the closed operator table, and a synthetic method call would give different spans and
  accidentally invite general method-based overloading. _Rejected:_ desugaring through member
  lookup.

- **Q:** Why does the constructor stay bound when it can never be used? **A:** So the diagnostic can say what is wrong. _Rationale:_ unbinding it makes `Circle(2)` an undefined name, which is true and tells the reader nothing about the spelling that would work. _Rejected:_ removing the binding; binding it to the owner type.
- **Q:** Why not inline these into the walk? **A:** The walk would exceed the reviewable size, and these rules are the part a reader checks against the grammar. _Rationale:_ they are a table, and a table is easier to audit alone. _Rejected:_ inlining; a generic operator-table abstraction.
- **Q:** Nest an async `Result[S, E]` as `Task[Result[S, E], Never]`? **A:** No; normalize it to `Task[S, E]`. _Rationale:_ the failure channel is part of the task contract and `.await` propagates it exactly once. _Rejected:_ nested carriers; erasing the failure as `Never`.
- **Q:** Should `callType` guess channels for an unresolved async result variable? **A:** No; async declarations are complete contracts before calls are typed. _Rationale:_ a later `Result[S, E]` solution cannot retroactively split a previously guessed `Task[result, Never]`. _Rejected:_ declaration-order-dependent normalization; deferred ad-hoc rewriting.
- **Q:** Give every integer literal `Int` here? **A:** No; register a fresh literal variable and let context solve it. _Rationale:_ the checker must admit every declared width without inventing conversions, and only the constraint finalizer has both the selected type and mathematical value. _Rejected:_ eager `Int`; numeric widening hidden in unification.
- **Q:** Defer floats like integers? **A:** No; unsuffixed float syntax is explicitly `Float64` and `f32` is the visible narrowing operation. _Rationale:_ unlike exact integers, a decimal-to-binary conversion already chooses precision and can lose information. _Rejected:_ contextual `Float32`; silently narrowing an unsuffixed literal.
- **Q:** Treat an implicit-prelude type as an unknown module when a member follows it? **A:** No.
  _Rationale:_ resolution already identified the type and the checker can name the precise mistake;
  pretending it might be a module recreates the check/run divergence. _Rejected:_ silent fallback;
  a generic missing-export diagnostic.
- **Q:** Why type `escapeHtml` in the core type checker rather than in `Std.Html`? **A:** `escapeHtml` is wired as a zero-argument built-in method on primitive `Str` values returning `Str`. Typing it in `stringMethodType` ensures that `.escapeHtml()` is recognized statically across all modules and in standard library implementations without circular dependencies.

- **Q:** Type `sortBy`? **A:** `fn(fn(T, T) -> Bool) -> Array[T]`. _Rationale:_ the comparison says
  whether its first argument goes before its second, as [[Std List]] always has.
- **Q:** Suggest the bare name whenever the environment holds it? **A:** No. _Rationale:_ the
  checker's environment holds other modules' declarations by bare name, so `ByteSeq.sha256Hex`
  suggested a name the resolver then refused (#415). Only a prelude value is suggested.
- **Q:** Record a trait member's `Self`? **A:** No; the owner the call names settles it.
- **Q:** Why are constructors and `Self` not recorded? **A:** A constructor keeps what it is given whole, so the instantiation does not discard a value needing drop. `Self` is the receiver, which the move rules already track. _Rationale:_ recording either would ask the instantiation check to decide something the move rules decide at the use.

- **Q:** Why is `|`, `&` or `^` on two `Bool` values refused rather than admitted as logic? **A:** Bitwise operators take integers only, and the refusal is a typed `E3119` at the operator. _Rationale:_ the checker admitted `Bool` before and both backends then stopped at run time with `E7001`, so a program checked and failed later. The help names the logical operator to write (`||`, `&&`, or `!=` for exclusive or). The rule lives in [[Type Check Bitwise]] because this module is over the reviewable size. _Rejected:_ admitting `Bool` in the bitwise table; a generic operator-overloading hook.

## Carrier of `?` in function literals (#678)

`tryType` reads the carrier from the enclosing result. When that result is still an unsolved
variable, as in a short lambda whose expected type is unified only after its body, an operand
already typed `Option[T]` makes the result `Option[_]` and yields `T`; any other operand keeps
the `Result` default. A declared result still decides alone. Grill Log — **Q:** Add bidirectional
checking for literals instead? **A:** That is a larger checker change; reading an already-known
operand carrier removes a case that could only fail, and changes no program that checked before.

## Tuple parts and array items (#1408, #1409)

A tuple's `first` and `second` are checked as its parts, and a missing part is `E3005` (#1408). `first` and `last` join the built-in method names, and `at`, `first` and `last` on an array are typed as answering `Option` of the element (#1408).

A method a trait declares for a built-in type, under a built-in method name, is checked by `declaredOnBuiltin`: it asks whether the program declares `Type.member` for a built-in nominal type with a provider in scope, and if so the call is typed by `methodType`. `methodType` records the provider with `recordProvider`, so checking writes the trait into the member's name. Where no such trait is in scope, the plain built-in name keeps its built-in type (#1409).

Resolved Grill Log (#1277): a call's arguments carry the place each is written, and `?` in a prompt entry uses a fresh carrier when the function result is the entry's. _Rationale:_ a mismatch belongs to the argument that does not fit, and each entry stands alone. _Rejected:_ marking the whole call; one carrier shared across entries.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check]]

## Reading numbers from text (#349)

`stringMethodType` types `toInt`, `toFloat`, and `toDecimal` as `fn() -> Option[Int]`,
`fn() -> Option[Float]`, and `fn() -> Option[Decimal]`; `builtinMethodNames` lists them so a
module-qualified misspelling is told to call them on the value.

## Universal `toText` typing (#347)

`memberType` answers `toText` as `fn() -> Str` for `Array`, `Str`, `Map`, `Set`, `Range`, and
`Buckets` before their closed tables; `methodType` answers it when a nominal type declares no such
field or method; `rigidMethod` answers it when no bound provides one; and any other type (tuple,
function, unit) answers it rather than `E3005`. `Char` and `Bytes` keep their own entries.

An open receiver is resolved first (#366): an unsettled integer literal is settled to `Int` through
`settleIntegerLiteral` and its member looked up there, and any other open variable answers `toText`
as `fn() -> Str` rather than an unchecked fresh variable.

Resolved Grill Log: typed as the universal method only where nothing declared answers, so an
implementation's own signature governs its calls; the evaluator makes the same choice at run time.

## Complete trait evidence

Call instantiation substitutes both sides of every full trait obligation. Rigid member access delegates scheme selection to Type.Check.Method, sharing trait-argument specialization with immediate calls.

Resolved Grill Log: no second identity-only rigid resolver; a captured method keeps the same concrete result as an immediate call.

## Lexical member admission (#471)

localValueHead follows name/member syntax to its first lexical name through Type Env. qualifiedMemberType yields to ordinary fields/methods when that head is local; nameType folds dotted local paths through memberType. Keep full qualified lookup for unshadowed namespaces. Undotted names retain their single ordinary lookup; lexical path admission adds no second search to that common case. A selected nominal type application remains a type owner. Resolved Grill Log: query local identity before the global member spelling; do not use shared bare interface names to decide shadowing. This bounded name rule stays in the existing closed-rule table.

## Qualified concrete methods (#763)

Retained concrete type methods use Type Check Qualified before ordinary namespace/value access. A known concrete owner with no method reaches the existing namespace refusal under its full path. Traits and ordinary modules retain their prior expression path.

Resolved Grill Log: known concrete identity, lexical admission, module-export priority and provider ambiguity must agree for called and retained methods. See [[Qualified Record Method Delivery]].

## Named payload field ownership (#761)

namedVariantAsValue accepts the already resolved binding type and queries field names under its nominal result owner. Bare names and namespace members check once before instantiating. Lexical receiver admission precedes namespace lookup; unrelated member basenames cannot trigger refusal.

Resolved Grill Log: field names and payload types come from one resolved owner/variant key. No runtime representation or field evaluation order changes in this partition. See [[Named Payload Field Delivery]].

## Constructor binding identity (#774)

Namespace name/member lookup consumes lookupBinding once. ValueBinding instantiates normally. ConstructorBinding uses its original label for named-value refusal and records the checked owner/label for executable lowering only when admitted. Never classify an ordinary value by spelling or result type.

Resolved Grill Log: identity belongs to the selected binding; schemes remain type-only and ordinary shadows clear constructor roles. See [[Constructor Binding Delivery]].

## Type-only module qualifiers (#993)

After qualified binding lookup, use the declared import qualifiers as
evidence of a module namespace. A missing member reports E3033 even when
the module publishes no value bindings. Lexical shadowing and successful
lookup retain priority.

Resolved Grill Log. A value-frame prefix cannot establish the existence
of a type-only module. The checker already records whole-module imports
and can give the same export diagnostic for empty and populated namespaces.
[[Program Graph Spec]]

## Numeric method typing (#1218)

`memberType` types a member of Int or Float64 from the method table through its signature, so arguments and answers are checked the same way for both receivers. `builtinMethodNames` lists the Int and Float64 method names from the table.

## Member typing on open receivers and joined elements (#1255, #1256)

`memberType` queues a member of an open variable through `addMemberWait` instead of answering an unchecked fresh variable. `join` requires `Str` or `dynamic` elements: an open element type becomes `Str`, a `dynamic` element is accepted because it may hold text that only the running program knows (`join` stops with `E7001` when a member does not hold text), and any other element type is refused with `E3121`, whose help is to turn each element into text with `.map(fn(each) => each.toText())`.

Resolved Grill Log. Typing `join` from its separator alone accepted arrays that stop the program when it runs.

Resolved Grill Log. Q: Why are `dynamic` elements accepted? A: A `dynamic` element that holds text joins today, and refusing it would reject a working program.
