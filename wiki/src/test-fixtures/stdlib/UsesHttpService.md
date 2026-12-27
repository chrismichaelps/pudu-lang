---
type: module
path: "@root/test-fixtures/stdlib/UsesHttpService.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Http Service]
---

# Uses Http Service

## Purpose and interface

What a called service promises, checked against a real loopback server that answers exactly the bytes a script asks for.

The fixture starts a far server on the loopback address. Each path is a script: a status line and headers, a body, and whether the
connection is dropped after it. The far server counts the connections it accepts and the requests it reads, and keeps the last
request head, so a test can see what reached it.

The checks are grouped by what they prove:

- Reuse: an answer that ends where it says leaves its connection in the pool, a connection that states `Connection: close` or an
  HTTP/1.0 answer does not, and an answer with extra bytes behind it is not read as the next answer.
- Stale connections: a connection the far end let go of is replaced for a request that may repeat, and a request that may not
  repeat is sent once.
- Sharing: eight tasks share one pool that keeps two connections, and the kept count stays within the stated limit.
- Retry: an idempotent request is tried three times, a POST is tried once unless it carries an idempotency key, a `Retry-After`
  wait is honoured, and a budget stops the attempts.
- Breaker: a service's breaker rests after the stated failures and lets one trial through after the rest.
- Malformed answers: a doubled, non-numeric or wrong-length `Content-Length`, a bad chunk, an answer over the size limit and a
  request past its deadline each answer the stated error.
- The breaker by itself: a rate rule trips on a share of failures and a window restarts its count.

The program prints each statement that does not hold and answers how many hold. `main` returns that total.

Imports:

- `import Std.Http.Service as Service`
- `import Std.Http.Retry as Retry`
- `import Std.Http.Client.Pool as Pool`
- `import Std.Concurrent.Breaker as Breaker`
- `import Std.Net as Net`

## Grill Log

- **Q:** Why run the service against a real loopback server rather than a stub? **A:** Connection reuse, stale connections,
  framing and deadlines happen on the wire, and a stub does not show them.
- **Q:** Why does the far server drop some connections after an answer? **A:** A connection the far end has closed is the case the
  pool must detect and replace, and only a dropped connection produces it.

## Referenced by

[[Std Http]] · [[Std Http Service]] · [[Std Http Client]] · [[Std Http Client Pool]] · [[Std Http Retry]] · [[Std Concurrent Breaker]]
