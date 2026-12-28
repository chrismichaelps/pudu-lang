---
type: module
path: "@root/src/Pudu/Type/Formation.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.55
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Formation]
---

# Type Formation

Application arguments are formed in their declared parameter-kind positions.
A bare higher-kind rigid is retained as a constructor when a canonical receiving
parameter requires that arity, including trait heads and ordinary generic types.
Arguments otherwise remain value types. [[Type Check Bound]] validates complete
trait applications before their evidence is assumed. Resolved Grill Log:
forming an explicit Mapper[F] must preserve F's constructor identity without
relaxing the ordinary E3038 check on a value-position bare constructor parameter.

## Purpose

Own type syntax to formed type, and what declarations contribute for [[Type Check]].

`namedIdentity` resolves a written path; a qualified path no scope binds is the canonical `Module.Type` spelling generated code uses, and names that module's declaration.

## Interface

The exported signatures are the module header's export list.

`collectDeclaredFrom` extends an imported declared environment before local collection; `collectDeclared` delegates from the empty environment.

### Governance

- A **type parameter is not a type constructor**. Written with arguments — `F[Int]` where `F` is a parameter — it is refused with `E3038` rather than formed and stripped. The arguments are carried as far as the check so there is something to report on; dropping them made `F[Int]` and `F[Str]` the same type, and a signature could promise one and deliver the other.
- A trait written where a type belongs is `E3030`, reported at the signature rather than at the first call that fails against the phantom type it used to form. Only a trait may follow `dynamic` (`E3031`); a dynamic type over one concrete type would be that type written the long way.
- Formation diagnostics report once per span and code. A signature is formed both when the module declares it and when its body is checked against it, and one mistake in one signature is one mistake.
- Every handle declared by a foreign block contributes an opaque nominal shell owned by its module. It has no fields or constructors and follows the same canonical identity rules as other nominal types.

- An alias is a **synonym**: writing it is writing what it stands for. A generic one substitutes its
  arguments, so `type Boxed[T] = Option[T]` used as `Boxed[Int]` *is* `Option[Int]`. Before this it
  was a nominal type of its own that unified with nothing, which made a type like
  `Parser[T] = fn(Input) -> Step[T]` impossible to use at all.
- An argument count that does not match the alias's parameters leaves the name nominal, so the
  mismatch is reported where the name was written rather than silently half-applied.
- The alias body is formed with its own parameters rigid, so they can be found and replaced; a rigid
  name from the surrounding declaration keeps its own meaning.

- `Decimal` is reserved: [[architecture/SEMANTICS]] gives it no semantics until its precision and rounding decision is accepted, so writing the type is refused with `E3022` rather than admitted with invented rounding. A module that declares its own `Decimal` keeps it, and each written occurrence reports once even though a signature is formed in two passes.

- Nominal types are equal by declaration identity and equal arguments; tuples, functions, and references are structural, matching [[architecture/SEMANTICS]].
- `Never` unifies with every type, which is the rule it is given for unreachable control-flow joins, and the error type absorbs so one mistake never cascades.
- An absent annotation becomes a fresh inference variable rather than a default, because defaulting would decide something the reader did not write.
- A type alias expands transparently; a declared generic parameter stays rigid inside the declaration that introduced it. The compiler wires in `Float` as an alias for `Float64`, because [[grammar/pudu]] makes the alias transparent at the type level and a reader who writes `Float` expects the same type as `Float64`.
- `DeclaredTypes` carries a path-to-canonical-identity map assembled by [[Type Interface]]. `formType` resolves the complete syntax path through that map before constructing `NominalType`; it never drops qualifiers to their last segment.
- Alias lookup uses that resolved canonical identity exclusively. A bare alias retained from a
  different module cannot override a record with the same spelling, including `Std.Net.Listener`
  beside a package's callback alias `Listener`. Built-in aliases retain their ownerless identity.
- A private foreign handle is formable by signatures in its own block but never enters an importing module's visible name map.
- Diagnostics use the `E3xxx` family and name the expected type first, because that is the one the reader declared.

