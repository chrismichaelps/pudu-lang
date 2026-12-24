---
type: module
path: "@root/src/Pudu/Backend/Emit/Bytes.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Emit Bytes]
---
# Backend Emit Bytes

## Purpose and interface

`bytesHelpers` gives the Bytes type its aggregate helpers (drop, show, equal,
compare, comparable), and `bytesFunction` names the runtime function for one
operation.

## Grill Log

- **Q:** How is the Bytes compare order chosen? **A:** By contents, the same byte order the text helpers already use, so the two stay consistent.

- Bytes order and compare by their contents, the order text already uses for
  its bytes.

## Dependencies and consumers

[[Backend Emit Cell]] · [[Native Bytes Runtime]]

## strided (#846)

`BytesStridedOf` calls `pudu_bytes_strided` from the `bytes_strided` part.

## Shared count release

Release calls `pudu_unshare` on the box count rather than decrementing it directly ([[Native Share Counts]]).

## Referenced by

[[Native Aggregate Emission]] · [[Backend Frame Values]] · [[src/Pudu/Backend/_MOC]]
