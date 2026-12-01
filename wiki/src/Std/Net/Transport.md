---
type: module
path: "@root/lib/Std/Net/Transport.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, net, udp, unix, dns, ssrf, security]
aliases: [Std Net Transport]
---
# Std Net Transport

## Purpose

Extends `Std.Net` with UDP datagrams, owner-restricted (`0600`) Unix domain stream sockets, explicit DNS resolution, TCP socket options (`TCP_NODELAY`, `SO_KEEPALIVE`), and DNS-rebinding-immune SSRF-safe outbound connection (`isPublicIp`, `connectSafe`).

## Interface

- `UdpSocket`, `Datagram`
- `bindUdp`, `udpPortOf`, `sendTo`, `recvFromWithin`, `closeUdp`
- `listenUnix`, `connectUnix` (interoperate directly with `Std.Net.accept`, `send`, `receive`, `close`)
- `resolveHost(host: Str) -> Result[Array[Str], Net.NetError]`
- `setNoDelay`, `setKeepAlive`
- `isPublicIp(ip: Str) -> Bool`, `connectSafe(host: Str, port: Int, millis: Int) -> Result[Net.Connection, Net.NetError]`

## Resolved Grill Log

- **Q:** Resolve hostname once and connect to the validated numeric IP in `connectSafe`? **A:** Yes. _Rationale:_ Resolving twice introduces a DNS rebinding TOCTOU window (CVE-2025-69660 / CVE-2026-75583). Pinning the validated IP eliminates it.
- **Q:** Restrict Unix socket file permissions on `listenUnix`? **A:** Yes (`0600` by default). _Rationale:_ Prevents local privilege escalation from other OS users connecting to an unauthenticated IPC socket.

## Referenced by

[[Std Net]] · [[Backend Runtime Host NetExtra]] · [[Uses Net Transport]]
