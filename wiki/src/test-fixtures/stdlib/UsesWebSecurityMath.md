---
type: module
path: "@root/test-fixtures/stdlib/UsesWebSecurityMath.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, security, websocket, sse, jwt, trace, math]
aliases: [Uses Web Security Math]
---
# Uses Web Security Math

## Purpose

End-to-end interpreter and native parity fixture exercising both happy paths and security refusal vectors for `Std.Http.WebSocket`, `Std.Http.Sse`, `Std.Auth.Jwt`, `Std.Trace`, `Std.Random` (`float`, `floatBetween`, `normal`), `Std.Math.Float` (`approxEqual`, `log`, `sign`, `smoothstep`, `remap`), and `Std.Concurrent.Coordinate` (`Barrier`).

## Resolved Grill Log

- **Q:** Test every CVE mitigation explicitly in the fixture? **A:** Yes — CSWSH origin rejection, WS smuggling (`Transfer-Encoding`), unmasked client frame rejection, oversized frame rejection, micro-fragment OOM cap, SSE CRLF/NUL injection, SSE max-line DoS, JWT `alg: none` bypass, JWT wrong secret, JWT expiry, and W3C all-zero trace/span IDs.

## Referenced by

[[Std Http WebSocket]] · [[Std Http Sse]] · [[Std Auth Jwt]] · [[Std Trace]]
