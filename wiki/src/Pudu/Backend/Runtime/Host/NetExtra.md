---
type: module
path: "@root/src/Pudu/Backend/Runtime/Host/NetExtra.hs"
fidelity: Active
domain: "Compiler Backend"
subsystem: "architecture/BACKEND"
tags: [module, backend, runtime, host, net, udp, unix, dns, security]
aliases: [Backend Runtime Host NetExtra]
---
# Backend Runtime Host NetExtra

## Purpose

C11 host runtime extensions for UDP datagram sockets (`udp_bind`, `udp_send_to`, `udp_recv_from_within`), Unix domain sockets (`unix_listen`, `unix_connect`), explicit DNS resolution (`net_resolve`), and TCP socket options (`socket_set_nodelay`, `socket_set_keepalive`).

## Security Invariants

- **Unix domain sockets**: Enforces `sun_path` bounds (`< sizeof(addr.sun_path)`), rejects embedded NUL bytes, and applies `chmod 0600` on newly bound sockets to restrict local access.
- **UDP datagrams**: Caps per-receive buffer to 65535 bytes and uses `poll()` with monotonic deadline budgets so `recvfrom` never hangs indefinitely.
- **DNS resolution**: Returns deduplicated numeric IPv4/IPv6 addresses so callers can validate IPs once and connect directly to the pinned IP (preventing DNS rebinding TOCTOU).

## Grill Log

- **Q:** What does DNS resolution answer to the caller? **A:** Deduplicated numeric IPv4 and IPv6 addresses, so the caller validates each address once and connects to it directly.

- **Q:** Reuse the existing `pudu_host_socket_table` for UDP and Unix sockets? **A:** Yes. _Rationale:_ Accepted Unix connections immediately work with `socketSend`, `socketReceive`, `socketClose`, and `socketPort` without duplicating fd lifecycle management.

## Referenced by

Backend Runtime Host · [[Std Net]]
