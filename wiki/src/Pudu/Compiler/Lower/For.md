---
type: module
path: "@root/src/Pudu/Compiler/Lower/For.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower For]
---
# Compiler Lower For

## Purpose and interface

`lowerFor` lowers `for` as the evaluator's `evaluateFor` walks it, for a range
written with both ends in the loop head and for a type whose methods include
`begin` and `advance`. The loop is an ordinary `CoreLoopValue` under the loop's
own frame, so labels, `break`, `continue` and Never work as in `while`. The
loop's value is unit.

## Ranges

Both ends run once, start first, and must be `Int`, the type every range
element has in the evaluator. `next` holds the element about to be taken, and
each turn takes it before the body runs, so `continue` lands after the step. An
inclusive range compares `next` with its last element before stepping, so
`..=` up to the largest `Int` ends without an overflow. An exclusive one steps
only while below its end, where `end - 1` cannot overflow either.

## Sequences

The value runs once into a hidden local, `begin` runs once on it, and each turn
matches `advance(value, state)`: `None` breaks, and `Some((next, item))` stores
the new state before the body sees the item. That is the order `walk` uses.

## Binders

The binder is lowered with [[Compiler Lower Match]]'s `lowerPattern` against
the element, as an arm whose fallback is unit, so an element that does not
match skips the body, as `matchPattern` does in the evaluator.

## Resolved Grill Log

- **Q:** Why not rewrite to `while` in syntax? **A:** Generated syntax has no
  checked facts, and every lowering step reads facts at exact spans.
- **Q:** Break values? **A:** Checking rejects a value carried out of a `for`;
  the loop's value is unit either way.
- Range values held in variables, Str, tuples, arrays, sets and maps refuse
  until they have native forms.

## Dependencies and consumers

[[Compiler Lower Control]] · [[Compiler Lower Match]] · [[Compiler Lower Method]] ·
[[Compiler Lower State]] · [[Compiler Lower Types]] · [[Core IR]]

## Arrays (#556)

Resolved Grill Log: an array runs once, its length is read once, and each turn
declares the next item, as walking the evaluator's item list does.

## Body tails (#558)

The body goes through `droppedTail` from [[Compiler Lower Control]].

## Maps and sets (#561)

A map walks `entries()` and a set `toArray()`, listed before the body runs.

## Str, tuples and payloads (#562)

Resolved Grill Log: a Str walks `chars()`; a tuple runs once into a local and
walks its members (the checker makes them one type); a sum with no `begin`
and `advance` walks the payload of the variant it holds, through a match whose
arms answer arrays, after the sequence protocol was looked for, which is
`evaluateFor`'s order. Each lists its items before the body runs.

## Range values (#564)

A range value, or a written range missing an end, walks its values through
`RangeIterated`, which fails with E7001 "cannot iterate a range" when an end
is missing, as `evaluateFor` does once nothing else applies.

## Grill Log

- **Q:** Why is an array's length read once rather than on every turn?
  **A:** The array runs once and its length is read once; each turn reads the next item. This matches how the evaluator walks its list of items, so a mutation of the array during the loop cannot change the iteration.
- **Q:** Why does the loop's value stay unit whatever its body answers?
  **A:** `evaluateFor` answers unit, and the native loop follows it. The body's value is dropped after each turn.
- **Q:** What decides how a general sequence is walked?
  **A:** Its held layout. Ranges are the only sources read by their ends; other sources follow the layout of the value they hold.

## Referenced by

[[Compiler Lower Body]]

## Array runtime elements (#956)

Resolved Grill Log: a checked array uses the lowered receiver's element
carrier for the item local and its binder on every turn.

## Runtime keyed layouts (#956)

Resolved Grill Log: Iteration reads keys and entries with the lowered collection carrier. The binder uses the corresponding item layout.

## Exact stored range iteration

Keep the direct Int loop for written Int bounds. For a stored or
wider range, walk the exact cursor without materializing the interval.
Check boundedness before the body. Read the ordinary Int payload
when every visited member fits.

Resolved Grill Log: the iteration step uses exact arithmetic even
when the exclusive upper endpoint is beyond Int. An early break
consumes only the prefix reached by the loop.

## Exact Int layout

Resolved Grill Log: The exact cursor advances at mathematical precision. An out-of-range binder value exposes Int identity.

## Held iterable and binder layouts

Select the loop from the retained iterable value. Use the evaluator's order
for built-in sources, declared sequence methods, and sum payloads. A value
outside these sources reports E7001 at the loop after the iterable ran.
Tuples and sum payloads keep their individual layouts in an array of the
actual item carriers. Empty payloads evaluate the source and yield unit.

Resolved Grill Log. The lowered value already carries the representation
that the loop must read. Dispatch before building a cursor. A binder proved
impossible by [[Compiler Lower Match]] skips its body and leaves the cursor
advance intact. [[Backend Rendering Callable Programs]]

## Held sequence state and results

Settle the cursor from the initial state and every reachable next-state
layout in the advance results. Select the current state before calling
the advance body. Decode the returned variant and its pair independently
of the signature's original layout. Publish the next state before
testing the binder, including when the binder will skip the item.

Resolved Grill Log. Carrier discovery grows the set of reachable state
layouts and restarts lowering when a new one appears. A malformed step
fails at the loop after that call's effects, using its held variant or
value kind. A transfer from either method passes through the loop.
[[Backend For Programs]]
