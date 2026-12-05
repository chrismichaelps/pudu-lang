---
type: fixture
path: "@root/test-fixtures/stdlib/UsesNetTransport.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [fixture, stdlib, net, udp, unix, dns, ssrf]
aliases: [Uses Net Transport]
---
# Uses Net Transport

## Purpose

Verifies UDP loopback datagram send/receive with timeout, Unix domain socket listen/connect/send/receive round-trip, explicit DNS resolution (`localhost`), TCP socket options (`setNoDelay`, `setKeepAlive`), and SSRF/DNS-rebinding refusal (`isPublicIp` and `connectSafe` blocking `127.0.0.1`, `169.254.169.254`, `10.0.0.1`, `::1`, `::ffff:127.0.0.1`) with byte-for-byte interpreter/native C11 parity.

## Resolved Grill Log

- **Q:** Require live internet access in the test fixture? **A:** No. _Rationale:_ All socket and DNS tests run strictly on loopback (`127.0.0.1` / `localhost`) and temporary Unix socket paths so CI passes offline and deterministically.

## Referenced by

[[Std Net]] · [[Backend Runtime Host NetExtra]]
