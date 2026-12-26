---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Vm/Tagged/Kind.hs"
fidelity: Active
layer: 0
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance, vm]
aliases: [Eval Vm Tagged Kind]
---

# Eval Vm Tagged Kind

## Purpose and interface

Layer 0 description of the value kinds a tagged region can hold: the `TaggedKind` type, the integer
spec table, value classification, and the join that merges two kinds. It imports only [[Eval Vm Tagged Isa]].

| Name | Kind | Role |
|---|---|---|
| `TaggedKind` | type | the kind of a register |
| `KindInt IntegerKind` | constructor | any classified integer kind; replaces the platform-only `KindInt` |
| `KindOption TaggedKind` | constructor | `Option` of a payload kind |
| `KindMap TaggedKind TaggedKind` | constructor | map of key kind to value kind |
| `KindPending` | constructor | a part whose kind has not been seen yet |
| `intSpecs` | const table | integer kind to prebuilt spec |
| `joinKind` | function | merges two kinds where they must agree |
| `holdsKind` | function | whether a value is one kind describes, without building the value's kind |
| `uniform` | function | the one kind every item has, read item by item |
| `isNested` | function | whether a kind may stand inside a record, tuple or array; a map may not |
| `isKeyKind` | function | whether a map may be keyed by a kind: a whole number, a character or text |
| `sharesStorage` | function | whether a kind's storage is written in place, so a second holder must be known |
| `nestedKindOf` | function | the kind of a value that may stand inside another |
| `recordKind` | function | the kind of a record from its fields' kinds, in the order they are held; refuses a record that holds its own type |
| `shapeOf` | function | the shape of a declared sum by its owner, or of the built-in `Result` |
| `sumKind` | function | the kind of a sum from one variant's parts; refuses a part that holds the same sum |
| `without` | function | a sum's shape with one variant's parts forgotten, so they are pending |
| `mentions` | function | whether a kind is of, or holds, the declared type a name gives |
| `isInline` | function | whether a variant's parts fit its slot: none, one flat part, or one pending part |
| `KindChar` | constructor | `Char`, compared as its code point |

Existing kinds `KindFloat`, `KindBool`, `KindStr`, `KindBytes`, `KindArray`, `KindRecord`, and `KindTuple`
are unchanged. `KindChar` is new.

## Integer specs

`intSpecs :: Map IntegerKind IntSpec` is a const table keyed by integer kind. Each spec holds the width,
signedness, the range code for widths below 64 (none at 64), and whether arithmetic uses the unsigned
opcodes. Integer kinds outside the table (arbitrary precision, 128-bit, exact) do not classify, so a
region that touches them is refused at plan time.

## Pending kinds

`KindPending` marks a part whose kind is still open: the element of an empty array, the payload of
`None`, and the key and value of an empty map. The first push, insert, or assignment that fixes the part
replaces it through `joinKind`.

A variant's parts follow the same rule. A part the declaration does not write as a scalar is pending until a value
of that variant shows its kind. A variant with a pending part is not one a value here holds, so a `match` arm for it is
never run (see [[Eval Vm Tagged Branch]]).

## Join

`joinKind :: TaggedKind -> TaggedKind -> Maybe TaggedKind` replaces kind equality wherever two kinds must
agree: assignment, branches, returns, push, and insert. A pending part takes the other side's part. A
join that fails rejects the region.

## Invariants

- The kind of every register is decided at plan time and never changes at run time.
- Kinds that are not in the integer table never reach the VM.
- `joinKind` is the only place where two kinds are reconciled.
- `holdsKind` compares a value with a kind and does not build the value's own kind.
- `isNested` and `sharesStorage` are the only tests of whether a kind may stand inside another or is written in place.
- `classifyValue` gives a map its kind from its keys and values, and every other value the kind `nestedKindOf` gives it.
- `sumKind` refuses a part that holds the same sum, since the kind of such a sum would grow with each value.
- `isInline` decides the layout of a variant's parts. A variant whose parts do not fit the slot stores them behind it.
- `isKeyKind` is the only test of a map's key kind. Any other key kind is refused at plan time.

## Dependencies and consumers

Requires [[Eval Vm Tagged Isa]]. Consumed by [[Eval Vm Tagged State]], [[Eval Vm Tagged Pack]],
[[Eval Vm Tagged Arith]], [[Eval Vm Tagged Aggregate]], and [[Eval Vm Tagged]].

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why a const table keyed by integer kind? **A:** Each spec is built once and read by kind, so
  classification and emission do not rebuild widths or range codes per expression. Kinds outside the
  table are not admitted. _Rejected:_ a chain of conditionals per kind, which would repeat the width
  rules in every emitter.
- **Q:** Why keep `KindPending` instead of requiring full kinds up front? **A:** An empty array, `None`,
  and an empty map carry no element to classify. Refusing them would leave the common start of a
  build-up loop on the evaluator.

Resolved 2026-12-25, refs #1351.

