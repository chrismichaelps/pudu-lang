---
type: module
path: "@root/src/Pudu/Type/Check/Pattern.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Check Pattern]
---

# Type Check Pattern

Pattern and record instantiation share total [[Type Substitution]], preserving
applied constructor heads, unsafe wrappers and function default counts. Fresh
aggregate arguments can therefore solve from a field's constructor application.
Resolved Grill Log: a partial local substitution cannot strand F[A] as a rigid
field after the aggregate itself received fresh arguments.

## Purpose

Own checking patterns against the type they match for [[Type Check]].

### Governance

- A record's declared field types are instantiated with the arguments the subject carries, exactly as a sum's payload already was. Matching a `Boxed[Int]` gives the field `Int` rather than the declaration's rigid parameter.

- Every rule is the one [[grammar/pudu]] states for that construct; nothing here invents a coercion the language does not have.
- A name is instantiated at every use, so a declared generic serves several types without leaking one use's solution into another.
- A shape the rules cannot type produces a diagnostic naming the type it found, never a silent error type without explanation.
- A qualified constructor path is authoritative. The checker first uses the exact qualified value
  binding, then a known type owner when the qualifier itself names a type; it never falls back to
  the global bare-variant table after either qualified lookup misses. A missing module export is
  `E3033`, while a known type without the written variant is `E3034`. A record pattern whose full
  path names a declared record type, such as `Audio.Format { sampleRate, .. }`, is a record type's
  own pattern and is never reported as a missing constructor.
- These rules never recurse into sub-expressions; the walk in [[Type Check]] owns that, which is what keeps the two modules free of a cycle.
- Record-pattern owner annotations are formed through `declaredNames` using their full qualified path, so imported nominal identity is canonical and two equal basenames from different modules cannot unify accidentally. Constructor patterns continue to resolve through the variant table because the AST carries the constructor spelling rather than an owner path.
- Literal patterns register the same deferred integer constraints as expressions. A range checks both endpoints against the subject, so suffix selection and exact fit cannot be bypassed through the upper bound.

- **A record pattern reaches a sum only through a variant that named its payload.** `case Circle{radius}` names one variant, so the subject is that variant's owner and the fields stand for its payload; a record type's own pattern names no variant and takes the other path.
- **A variant that named its payload is not matched by position** (`E3034`). One spelling reaches the value, so the other could only ever fail to match — and it would fail at run time, in a program the checker had accepted.
- The variant's own type is instantiated at the pattern, exactly as a positional constructor's already was, so matching a `Chain[Int]` gives the field `Int` rather than the declaration's rigid parameter.

### Linkage

- **Requires:** [[Type Env]], [[Type Unify]], [[Type Value]], [[Syntax Tree]].
- **Consumed by:** [[Type Check]].

`canonicalVariant` types a generated `Module.Type.Variant` constructor from the owner's declaration.

## Algorithm

Dispatch on the operator, the receiver's type, or the pattern's shape, unifying against what the construct requires.

## Negative Logic (Prohibited Paths)

- No expression recursion, no trait lookup, no numeric promotion, and no exhaustiveness reasoning.

## Edge Cases

- An unsolved receiver produces a fresh variable rather than a diagnostic, so a member access on a not-yet-known type is not prematurely rejected.
- Integer pattern endpoints remain arbitrary precision until the match subject or enclosing literal finalization selects their type; both endpoints receive the selected type's fit check.
- An unknown unqualified constructor stays silent in typing because resolution already reports
  `E2010`; only a qualified tail needs the type checker to diagnose the missing member.
- Recovery after a qualified named-field miss binds its nested patterns at `ErrorType` without
  also reporting every written field as absent; the missing constructor is the single root error.

## Depth

DEPTH 0.50 (MEDIUM). It isolates the closed rules from the walk that applies them.

## Grill Log

- **Q:** Resolve a constructor pattern by its bare name against the table of every loaded module's variants? **A:** No; resolve the written name through the scope first, then read the shape under the type that owns it. _Rationale:_ two modules may each declare a variant called `Text`, and a bare-name table holds one of them — so a pattern matched whichever module was loaded last, which is not a property of the module being checked. It also meant a module imported only qualified put its constructors into a scope that never named them, and the same program checked one way alone and another way as part of a larger graph. The bare-name lookup remains as a fallback, so a wired-in variant reached without an import still matches. _Rejected:_ keeping the flat table; making the qualifier significant only when written.
- **Q:** What if the path is qualified but its final constructor is absent? **A:** Report the
  missing module member or type variant at the pattern. _Rationale:_ resolution can establish the
  head but deliberately does not interpret later segments; silently dropping into the bare table
  accepts misspellings and can select another module's variant. _Rejected:_ error-type recovery
  without a diagnostic; qualified-to-bare fallback.

- **Q:** Why refuse a positional pattern rather than make it work? **A:** Because making it work needs the field order where the match runs, and the declaration is the only place that has it. _Rationale:_ admitting both spellings without one representation is what let a type-correct program find no arm; refusing one spelling removes the divergence at its source instead of reconciling it downstream. _Rejected:_ carrying the field order into matching; normalising the value at construction.
- **Q:** Why not inline these into the walk? **A:** The walk would exceed the reviewable size, and these rules are the part a reader checks against the grammar. _Rationale:_ they are a table, and a table is easier to audit alone. _Rejected:_ inlining; a generic operator-table abstraction.
- **Q:** Is checking only a range's lower endpoint sufficient? **A:** No; form and unify both endpoints. _Rationale:_ otherwise an out-of-range upper literal reaches exhaustiveness and evaluation without the numeric contract being enforced. _Rejected:_ trusting the parser; checking only the endpoint used to infer subject type.
- **Q:** Share the pattern lookup? **A:** Yes; `variantForPath` answers both.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check]]

