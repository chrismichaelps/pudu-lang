---
type: module
path: "@root/test-fixtures/stdlib/UsesTls.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Tls]
---

# Uses Tls

## Purpose and interface

What a secured connection promises, checked without reaching the network.

The property worth checking offline is the one that matters most: a connection that cannot prove who it reached does not open. Every case here is a handshake that must fail, because a handshake that wrongly succeeds is indistinguishable from a correct one until somebody is reading the traffic.

Imports:

- `import Std.Concurrent as Concurrent`
- `import Std.Net as Net`
- `import Std.Result as Result`
- `import Std.Tls {Refused, TlsOperationTimedOut, Unresolved}`
- `import Std.Tls as Tls`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A port with nothing behind it is refused rather than waited on.

## Referenced by

[[Std Concurrent]] · [[Std Net]] · [[Std Result]] · [[Std Tls]]