- **Q:** Why only one scalar payload per variant? **A:** A slot has one payload word. A second value would need storage behind the slot, and a copied kind must not have storage behind it.
- **Q:** Why does the declaration's order give the tags? **A:** Every value of the type then has one encoding, whichever region packs it.
- **Q:** Why refuse a payload that does not match the declaration rather than trust it? **A:** A module can declare the same type name again. A refusal costs speed, never an answer.

Resolved 2026-12-25, refs #1354.

- **Q:** Why are floats left out of `==` and `!=` on options and carried sums? **A:** Equality on the tag and payload word is exact for every payload except a float. Two zeros have different bit patterns and are equal, and a not-a-number is equal to nothing, not even itself. Comparing the words would give a wrong answer for both, so `comparesByBits` refuses any kind whose payload is a float and the evaluator answers.
- **Q:** Why does a sum check every variant rather than the one in use? **A:** A value of the sum can hold any variant, and the instruction runs on the whole register. One float variant would make the comparison wrong for some value, so the rule is decided once for the type.

Resolved 2026-12-25.

- **Q:** Why read every item of an array rather than the first? **A:** An array of a `dynamic` type holds values of
  several kinds. Reading the first item gave every other item its kind, so a loop read a float or a bool as a record.
- **Q:** Why compare each item with `holdsKind` rather than build its kind? **A:** A value that the kind already
  describes is accepted as it is. Building a record or sum kind for each item is avoided when the kind found so far
  already describes it.
- **Q:** Why keep the loop on the evaluator when items do not join? **A:** Two items with no common kind have no one
  register kind, so the tagged VM cannot hold the array.

Resolved 2026-12-25.

- **Q:** Why may a map not stand inside another value? **A:** A lookup may index a map in place. A second holder of the same table would see that change without a write the plan could account for, so a map is refused wherever a value would nest it.

Resolved 2026-12-25.

- **Q:** Why may a variant hold more than one part when a slot has one payload word? **A:** The parts that fit the slot stay in it. Any other parts are laid out behind the slot as a record, and the slot points at them. A part whose kind the declaration does not give is pending until a value shows it, so a sum's kind comes from its values as well as its declaration.

## Referenced by

[[Eval Vm Tagged]] · [[src/Pudu/Eval/_MOC]]

## Array classification

Classifying an array reads every item. Each item is first tested with `holdsKind` against the kind found so
far. `holdsKind` compares the value with that kind and does not build the value's own kind. An `Option` is held
by `None`, or by `Some` of its payload's kind; a sum is held by its variant table; a tuple is held item by item;
an empty array or map is held by any kind of its own. An item that the kind does not hold is classified and
joined with `joinKind`. An array whose items do not join stays unclassified, and the loop stays on the evaluator.

A `dynamic` element type holds values of several kinds, so the items of one array can differ in kind. Reading
every item keeps each kind visible, where reading only the first item gave every other item its kind.

An element is classified by `nestedKindOf`. A non-empty tuple whose items are all nested kinds classifies as
`KindTuple` of those kinds, and a record classifies field by field through `recordKind`. An array of tuples or
records therefore gets a kind and runs in the tagged VM. Text and bytes classify as elements.

## Carried sums (#1351)

- A sum is carried when the parts of each variant are kinds the VM carries. A part the declaration writes as a scalar, `Bool`, `Char`, an integer of 64 bits or fewer, or `Float`, has that kind. Any other part is pending until a value shows its kind. A variant with named fields, and a sum that holds itself, stay in the evaluator.
- `KindSum owner variants` names the declaration's variants in order, each with the kinds of its parts. The tag of a variant is its position in that order.
- Classifying a value reads the carried-sum table and refuses a value whose parts do not match the kinds the table gives them.
- An array of a sum is checked element by element, because a sum's variants do not share one set of part kinds.

## Nested kinds

- Arrays, records, tuples, text and bytes may hold one another. `isNested` admits each of them and refuses a map and a pending part.
- `sharesStorage` names the kinds written in place: arrays, records, tuples and maps. Text and bytes are never written in place, so they need no second holder to be known.
- `nestedKindOf` classifies a value that may stand inside another. A map keeps the kind `classifyValue` gives it at the top of a region.
- `holdsKind` accepts a bytes value for `KindBytes`, an array when every item is held by its element kind, and a record when its owner matches and each field is held at its declared place.

## Map keys and values

- A map's key kind is `KindInt`, `KindChar` or `KindStr`, as `isKeyKind` says. Its value kind is any kind `isNested` admits.
  A map may therefore hold text, arrays, records, tuples, sums and options as values, but never another map.
- `classifyValue` joins the keys of a map with one another, and its values through `nestedKindOf`. A map whose keys or
  values do not join stays on the evaluator.

## Sums join

Two sums of the same declared type with the same variant names join variant by variant, so a pending part in one takes
the part of the other. A sum whose variants name different tags does not join.


## Pending parts (#1411)

- `hasPending` reports whether a kind still has an open part: `KindPending` itself, or one inside an array, an option, a tuple, a record or a map.
- A sum does not count as pending. Its variants are met one at a time, so a pending part of one variant is not a part every value of the name holds.
- [[Eval Vm Tagged State]] `skipPart` reads `hasPending` for each name in the layout.
