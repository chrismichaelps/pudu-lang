---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Http/Retry.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, http, retry, backoff]
aliases: [Std Http Retry]
---

# Std Http Retry

## Purpose and interface

Retries HTTP requests under a backoff policy.

- `type Backoff = { attempts, firstWaitMillis, maxWaitMillis, jitterPercent, budgetMillis }`;
  `backoff()` gives the default of three attempts, 100 ms to 2000 ms, 50 percent jitter and a
  5000 ms budget.
- `trait Adjusting` with `attempts`, `waiting`, `budget`, `jitter`, each returning a changed policy.
- `waitFor(base, attempt, seed)` gives the wait before an attempt.
- `worthRetrying(outcome)`: retries transport errors and statuses 429, 502, 503 and 504.
- `repeatable(request)`: safe methods, or a request carrying an idempotency key header.
- `send(request, limits, base, seed)`, `fetch(target, limits, base, seed)`, `describe(base)`.

## Grill Log

- **Q:** Why is a POST not retried unless it carries an idempotency key?
  **A:** A repeated read is a read, but a repeated charge is a second charge. A request that cannot be
  repeated is sent once, whatever the policy says.
- **Q:** Why is a 500 not retried while 503 is?
  **A:** A 500 says the request was received and failed while being acted on, so it may have partly
  happened. A 503 asks the caller to come back later.
- **Q:** Why is jitter subtracted from the wait rather than added?
  **A:** Reducing the wait keeps the configured maximum a real maximum.

## Referenced by

[[Std Http]]