- A variant written with field names carries the same positional payload as one written with types alone. The names are collected alongside the payload rather than instead of it, so nothing that reads a variant's shape needs to know which spelling declared it.

- **A module cannot lend its name to a type it does not declare** (`E3035`). Only the head of a type path is resolved, because a later segment selects through a module and that needs types to decide; nothing decided them, so an unfound qualified name became a nominal type of its own named after what was written. `M.Map[Str, Tally]` was then a different type from `Map[Str, Tally]`, and the reader was told "expected M.Map[Str, Tally], found Map[a, b]" — two names that read alike, about a type that never existed, at a line that was not the mistake.
- **Judged only for a qualifier whose module was read.** A type a module really declares looks exactly like one it does not when its interface was never available, so the qualifiers that were resolved are carried alongside the names and nothing is said about the others.

### Linkage

- **Requires:** [[Type Value]], [[Type Interface]], [[Syntax Tree]], [[Diagnostic Model]].
- **Consumed by:** [[Type Check]].

## Algorithm

Implementation collection forms heads under their own rigid parameters and
retains full target/trait applications and parameter/where requirements in
[[Type Implementation Rules]], indexed by canonical target/trait identity.
The pure first shell pass lives in [[Type Formation Shells]], keeping identity
registration separate from formed aliases, shapes and implementation evidence.
The fixed language type and carrier inventory lives in [[Type Formation Builtins]].

- **Q:** Does an owner relationship prove every application? **A:** Only an
  unconditional constructor-wide rule does. _Rationale:_ specialized arguments
  and parameter bounds belong to the implementation. _Rejected:_ erasing heads
  and conditions during declaration collection.

Direct structural recursion over the type or syntax shape, with the checker's substitution consulted whenever a variable is reached.

Collection introduces every nominal shell first, orders local aliases by their alias dependencies
through [[Type Formation Order]], and forms aliases before record fields, sum payloads, and
implementation heads. A later function alias therefore expands exactly as an earlier one does,
including through chains and generic aliases. Nominal shells terminate data recursion.

## Negative Logic (Prohibited Paths)

- No subtyping beyond `Never`, no implicit numeric conversion, no trait resolution, no defaulting of unsolved variables, and no evaluation.
- No basename fallback for a path known to the loaded program. Isolated compilation retains explicit local and builtin mappings.

## Edge Cases

- An occurs-check failure reports `E3002` rather than building a type that contains itself.

## Depth

DEPTH 0.55 (MEDIUM). It keeps one concern out of [[Type Check]], which the delivery rules cap at 500 lines.

## Declared attributes

Formation collects `declaredAttributes :: Map Text (Map ModuleName [AttributeParameter])` into `DeclaredTypes`: every declaration of a name, keyed by the module that declares it, from the module being checked and every exported declaration of the program's interfaces. `declaredOwnAttributes :: Map Text [AttributeParameter]` holds the declarations of the module being checked. `collectUnit` is `collectDeclaredFrom` plus filling `declaredOwnAttributes`; Type Check, Type and the derive Catalogue all use it.

Two modules may declare one name with different arguments, and each declaration stands in its own module. `E3106` is raised only when one module declares a name twice with different arguments (the later one is refused, the earlier parameters stand), or when a lifecycle name is declared outside `Std.Lifecycle`.

## Grill Log

- **Q:** May a bare alias entry win over the declaration resolved by the current module's names?
  **A:** No; look up the alias by canonical declaration key. _Rationale:_ accumulated graph facts
  include many modules, but `Listener` in a Net signature denotes Net's declaration. _Rejected:_
  path-spelling-first alias lookup, which lets unrelated packages change standard-library types.

- **Q:** Can a record permanently retain the nominal shell of a later alias? **A:** No; aliases
  are formed in dependency order before data shapes. _Rationale:_ shells establish declaration
  identity, while transparent alias expansions establish structural type equality. _Rejected:_
  repeated whole-module collection, which duplicates implementation facts and makes cost quadratic.

