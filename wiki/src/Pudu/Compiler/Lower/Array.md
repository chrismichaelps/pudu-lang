---
type: module
path: "@root/src/Pudu/Compiler/Lower/Array.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Array]
---
# Compiler Lower Array

## Purpose and interface

Arrays under [[Native Arrays]]: `lowerArrayLiteral`, `lowerArrayMethod`,
`lowerArrayLoop`, `reboxArray`, `literalElementCarrier` and `takeReceiver`.

## Methods

The receiver runs before the supplied arguments. `length`,
`isEmpty`, `get`, `indexOf`, `contains`, `push`, `pop`, `insert`, `remove`,
`slice`, `concat` and `reverse` are runtime calls. `join` also calls the
runtime after any required dynamic member extraction. `map`, `filter` and `reduce` become loops: the closure and the
array run once into hidden locals, the length is read once, and the closure is
called per item in order, with `reduce` passing the accumulator first, as
`foldM` does. A method the native subset lacks (`sortBy` for now) refuses by
name.

## Element types

The checked type at the literal or receiver decides the element type. An open
variable is admitted only at a literal `[]`, which holds no item, so a unit
layout serves. Anywhere else it may stand for a type real values have (#557),
and it stays unrepresented.

## Taking the receiver

`x = x.push(...)`, and likewise `pop`, `insert`, `remove` and `concat`, replace
`x`. `takeReceiver` takes it only when the argument expressions can neither
observe the cleared binding nor transfer before the assignment completes.

## Grill Log

- **Q:** What decides the element carrier of an array literal? **A:** literalElementCarrier chooses it from the lowered element types, so the literal's cells match what its elements hold.

Array arity failures share the diagnostic used for a retained array method
in [[Compiler Lower Arguments]].

- **Q:** Why loops rather than a runtime `map`? **A:** A runtime helper would
  have to call back into the frame engine from C. As a loop, the closure call
  is an ordinary call through a value with depth checks and diagnostics.
- **Q:** Can taking clear a binding that an argument observes? **A:** No.
  Scalar literals and reads of a different local qualify. A compound
  operand qualifies only when its operations are total on the represented
  scalar inputs and each of its operands qualifies. Integer remainder needs
  a nonzero in-range literal divisor. Calls, receiver reads, assignments,
  transfers, and operations that can report a diagnostic retain the receiver
  snapshot. The runtime still checks for aliases before updating the buffer.
- Index failures report at the index (`readIndex`), `get` failures at the call.

## Dependencies and consumers

[[Compiler Lower State]] · [[Compiler Lower Types]] · [[Compiler Lower Control]] · [[Core IR]]

## sortBy and Str indexing (#558)

Resolved Grill Log: `sortBy` evaluates the array and then the closure into
hidden locals and hands them to [[Compiler Lower Sort]]. `text[i]` is
`charAt`, which fails exactly as `readIndex` does. Hold the text before the index runs.
`collect`, `stops` and `stopped` are exported for [[Compiler Lower Slice]].

## Loops over converted receivers (#564)

Resolved Grill Log: `lowerArrayLoop` runs `map`, `filter` and `reduce` over a
receiver retained before the arguments. Conversion to items runs after
all operands, which is how a range's values feed the same loops.
`receiverOperands` and `arrayMethodWith` hold what the two share.

## Key array fallback

An array literal with no array type recorded by the checker at its span falls back to the members' type when every member has the same native type. This covers the key array built for `[]` through Std.Index, which has no span of its own.

Resolved Grill Log: Why not record the key array's type in the checker? A one-index array key shares the index's own span, which already holds the index's type; the members are each unified with the key's element type, so their common type is the checked one.

## Tuple parts and array items (#1408, #1409)

`at`, `first` and `last` lower through `itemRead`: a `Some` of the item when the position is inside the array, and `None` otherwise. `first` and `last` take no position, and `last` reads the position one before the length (#1408).

## Referenced by

[[Compiler Lower Body]] · [[Compiler Lower For]] · [[Native Arrays]]

takeReceiver also takes the local for ArrayReplaceAt. (#649)

## Dynamic items (#846)

An array literal whose expected element is `dynamic` widens each item of an
implementing type before the equality check, so a homogeneous dynamic array is
admitted. Resolved Grill Log: widening happens after every item ran and keeps
the literal's element type.

Resolved Grill Log (#887): a byte literal is an independent operand, like the
other literals, when an array method may take its receiver.

## Join on checked arrays (#956)

Lower direct and bound calls through `ArrayJoinWith` with the receiver's
exact element type. If a dynamic element can hold text, walk the retained
receiver in order and extract each checked text variant into a text array.
A different variant takes the ordinary invalid-member diagnostic. Dynamic
traits without a text variant use the non-text path.

### Resolved Grill Log

even when the element type differs from Str, the receiver
and separator finish before the runtime distinguishes an empty array from
one with an invalid member.

## Dynamic arguments to runtime methods (#956)

Resolved Grill Log: widen each supplied operand to its checked method
parameter before selecting the runtime call. This shares the array literal
conversion while preserving source arity and receiver-first evaluation.

## Runtime element carriers (#956)

Resolved Grill Log: checked types decide which operations are available.
Array construction and mutation encode every member in the chosen native
element layout. An update or concatenation that needs a broader layout
copies the retained source entries into the new layout. A read or
same-layout transformation uses the layout from the lowered receiver.
The receiver and arguments each run once in source order.

## Native callback signatures (#956)

Resolved Grill Log: array traversal uses the callback's exact frame
signature and preserves its result carrier when mapping. A reducer
uses a consistent accumulator layout for initialization, callback
input and subsequent turns. Receiver, callback and initial value
keep their source evaluation order.

## Joining selected text carriers (#956)

Resolved Grill Log: a boxed element contributes text only when its
held value is text. Evaluate the receiver and separator before walking
the array. An empty array joins without selecting a payload.

## Stored runtime callbacks (#956)

Resolved Grill Log: traversal uses the same call shape for each
selected callback body. Mapping keeps every reachable result layout;
reduction projects callback results into its accumulator.

Resolved Grill Log: pass the callable specializer through array and range
traversal without changing how the written operands are evaluated.

## Runtime keyed layouts (#956)

Resolved Grill Log: Keyed collections reuse the array reboxing loop for keys and entry pairs.

## Mutable slot layout discovery (#956)

Resolved Grill Log: Array layout projection shares the widening operation used by mutable slots and keyed collections.

## Selected receiver layouts (#956)

Resolved Grill Log: Index the held array or text using its actual layout. Evaluate the index before reporting an unsupported receiver.

## Selected invocation arguments (#956)

Resolved Grill Log: Stop collecting at an argument that transfers control. Consumers preserve the evaluated prefix.

## Selected numeric keys

Scalar indexing retains the receiver before the key. Select both
held layouts only after their effects. Wider integers use the
existing bounds checks for arrays and text. If a check admits an
alternate tuple receiver, the position selects its actual payload.

Resolved Grill Log: a noninteger key produces the same receiver-kind
failure as the evaluator. A wider out-of-range integer remains an
index bounds failure, reported at the key.

## Exact range callback inputs

A range can materialize outside the ordinary Int layout. The shared
loop converts that array after the supplied callback and seed have
run. Its callback signature receives the retained element layout.

Resolved Grill Log: ordinary array loops reuse identity conversion.
The wide range arm specializes callbacks for exact Int elements.

## Dynamic array elements

Resolved Grill Log: project each element into the declared dynamic
layout, including reads of runtime alternatives.

## Held collection member selection

Resolved Grill Log: Array calls consume a retained receiver supplied by member selection. Callback specialization and copy-on-write continue to use its actual element layout.

## Concrete held literal members

Resolved Grill Log. Join the represented members after checked
projection. Keep element layouts needed for their actual values.
Share this rule with set literals. Empty literals keep the checked
element layout.

## Held array method arguments

Resolved Grill Log: validate held array method slots after all operand
effects. Preserve unconstrained elements through structural widening.
Array method positions wrap before indexing, including values beyond
Int. An incompatible concatenation or separator keeps its specific
runtime diagnostic.

## Traversal callback failures

Resolved Grill Log: [[Compiler Lower Array Loop]] owns invocation
and predicate validation. The collection call retains its receiver
and callback before traversal.

Resolved Grill Log: [[Compiler Lower Slice]] owns bracket key dispatch,
including scalar reads. Array methods continue to use their own
position semantics.

Resolved Grill Log: the replacement receiver move also covers a function call
that borrows the assigned local, when no other operand reads it; the call
receives the local by move. [[NATIVE-OWNERSHIP]]

## Temporary array operands (#1028)

An array literal keeps each consumed member's owner live while later members and layout projections run. Store the completed array before transferring those owners into it; a failing member or projection leaves earlier members for scope cleanup.

Resolved Grill Log: the no-owner path keeps the existing literal lowering; source-order declarations on the owner path remain inside the completed expression.

## Keyed receivers taken (#1019)

`takeReceiver` also moves the receiver of a map or set `insert`, `put` or `remove` when the receiver is the local being assigned and every argument is independent of it. `m = m.insert(...)` then rewrites the map's own tree. The independence test is the one used for arrays.

Resolved Grill Log: an argument that reads the binding stops the move, so the update observes the value it would have observed before.

## Literal arguments of a taken receiver (#1104)

`takeReceiver` also counts an array literal as an independent argument when
every element is independent of the receiver. `out = f(out, [7u32, 3u32])`
therefore passes `out` by move, and the literal is built before the call.

Resolved Grill Log: Why only literals of independent elements? Building the
literal before the call must not observe the cleared binding; independent
elements cannot.
