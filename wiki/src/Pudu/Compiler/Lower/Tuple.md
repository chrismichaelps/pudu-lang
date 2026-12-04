---
type: module
path: "@root/src/Pudu/Compiler/Lower/Tuple.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Tuple]
---
# Compiler Lower Tuple

## Purpose and interface

Export lowerTuple and lowerTuplePattern.

- A tuple literal lowers its members left to right. A Never member stops
  there: the tuple becomes the earlier members' effects and is Never.
- `t[i]` uses [[Compiler Lower Slice]] for its checked literal position.
- `let (a, (b, _)) = subject` runs the subject once into a hidden `$pattern`
  local, then declares each name from its position. Tuple patterns of names,
  wildcards and tuples cannot fail on a tuple; any other pattern refuses.

## Grill Log

- **Q:** Where do a record pattern's field types come from now that records are named by identity? **A:** From the record's layout through `recordFields` (#525).

- **Q:** Why a hidden local instead of re-reading the subject? **A:** The
  subject runs exactly once, as `matchPattern` sees one value.
- **Q:** What if the subject is Never? **A:** Evaluate it at its written
  location. The block stops before any bindings or later statements need
  to lower.

## Generic records (#552)

Pattern update only: `CoreRecordType` has an argument list; behavior is unchanged.

## Referenced by

[[Compiler Lower Body]] · [[Native Tuple Delivery]] · [[src/_MOC]]

## Record patterns (#521)

`let {at: {x}, n: (_, last)} = subject` binds through field reads; `{x}` is
`{x: x}`. Named record patterns are refutable in `let`, so the checker never
hands them here.

## Runtime layouts in products (#956)

Resolved Grill Log: Keep actual tuple member layouts through binding and indexing. A checked annotation still supplies the source type. A boxed tuple is indexed by selecting its held layout first.

## Tuple-checked bracket reads

Resolved Grill Log: [[Compiler Lower Slice]] owns indexing, including
the literal slot fast path for tuples. A tuple-checked receiver can
hold a different indexable value. A shorter held tuple uses the
runtime bounds diagnostic.

## Selected destructuring subjects

Resolved Grill Log: evaluate the subject once, test each held shape,
and publish bindings only after the entire pattern succeeds. Join
different successful layouts by binding position. Report E7013 at
the whole pattern using the original subject's runtime kind.

## Mutable destructuring

Resolved Grill Log. Publish each successful capture through
[[Compiler Lower Place]] using the original binding kind. Each
mutable name has its own layout requirements, including later loans.
## Owned pattern binders (#1028)

A destructuring binder adopts its local, so a part that owns a value needing
drop is dropped when the `let`'s scope ends. A wildcard keeps nothing: the
discard is lowered in [[Compiler Lower Body]] instead, where the value can be
dropped where the statement ends.

Resolved Grill Log: the tuple and record path publishes the parts it binds;
a wildcard publishes nothing, so it has no use for the root local that path
builds.
## Temporary tuple members (#1028)

When a member owns a value needing drop, evaluate every member into a held local before constructing the tuple. Transfer the members only after the tuple exists. A later member that stops therefore leaves earlier values visible to the scope drop table.

Resolved Grill Log: keep direct `CoreTuple` lowering when no member owns a temporary, so ordinary tuples add no ownership bookkeeping.

## Destructured subject release (#1104)

After `lowerTuplePattern` publishes all pattern bindings from its hidden `rootLocal` (and from `saved` when `publish` materializes a joined tuple carrier), it emits `CoreRelease` on those hidden locals whenever their type is an owned carrier. That drops the destructured wrapper immediately instead of keeping a second reference to every bound field alive until the enclosing function returns.

Resolved Grill Log:
- **Q:** Does `CoreRelease` interfere with `TailMove` or early failure in `publish`? **A:** No; `TailMove` treats `CoreRelease` as a read of the local so earlier member reads do not take it prematurely, and frame lowering skips statements after a stopped path while the frame drop table cleans up normally.
