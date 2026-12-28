---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/TypeWitness.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Eval Type Witness]
tags: [module, runtime, traits]
---
# Eval Type Witness

Own lexical witness construction, ordered explicit selection and structural matching of implementation targets, without inference or runtime element inspection.

Exports `witnessOf`, `selectTypes`, `withSelf`, `selectImplementation` and `witnessMethod`.

## Structural implementation witnesses (#735)

Installed methods retain one shared minimal ImplementationHead: ordered impl
binder names, the complete checked target syntax and PendingHead/SelectedHead
state. Ordinary functions/literals have no head. Closure identity/captures and
MultiMap proof semantics stay unchanged; constructor fixtures initialize None.
Keep Value below 500 lines by removing one redundant blank line, not semantics.

Eval Type Witness owns witnessOf, selectTypes and withSelf (re-exported by Path)
and structural implementation matching. Nominal identity and all argument
structure match exactly; repeated binder assignments must agree. Applied lexical
constructor witnesses retain their selected canonical head. Structural witnesses
use unspellable tags for tuples, references, functions, dynamic and capability
wrappers, never user record values or element inspection. A witnessed method
matches the checked target before binding impl names and complete Self; selected
heads make later explicit arguments bind method-local parameters only. Preserve
legacy no-head selection. Mismatch reports located E7001, never guesses bindings.

Resolved Grill Log: Pair[B,A] and Array[Array[A]] currently bind by zipping owner
arguments, producing wrong values in both evaluators. Match the checked target;
do not change source syntax, infer from runtime elements or erase method-local
arguments. Keep original Function/capture identity. This partition repairs
witnessed static selection and prepares bounded receiver evidence; #735 remains
open until the latter is integrated and all original cases pass.

## Self for defaults reached through a type

`withSelf` replaces the `Self` witness of a closure rather than adding a second one. `withTarget` binds `Self` from an implementation target, with the implementation's parameters bound as given, through `closedWitness`. `selectTypes` applies `withTarget` to a closure whose implementation is still pending and that already carries a `Self` witness. `withTarget` is exported.

## Grill Log

- **Q:** Does the matcher read type arguments from program data?
  **A:** No. Structure is matched from the checked types, and erased type arguments are never recovered from values.
- **Q:** Can a private structural tag collide with a declared nominal type?
  **A:** No. The private tags are chosen so a checked nominal declaration cannot share their spelling.
- **Q:** Which candidate wins when a qualified read and a retained read match?
  **A:** The declared one. Both are candidates in one witnessed selection, and the declared candidate is tried first.
- **Q:** Can a closure hold two `Self` witnesses? **A:** No. A new `Self` witness replaces the old one.

## Referenced by

[[Eval Value]] · [[Eval Install]] · [[Eval Call Path]] · [[Pudu Cabal Manifest]] · [[Runtime Witness Selection Delivery]]

Resolved partial-head boundary: parameters absent from the target retain their
existing unbound state until complete trait-application evidence is connected;
never invent them from receiver contents. This partition does not close #735.

## Retained witnessed members (#735, #782)

readMember recognizes TypeWitnessValue before ordinary data access and delegates
to Eval Type Witness.witnessMethod. That helper owns canonical provider lookup
and structural target matching and is shared by Path qualification. A miss is
located E7001. Both evaluators use this access boundary; no duplicate selection
logic or receiver re-evaluation. Resolved Grill Log: retained T.method must carry
the same checked head and method-local witnesses as an immediate qualified call.

## Declared owners named like built-ins (#529)

A declared type whose name a built-in value also answers to is keyed by [[Eval Declared Owner]]: `@Name` for its methods, records, sums, witnesses and qualified calls, the bare name for built-in values.
