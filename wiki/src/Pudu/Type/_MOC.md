---
type: moc
tags: [moc, module]
---

# Type Module Map

- [[Qualified Variant Gate]] — imported and local sum constructor admission and runtime parity.

- [[Type Check Bound]] — definition-time trait application and kind admission.
- [[Type Formation Builtins]] — fixed language constructor and carrier inventory.
- [[Type Trait Dispatch Spec]] — dispatch, generic bounds and coherence evidence.

- [[Type Implementation Rules]] — complete concrete heads and conditional bounds.
- [[Type Trait Proof]] — bounded capability proof for calls and derive publication.
- [[Trait Evidence Matching]] — local inference without caller mutation.
- [[Type Formation Shells]] — pure declaration identities before formed types.

- [[Type Check Reflection]] — owner-specific heterogeneous metadata iteration.
- [[Type Check Receiver]] — specialization shared by called and captured methods.
- [[Type Check Argument]] — argument order for calls, with function literals checked after the other arguments, which supply hints for their parameters.
- [[Type Check Hint]] — the input type an unwritten function literal parameter takes when a read needs it.
- [[Type Check Deferred]] — member, index, iteration and join reads on open receivers, settled later and finished at the end of the module.

- [[Type Literal Frontier]] · [[Type Literal Frontier Spec]] — bounded deferred-literal selection.

- [[Type Formation Order]] — dependency ordering of transparent aliases before data fields.
- [[Type Interface Spec]] — imported generic and late-alias checks and callback refusals.

- [[Type Check Pattern Spec]] — correlated product coverage and missing-pattern diagnostics.
- [[Type Drop]] · [[Type Ownership]] — needs-drop decision and the whole-module move walk (#1028).
- [[Type Ownership Declaration]] · [[Type Ownership Flow]] · [[Type Ownership Pattern]] — `Drop` shape, move state and pattern ownership (#1028).
- [[Type Check Ownership Spec]] — move, escape and `Drop`-shape diagnostic contracts (#1028).

- [[Type Boundary]] — the phase entry point and the published type map.
- [[Type Value]] — formed types, schemes, and how a type is rendered.
- [[Type Substitution]] — total rigid substitution preserving function contracts.
- [[Type Check Attribute]] — declared attribute names, argument arity and literal kinds (E3104/E3105).
- [[Type Field Literal]] — what an attribute literal gives a field of a given type, read once by the checker and by derive expansion.
- [[Type Check Derive]] — generic canonical trait contract validation for every derive.
- [[Type Check Derive Spec]] — trait-independent contract and scoped obligation regressions.
- [[Type Env]] — checker state, name frames, declared shapes, and diagnostics.
- [[Type Formation]] — type syntax to formed type, and what declarations contribute.
- [[Type Interface]] — exported signatures, canonical declaration identity, and import-scoped implementation visibility.
- [[Type Interface Graph]] — interface facts prepared once per module graph, and each consumer's overlay.
- [[Type Interface Derived]] — the modules of the traits each type derives, read from generated implementations.
- [[Type Check Install]] — declaring one interface's shared and consumer-specific signatures.
- [[Type Unify]] — making two types equal, or explaining why they are not.
- [[Type Naming]] — renames the unsolved variables of types shown together, from `a` in reading order, skipping declared parameter names.
- [[Type Readable]] — rendering a checker type as a reader writes it, with generated record shapes shown as their fields.
- [[Type Check]] — checking declarations, statements, and expressions.
- [[Type Check Rule]] — the closed operator, call, member, and index rules.
- [[Type Check Collection]] — post-inference collection-literal boundary diagnostics.
- [[Type Marker]] — the compiler-controlled `Copy`, `Send`, and `Sync` markers, decided structurally.
- [[Type Exhaust]] — match coverage and arm reachability.
- [[Type Check Static]] — constructor arguments of a `@static_function` type must name module-level functions (E3103).
- [[Type Check Call]] — what a call's callee refers to, resolved against the implementation it will run.
- [[Check Place]] — what an assignment may write, what `&mut` may lend, and where an exclusive reference may be written or held.
- [[Type Check Safety]] — compile-time purity and unsafe capabilities, the two transitive checks of what a body may reach.
- [[Type Check Iteration]] — what a `for` loop's binder takes, from the value beside it.
- [[Type Check Method]] — trait and implementation methods, `Self`, and inherited defaults.
- [[Type Check Subscript]] — `[]` through `Std.Index`, key shapes, one-index and several-index reads, and open receivers that queue.
- [[Type Check Conform]] — an implementation provides what its trait declares, with the same signatures.
- [[Type Check Operand]] — the types each operator is defined on; any other operand is `E3119`.
- [[Type Check Inherit]] — which defaults an implementation inherits, `Self`'s arguments, and renaming a default's parameters apart.
- [[Type Check Import]] — body-free canonical interface installation and trait-scope filtering.
- [[Type Check Prelude]] — wired-in constructors and the signatures of runtime-provided effects.
- [[Type Check Coherence]] — nominal orphan ownership plus qualified, alpha-normalized duplicate checks over implementation syntax.
- [[Type Check Pattern]] — checking patterns against the type they match; shared canonical named variant shapes.
- [[Type Check Record]] — construction fields checked against that same resolved variant or record owner.
- [[Type Check Foreign]] — the type a foreign declaration gives its functions, and what its own declaration can be wrong about.
- [[Type Check Data Spec]] — exact record, collection, constructor, and qualified-pattern regressions.

Dependency direction: Value/Substitute → Implementation → Env → Formation and Proof/Match/Marker → Proof → Method Binding → Method → Rule → Safety → Pattern → Call/Coherence/Import → Check → Boundary.

Full trait applications survive Value/Scheme → scoped Env bounds → call obligations →
Proof → method specialization. Canonical owners index candidates at the proof layer;
only complete head matching and discharged premises establish evidence.

- [[Type Test Coordinator]] — executable registration of checker regression properties.

## Referenced by

[[src/Pudu/_MOC]] · [[Semantics]] · [[Pudu Type]]

- [[Type Check Pattern Spec]] — alternative binding type agreement (#542).
- [[Type Check Qualified]] — shared concrete and legacy type-qualified method schemes.

- [[Method Binding]] — formed provider registration and shared-slot ambiguity.

- [[Implementation Witness Delivery]] — checked implementation heads before bounded dispatch repair (#735).

- [[Builtin Scope Delivery]] — resumed #759 scope isolation; [[Builtin Scope Grid]], [[Builtin Scope Main]], [[Builtin Scope Reverse]], [[Builtin Scope Selected]], [[Builtin Scope Refusal]], [[Builtin Scope Table]].

- [[Bound Receiver Evidence Delivery]] — complete selected bound and receiver facts for #735.
