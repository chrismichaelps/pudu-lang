---
type: module
path: "@root/lib/Std/Net/Read.pudu"
fidelity: Active
tags: [module, network]
aliases: [Std Net Bounded Read]
---
# Std Net Bounded Read

until reads a delimiter with a byte limit including the delimiter, using an absolute monotonic
clock deadline; exactly reads a count with the same deadline convention. Negative lengths and
empty delimiters fail. Each receive is capped to remaining admission bytes and remaining time.
EOF and empty reads refuse progress. A delimiter ending beyond the limit is never accepted.
Fragments are still accumulated as Bytes; this is not a zero-copy parser.

## Reading from bytes already received

`untilAfter(connection, arrived, marker, limit, idleMillis, readMillis)` reads a delimiter that may
begin in bytes already received, such as the rest of a previous read. A delimiter already present in
`arrived` answers without touching the connection. Otherwise, when `arrived` is empty the first byte may
take `idleMillis` from the call, and the rest of the delimiter then has `readMillis` from that byte. When
`arrived` holds bytes, the whole read has `readMillis` from the call. The limit counts the bytes of
`arrived` too, and the marker's tail is carried between reads as in `until`.

## Grill Log

- **Q:** Renew timeout for every packet? **A:** No; use one absolute deadline to bound slow drip.
- **Q:** Accept an oversized final delimiter chunk? **A:** No; cap reads before allocation.

- **Q:** Keep a buffer searched and copied whole on each read? **A:** No. _Rationale:_ the server's
  head reader paid the same growth as [[Std Net]] (#411); it now carries only the marker's tail
  and joins its pieces once.
- 2026-12-25 **Q:** Hold the whole read to one deadline when the connection is idle between requests?
  **A:** No. The first byte may take the idle wait, and the rest of the delimiter then has the read
  deadline from that byte. _Rationale:_ a kept connection may wait for its next request without that
  wait counting against a slow sender, and a slow sender stays bounded (#1366, #1367).

## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]]
