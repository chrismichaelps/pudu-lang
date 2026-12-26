---
type: module
path: "@root/test-fixtures/stdlib/UsesHttpServerOpen.pudu"
fidelity: Active
---
# UsesHttpServerOpen

## Purpose and interface
Fixture entry point for a server holding more connections open than its starting workers. `main`
starts a loopback server and returns how many of fourteen checks held; the protocol spec expects exactly
14. The checks cover three requests sent in one write, a request split across writes, a malformed
request after a good one, a bodiless 204, a HEAD answer's length, a 405 with `Allow`, a header break
replaced by a 500, a kept version that closes by default answered `Connection: keep-alive` beside
a closing one answered `Connection: close`, a pipelined version 1.1 answer that states no keep-alive, 40 quiet connections held open while another client is answered within five
seconds, and each quiet connection answered afterwards.

## Grill Log
Resolved: the quiet-connection count is above the starting worker count, so a server that serves only
its starting workers fails the check. Exact count 14 is required (#1366, #1367, #1368, #1374).
- 2026-12-25 **Q:** Test pipelining and idle connections in one fixture? **A:** Yes. _Rationale:_ both
  depend on the same bytes-after-a-request path, and one loopback server keeps the setup shared (#1367).
  _Rejected:_ separate fixtures that start a server each.

## Referenced by
[[src/test-fixtures/_MOC]] · [[Std Http]] · [[Protocol Evaluation Spec]]