- **Q:** Why refuse an applied parameter rather than ignore the arguments? **A:** Because ignoring
  them is agreeing to a type that was not understood. _Rationale:_ `F[Int]` and `F[Str]` both became
  `F`, so they unified, and `fn swap[F](value: F[Int]) -> F[Str] { value }` checked — the signature
  promised one thing and the body delivered another with nothing reported. _Rejected:_ forming the
  arguments and discarding them, which is what produced that.
- **Q:** Should this wait for parameters of higher kind? **A:** No; it is what those need rather than
  what they replace. _Rationale:_ if a parameter may one day be declared to take an argument, this
  is exactly the check that reports the case where it was not. The rule stays and only the set of
  parameters it accepts grows. _Deferred:_ admitting the applied form, which needs kinds and a
  unifier that can solve a constructor.

- **Q:** Why keep the names at all, when the payload is positional either way? **A:** Because a construction and a pattern say which element they mean by naming it. _Rationale:_ the payload is what the type system needs and the names are what the reader needs; dropping them made `Circle{radius: 2}` compile to a positional constructor and then fail far from the declaration. _Rejected:_ discarding the names as the first version did.
- **Q:** Why a separate module? **A:** Because the checking walk is already deep, and formation, unification, and state are independently testable concerns. _Rationale:_ the split follows a real seam rather than a line count alone. _Rejected:_ one large checker file.
- **Q:** Where are import aliases interpreted? **A:** [[Type Interface]] produces canonical path bindings; formation only consumes them. _Rationale:_ import policy stays out of recursive type construction. _Rejected:_ inspecting `Import` syntax inside every `formType` call.
- **Q:** Keep the module-less fallback identity? **A:** No; it filed generated impl heads under an owner no type had, so proofs never found them.
- **Q:** Why not refuse two modules' declarations of one name? **A:** Because packages that are each correct alone must load together. _Rejected:_ one program-wide namespace, where a second package's `@default` would be refused in every program that loads both.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check]]

## Places

Collecting a record also records which of its fields are declared `mut`, for local and imported types alike. See [[ADR-0022-lending-a-place]].

## Complete trait evidence

formBoundType preserves bound syntax as a canonical application under all enclosing rigid parameters, using the same formNamed alias expansion as ordinary formation. It projects already resolved signature syntax; formation diagnostics remain the checked formation boundary.

Resolved Grill Log: bound projection must retain nested references, tuples, functions, capabilities and constructor applications, not just the trait head.

formBoundFor additionally preserves the existing constructor-bound shorthand:
F[_]: Mappable means Mappable[F] when the canonical trait has exactly one
parameter of matching constructor kind. Other omitted applications do not receive
invented arguments. Resolved Grill Log: ordinary trait arguments remain exact,
while constructor capability syntax keeps its established generic meaning.

A bare higher-kind rigid appearing in a bound application denotes its constructor,
not an empty application of that constructor. Explicit Mapper[F] and the matching
constructor-bound shorthand form the same evidence. Resolved Grill Log: preserve
constructor identity until the member applies it to its own item parameters.

Implementation conditions project each requirement under its subject through
formBoundFor, preserving the same constructor shorthand as scoped member bounds.
Transparent aliases share total [[Type Substitution]], including applied heads,
unsafe wrappers and function default counts. Resolved Grill Log: declaration
rules, member assumptions and alias applications cannot use different meanings
for the same full generic bound.

## Static function types

A sum type whose attributes include `static_function` is recorded in `declaredStaticFunctions` when its declaration is collected. `staticFunctionAttribute` names the attribute and `isStaticFunction` tests a declared attribute against it. The record is keyed by the type's nominal identity, so every import alias of the type shares one entry. The rule that reads the record is [[Type Check Static]].

Resolved Grill Log: the marker is recorded where the declaration is collected, not where a constructor is used, so no call site can reach a static type without it being known.

## Named payload field ownership (#761)

Collect named payload fields under the canonical declaring identity and variant label alongside owned payload types. Import order cannot overwrite a different owner’s names.

Resolved Grill Log: field names and payload types come from one resolved owner/variant key. No runtime representation or field evaluation order changes in this partition. See [[Named Payload Field Delivery]].
