---
type: module
path: "@root/src/Pudu/Eval/Operator/Access.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.9
tags: [module, medium]
aliases: [Eval Operator Access]
---

# Eval Operator Access

## Purpose

Own indexing into collections and strings, field extraction, method dispatch table lookup, nominal runtime type name extraction, and `?` operator unwinding.

## Interface

```haskell
readIndex :: Span -> Value -> Value -> Evaluator Value
readMember :: Span -> Value -> Text -> Evaluator Value
nominalNameOf :: Value -> Maybe Text
builtinMethodNamesFor :: Text -> [Text]
unwrapTry :: Span -> Value -> Evaluator Value
```

## Governance

- `readIndex` handles scalar tuple indices and scalar or range indices over text and arrays with
  strict non-negative bounds checking, raising `E7004` on out-of-range indices. A tuple does not
  admit a range slice because its positions may have different types; the checker and evaluator
  enforce the same boundary.
  Compare exact Integer indices with the container length before narrowing to
  host Int. A wider positive integer must never wrap into a valid position or a
  negative offset; this also protects text access from a host indexing exception.
- `readMember` searches records and nominal sums before falling back to built-in method tables (`Array`, `Str`, `Map`, `Set`, `Bytes`, `Buckets`, `Char`), mapping member names (such as `escapeHtml` -> `StringEscapeHtml`) to their closed method representations.
- `unwrapTry` returns the inner value for `Ok` and `Some`, or unwinds with `ReturnUnwind` for `Err` and `None`.
- `builtinMethodNamesFor` provides IDE/REPL autocompletion by reading from the exact same method tables used during evaluation dispatch.

## Linkage

- **Requires:** `Pudu.Eval.Bytes`, `Pudu.Eval.Env`, `Pudu.Eval.HashMap`, `Pudu.Eval.Value`, `Pudu.Source`.
- **Consumed by:** `Pudu.Eval.Operator`.

## Negative Logic (Prohibited Paths)

- No binary arithmetic or comparisons; those belong to `Eval.Operator`.
- No host exceptions; all indexing and member access failures raise `E7xxx` diagnostics.

## Grill Log

- **Q:** A program declares `type Array` or `type Range`; whose methods does a built-in array or range reach? **A:** Only the built-in type's. `builtinValueOwners` lists every name `nominalNameOf` gives a built-in value, and `declaredOwner` keys a declared type of that name as `@Name`. Record and variant receivers read their methods under `declaredOwner`, built-in values under the bare name, so neither reaches the other's (#529). _Rejected:_ trying the declared key and then the built-in one for every receiver, which lets `[1, 2, 3].length()` run a declared `Array`'s `length`.

- **Q:** Narrow a scalar index before checking the upper bound? **A:** No; test
  the mathematical index against the lifted host length first. _Rationale:_ an
  out-of-host-range integer can wrap into a small or negative Int. Only a proven
  in-range index may reach host access; retain the existing E7004 message/span.

- **Q:** How does a Decimal reach a user implementation (#371)? **A:** `nominalNameOf` returns
  `Decimal` for `DecimalValue`, so direct, generic, and trait-qualified calls use the same lookup
  as other scalar types. _Rationale:_ Decimal already admits implementations during checking;
  runtime owner discovery must preserve that contract. _Rejected:_ adding built-in Decimal
  methods or accepting unknown members without an implementation.
- **Q:** Why extract access and method lookup into `Eval.Operator.Access`? **A:** `readIndex`, `readMember`, `unwrapTry`, and the built-in method lookup tables form a cohesive access and inspection boundary (~240 lines) distinct from arithmetic and comparison operators, bringing `Eval.Operator` well below the 500-line limit.
- **Q:** Why include `escapeHtml` in `stringMethods`? **A:** Mapping `escapeHtml` in the static `stringMethods` table ensures it is discovered during member evaluation and included in `builtinMethodNamesFor` suggestions.

## Reading numbers from text (#349)

`stringMethods` maps `toInt`, `toFloat`, and `toDecimal` to their tags, so dispatch and completion
list them.

## Universal `toText` (#347)

Member reads fall back to `TextMethodValue` for the member `toText` wherever a lookup would
otherwise fail: on a record or scalar with no such method, on a variant whose owners declare none,
on a built-in collection or text whose table has no entry, and on a tuple, function, or other value
without a nominal name. A field or declared method of that name is always found first.
`builtinMethodNamesFor` lists `toText` for every owner, so completion offers it.

Resolved Grill Log: fall back only after the declared lookup, so a type's own rendering is never
shadowed; `Char` and `Bytes` keep their own entries, the latter answering `Option`.

## Positional sum owners (#761)

Read positional sum methods through their carried canonical owner. Keep short labels in user-facing messages and variant-member access. Owned sums never fall back to another type whose basename matches a tag.

Resolved Grill Log: identity comes from the declaration or native ABI, not a global short-tag registry. Keep labels, evaluation order, effects and wire bytes stable. See [[Positional Sum Owner Delivery]].

## Named sum value foundation (#761)

Read a named sum field first, then methods only under its carried canonical owner. Universal toText remains the ordinary fallback. Do not consult the short-tag owner registry.

Resolved Grill Log: represent named sums independently of ordinary records and positional sums. Preserve existing field order and public labels. Source publication follows in its own tested partition. See [[Named Sum Value Delivery]].

## Retained witnessed members (#735, #782)

readMember recognizes TypeWitnessValue before ordinary data access and delegates
to Eval Type Witness.witnessMethod. That helper owns canonical provider lookup
and structural target matching and is shared by Path qualification. A miss is
located E7001. Both evaluators use this access boundary; no duplicate selection
logic or receiver re-evaluation. Resolved Grill Log: retained T.method must carry
the same checked head and method-local witnesses as an immediate qualified call.

## Declared owners named like built-ins (#529)

A declared type whose name a built-in value also answers to is keyed by [[Eval Declared Owner]]: `@Name` for its methods, records, sums, witnesses and qualified calls, the bare name for built-in values.

## Resolved Grill Log for #876 — Interpreter callback values

A callback token's unregister member retains the receiver key. The
unbound member requires the matching owner token as its argument.

## Tuple parts and array items (#1408, #1409)

`readMember` answers a tuple's part for `first` or `second` when the tuple is long enough (#1408). `readMemberValue` answers a member carrying a trait with that trait's method, and a plain built-in name with the built-in through `readMember`. `isBuiltinMethod` says whether a type answers a name itself, and leaves out `toText`, since a type says how it is shown by implementing it (#1409).

## Referenced by

[[Named Sum Value Delivery]] · [[Eval Function Closure Tests]] · [[Eval Operator]] · [[Eval Range]] · [[Module Map]] · [[Uses Decimal Dispatch]] · [[Uses To Text]]

## Numeric method access (#1218)

An Int or Float64 receiver answers its numeric method names before any user implementation. Member access yields a numeric method value for the receiver. The names come from `numericMethodNames`.
