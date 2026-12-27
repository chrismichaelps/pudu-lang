---
type: module
path: "@root/test/Pudu/Backend/ArrayPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Array Programs]
---
# Backend Array Programs

Exports arraySuccessPrograms and arrayRefusalPrograms, for [[Native Arrays]].

Resolved Grill Log: every runtime method with its boundaries (clamping,
no-ops, -1); a variable updated in place beside copies taken before each
update, and a 2000-item build loop; `map`, `filter` and `reduce` with
callbacks that print, showing order and count; arrays of records, nested
arrays, equality and ordering inside tuples, `for` over records; an entry
returning an array. The refusals are `get` past the end (at the call), a
negative index (at the index), ordering arrays (E7001) and an overflow inside a
callback.

## Grill Log

- **Q:** Why does every runtime method get boundary cases? **A:** Clamping and empty inputs are where array methods diverge from their intent, so each method is run at its limits.
- **Q:** Why are the expected outputs written by hand? **A:** A hand-written answer does not share a bug with the implementation it checks.

## Referenced by

[[Native Arrays]] · [[Backend Module Programs]] · [[Backend Text Leak Tests]]

Resolved Grill Log (#828): Check same-binding reads, receiver snapshots across reassignment, and receiver-before-callback preparation.

Resolved Grill Log: Use a compound scalar operand in the build loop and
check a retained alias across compound updates. Use a zero divisor to
exercise diagnostic parity when receiver taking is unavailable.
Keep an owned element across a write to its source array, and use an
index that reassigns the source to check the retained receiver snapshot.

## Join and unary failures (#956)

Exercise direct and bound joins over empty typed arrays. Dynamic members join
when they all hold text and refuse when a member holds another implementation,
failing after both operands finish. The join programs use arrays of `dynamic`
elements, because the checker refuses every other non-text element type before
a program runs, so those cases never reach the runtime. The unit-member program
is removed for the same reason.
An array unary refusal also preserves
its operand output.

### Resolved Grill Log

compare the full streams and status to catch misplaced
method-value blame and accidental evaluation loss.

Resolved Grill Log. sortBy with an annotated tuple comparison asks the comparison at every merge step.

## Several update sites in one body (#1082)

Program "several update sites in one body keep earlier copies intact": a body
with more than one array update site keeps each earlier copy intact after the
later updates, because every taken receiver is released right after its update.
[[Backend Frame Bodies]] refs #1082
