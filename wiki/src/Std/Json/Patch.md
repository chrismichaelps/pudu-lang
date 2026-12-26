---
type: module
path: "@root/lib/Std/Json/Patch.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, json, json-patch, merge-patch, rfc6902, rfc7396]
aliases: [Std Json Patch]
---

# Std Json Patch

## Purpose

Describe changes to a JSON document as JSON. A patch (RFC 6902) is a list of operations applied in
order. A merge patch (RFC 7396) is a document shaped like the one it changes, where `null` removes a
key. `difference` writes the patch that turns one document into another, so a change can be stored,
sent, and applied elsewhere.

## Interface

7 exports: the `Problem` and `Cause` types, `apply`, `difference`, `merge`, `same`, and `explain`.

### Types

- `Problem = { operation: Int, cause: Cause }`: why a patch was refused, with the operation counted
  from nought. A patch that is not a list has no such operation and answers `-1`.
- `Cause`:
  - `Unreadable(Str)`: the operation is not one the standard describes, or lacks a field it needs.
  - `Address(Pointer.Problem)`: an address is malformed or names nothing.
  - `Different(Json)`: a `test` found another value, held here.
  - `Within(Str)`: a `move` would put a value inside itself.

### Operations

- `apply(document: &Json, patch: &Json) -> Result[Json, Problem]`: the document after every operation,
  or the first operation refused.
- `difference(before: &Json, after: &Json) -> Json`: a patch that turns `before` into a value that is
  `same` as `after`. Equal values give an empty list.
- `merge(document: &Json, patch: &Json) -> Json`: the document after a merge patch. Each key of the
  patch replaces the one it names, objects are merged in turn, and `null` removes the key. A patch that
  is not an object is the answer.
- `same(left: &Json, right: &Json) -> Bool`: equality as the standard compares it.
- `explain(problem: &Problem) -> Str`: the problem in words for a person.

### Operations of a patch

`add`, `remove`, `replace`, `move`, `copy` and `test`, each read from the fields the standard names.
Addresses are read by [[Std Json Pointer]].

## Governance

- **A patch applies whole or not at all.** Documents are values, so `apply` builds each step on the
  result of the one before and returns the first refusal with nothing changed. The document the
  caller holds is as it was.
- **Equality is by value.** `test` compares numbers by value, so `1` equals `1.0`, and objects by
  their keys in any order. Lists compare item by item in order. An object written with a key twice
  is read by its first entry for that key, as `Json.field` reads it, so the later entry is ignored.
  `same` and `difference` read each object through a private helper, `distinct`, which keeps the
  first entry of each key and returns a map by key, so an object is not searched once per key.
- **A move into itself is refused.** A `move` whose target lies inside its source is `Within`,
  because the value would have to contain itself. A `copy` into its own source is allowed: it stores
  the value as it was before the copy.
- **Exponents too large to compare by value compare by their text.** A number whose exponent no `Int`
  holds keeps its written digits for the comparison, so no value is silently treated as equal to
  another.
- **Merge patch has limits, and says so.** It cannot store a `null`, because `null` always removes,
  and it cannot change one item of a list, because it replaces lists whole. The standard accepts
  both limits, and a patch can do both things.

### Linkage

- **Requires:** [[Std Json]], [[Std Json Pointer]], and [[Std Option]].
- **Consumed by:** programs; nothing in `Std` depends on it.

## Algorithm

`apply` reads each entry as one operation, then applies the operations in turn, carrying the current
document forward. `changes` walks two documents together. Objects are compared key by key: a key
only in `before` becomes `remove`, a key only in `after` becomes `add`, and a shared key recurses.
Lists go through `listChanges`, which skips the items the two lists share at the start and at the
end and compares only the middle. Items left in the middle are paired by position and recurse, and
the rest are added or removed. Objects are first reduced by `distinct`, so each key is looked up in a
map rather than searched for once per key. So one item added or removed in a list is one operation. Values of
other kinds that differ become one `replace`.

The output is not the shortest possible patch. A list with a changed item in the middle and another
elsewhere produces more operations than a minimal edit script would, and that is accepted in exchange
for a single linear pass.

## Negative Logic (Prohibited Paths)

- No operation runs after one was refused; the first refusal ends the patch.
- No `test` passes on a value that only looks equal, such as a number whose exponent has been
  dropped.
- No merge patch is read as a removal of a list item.

## Edge Cases

- A patch that is not a list is refused with operation `-1`.
- A `move` from an address to the same address changes nothing and answers the document.
- A `move` whose target is inside its source is refused as `Within`. A `copy` into its own source
  succeeds and stores the value as it was before the copy.
- Equal documents give an empty patch, and applying that patch gives the document back.
- An object with a key written twice compares and differences by its first entry for that key; the
  later entry has no effect.
- Numbers `1` and `1.0` are `same`; exponents too large to compare keep their text.

## Depth

Seven exports over one operation reader and one recursive comparison. Each operation is a single
arm of `applied`, so a new operation kind changes one place.

## Grill Log

- **Q:** Why does a patch apply whole or not at all? **A:** Documents are values, so the document
  before the patch is still there when a later operation fails. Returning the document as it was,
  with the first problem named, lets a caller retry or report without undoing anything.
  _Rejected:_ applying the operations that succeed and reporting the rest, which would leave a
  document no one asked for.
- **Q:** Which entry of a repeated key counts? **A:** The first, as `Json.field` reads it, so `same`,
  `difference` and `Json.field` agree on every object. _Rejected:_ refusing a repeated key, which would
  make a document that `Json.decode` accepts unusable here.
- **Q:** Why compare numbers by value and objects in any key order? **A:** The standard states the
  comparison in those terms, and a test that depended on how a number was written or in what order a
  key appeared would refuse equal documents for reasons that do not change the data.
- **Q:** Why is a move into itself refused? **A:** The value would have to contain a copy of itself,
  which cannot be built. The refusal names the address so the caller can see which operation is
  wrong.
- **Q:** Why is the difference not the shortest patch? **A:** A shortest edit script needs a search
  over the whole list, and the difference is meant to be cheap to compute for the common case of one
  edit. The shared-ends trim gives that case exactly one operation.
- **Q:** Why compare huge exponents by their text? **A:** No `Int` holds the exponent, so the value
  cannot be scaled to compare. Text comparison keeps two different numbers from being taken for one.
- **Q:** Why does merge patch not store `null`? **A:** In RFC 7396 a `null` in a patch means remove.
  The standard accepts that as a limit, and a caller who needs a stored `null` uses a patch
  operation instead.

## Referenced by

[[Std Json Pointer]] · [[Std Json]] · [[src/Std/_MOC]] · [[architecture/STDLIB]] ·
[[Uses Json Patch All]]