## Alternative binding agreement

Resolved Grill Log: bind the first branch in the enclosing pattern scope and
check later branches in temporary type frames. Unify every branch's bound
types with the first branch's types at the later binding location. A name
shared by alternatives therefore has one type; no last-branch overwrite may
make an incompatible earlier payload appear well typed. Name-set agreement
is already enforced by [[Resolve Bindings]], using [[Syntax Pattern Bindings]].
## Shared qualified constructor admission (#717)

`qualifiedVariantType` resolves authored dotted expression paths through existing
`canonicalVariant` metadata, withholding selection for nearer lexical value heads. Known sum
owners with a missing constructor report E3034 at the complete path; a separately bound static
member is left to ordinary access rules. Expression and callee checking consume this same result.
Private or unknown owners retain ordinary visibility diagnostics. Fresh generic payload/result
instantiation is shared with pattern lookup; no global bare-name fallback is added.

Resolved Grill Log: constructor admission belongs beside the metadata already shared by patterns
and generated expressions; direct calls and first-class constructor values cannot diverge.

Qualified value admission first requires a visible sum-owner prefix in declared metadata.
Resolved Grill Log: ordinary qualified function calls do not need constructor lookup, and unseen
canonical owners cannot become reachable merely because another loaded module declared them.

A missing constructor is diagnosed only after both written and canonical owner-member bindings
miss. Resolved Grill Log: static methods on sums, including derived parse/decode functions, remain
owned by ordinary method selection and cannot be mistaken for misspelled constructors.

## Constructor pattern ownership (#761)

Record resolved positional constructor owners at pattern spans through recordOwner. Export the existing variantForPath resolver for canonical usefulness keys; retain all visibility, payload and arity diagnostics.

Resolved Grill Log: preserve declaration identity through checking, executable projection and usefulness; no per-match span lookup. See [[Constructor Pattern Owner Delivery]].

## Record pattern identity (#761)

Named sum-field patterns record a test fact. Declared ordinary record patterns instantiate and unify their canonical owner against the dereferenced subject before checking fields, record the owner fact and mark dynamic narrowing as a test. Anonymous patterns preserve existing field inference.

Resolved Grill Log: canonical identity and subject-sensitive refutability must agree before evaluation. See [[Record Pattern Owner Delivery]].

## Named payload field ownership (#761)

Resolve variantForPath before looking up its field names. Export namedVariantShapeFor for construction reuse. Qualified constructor value admission checks named-payload refusal against the resolved constructor type, once.

Resolved Grill Log: field names and payload types come from one resolved owner/variant key. No runtime representation or field evaluation order changes in this partition. See [[Named Payload Field Delivery]].

## Named sum publication (#761)

Record named pattern owner/label facts after canonical shape resolution. Refuse positional named-payload patterns with E3034 even when empty; retain field types and source provenance.

Resolved Grill Log: carry checked owner and field order through syntax; preserve authored effects, diagnostics and cache identity. See [[Named Sum Publication]].

## Checked constructor values (#766)

canonicalVariant now accepts the complete use Span and records VariantOwner for a resolved canonical constructor. qualifiedVariantType and generated canonical constructor references share this fact; named-value refusal and lexical admission remain unchanged.

Resolved Grill Log: checked canonical identity must survive lowering even when a type and a bare variant share text. No runtime owner inference or source syntax change. See [[Variant Namespace Delivery]].

## Built-in scope diagnostics (#759)

When a built-in sum's qualified expression names neither a variant nor an
installed member, yield to ordinary namespace admission in Type Check Rule.
It retains the established missing-module guidance for Result.unwrapOr and
Option functions. User-declared sum misses retain their variant-name hint,
and actual constructor patterns retain their existing diagnostics.

Resolved Grill Log: adding built-ins to declaredNames must not let constructor
admission preempt module/import guidance. Preserve exact E3034 code/help from
the carrier regression rather than weakening its expected output. See [[Builtin Scope Delivery]].

## Type-only module qualifiers (#993)

Check the declared import qualifiers when a positional or named
constructor path has no matching export. Keep E3034 for a known type
qualifier and E3033 for a module qualifier.

Resolved Grill Log. An exported type alias participates in type
formation. Variant admission still uses the namespace that declares
the constructor. Report the missing constructor before recovering its
nested bindings. [[Program Graph Spec]]

## Binder type facts (#1028)

`bindPattern` records each binding pattern's subject type at the binder's own span with `recordExpression`, so the ownership walk can ask whether that binder owns a value needing drop. Wildcards record nothing.

Resolved Grill Log: the binder span is the identity the ownership walk and both engines use; the pattern's whole span is not a binder.

## Unit tuple pattern

`TuplePattern []` unifies directly against `UnitTypeValue` instead of `TupleTypeValue []`, allowing `case () => ...` and nested `case Ok(Some(())) => ...` patterns to typecheck cleanly.
