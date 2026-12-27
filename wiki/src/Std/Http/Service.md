---
type: module
path: "@root/lib/Std/Http/Service.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, client, service]
aliases: [Std Http Service]
---
# Std Http Service
## Purpose
Describe another service the program calls, once: where it is, how long a call may take, what is read back, whether calls
are retried and whether the program stops calling it while it fails. One value serves every task of the program, and its
connections and breaker are shared between them.
## Interface
`Service` holds the base address, a connection pool, the client limits, optional retry backoff, an optional breaker and the
headers sent with each request. `at(address)` builds one from an address such as `https://prices.example.com/v1`.
`ServiceError` is `Resting(millis)`, a service the breaker is not calling, or `Failed(ClientError)`. The `Calling` trait gives
`within`, `accepting`, `retrying`, `breaking`, `keeping`, `carrying`, `send`, `fetch` and `close`. `explain` gives a sentence for
a log.
## Governance and algorithm
Each step of the trait returns the service with one thing changed, so a service is described by a chain of steps read down the
page.

**The host of the address is trusted; redirects are not.** The service's client limits reach the host the address names, which
lets the program call an internal host it names itself. A redirect to any other internal host is still refused.

**A request is placed under the base address.** A path that begins with `/` or `?` is appended to the base, and any other path
is joined with a `/`. The headers the service carries are added to a request only where the request does not state them.

**A breaker is consulted before each attempt.** When a breaker is set, a call made while it rests is not sent, and answers
`Resting` with the milliseconds left. A breaker counts an answer as a failure when the status is 500 or above, or when the
call was unreachable, timed out, or was malformed. A refusal made by this program before anything was sent does not count.

**Retries are asked of each answer.** When backoff is set, the request is retried while an answer asks to be tried later, or a
failure is one that may pass. A `Resting` answer is never retried.

**The pool and breaker are shared.** Every call of the service uses the same connection pool, and the same breaker.

**Closing a service closes its kept connections.** `close` closes the connections that wait for a request, and requests in
progress finish on their own connections.

## Grill Log
- **Q:** Refuse every internal host, including the service's own? **A:** No. The host the program names is reached. A redirect to
  another internal host is still refused.
- **Q:** Count a refusal made before sending as a failure of the service? **A:** No. Only an answer or a failed connection speaks
  against the service.
- **Q:** Retry a call the breaker has refused? **A:** No. A resting answer is not retried.
- **Q:** Give each task its own connections and breaker? **A:** No. Both are shared, so every task sees the same state of the service.

## Referenced by
[[src/Std/_MOC]] · [[Std Http]] · [[Std Http Client]] · [[Std Http Client Pool]] · [[Std Http Retry]] · [[Std Concurrent Breaker]]
