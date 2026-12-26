---
type: module
path: "@root/src/Pudu/Backend/Emit/Array.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Emit Array]
---
# Backend Emit Array

`arrayHelpers` writes the helpers one array type needs: drop, copy, make, the
updating methods, get, index_of, contains, show, equal, compare and
comparable. Each answers with a new reference. An update changes the buffer in
place only when the box has one owner (it grows the buffer and retains the
box), and copies it otherwise.

## Grill Log

- **Q:** Does an update to a shared array box copy before changing it? **A:** No. The buffer changes in place only when the box has one owner; otherwise the update copies it first.

- The edge cases are `Eval.Array`'s: insert and slice clamp, `pop` of nothing
  and `remove` out of range answer the array unchanged, `indexOf` answers -1.
- Ordering is `compareLists`: the first differing item decides, then the
  length. Equality is the members' own.
- Drop the initialized elements before using the runtime storage release
  helper for either inline or separate item buffers.

## Shared counts

Release of an array box calls `pudu_unshare` on the count ([[Native Share Counts]]). The in-place append path is taken when `pudu_sole` reports the box as held once, in place of a direct comparison with 1.

## Referenced by

Backend Emit Aggregate · [[Native Arrays]]

## Element replace (#649)

`replace` checks bounds against its site before changing anything, then
retains the new element before releasing the old one, so assigning an
element from itself is safe; the items change in place only for a uniquely
owned box.
