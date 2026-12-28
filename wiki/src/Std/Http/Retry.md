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
- `worthRetrying(outcome)`: retries an outcome that `mayPass` or `askedLater` accepts. `askedLater(answer)` is
  statuses 429, 502, 503 and 504. `mayPass(problem)` is an unreachable address, a timeout or a malformed answer;
  a refusal of the request itself, such as an address not permitted or an answer too large, is the same the next time.
- `over(request, base, attempt, worth)` runs any attempt function under the same policy, so a service that is
  not a plain request can be retried by the same rules.
- `repeatable(request)`: the request may be sent twice, as `Http.isRepeatable` decides: an idempotent method, or a
  request carrying an idempotency key header. A request that cannot repeat is sent once.
- `send(request, limits, base, seed)`, `fetch(target, limits, base, seed)`, `describe(base)`.

## Grill Log

- **Q:** Why is a POST not retried unless it carries an idempotency key?
  **A:** A repeated read is a read, but a repeated charge is a second charge. A request that cannot be
  repeated is sent once, whatever the policy says.
- **Q:** Why is a 500 not retried while 503 is?
  **A:** A 500 says the request was received and failed while being acted on, so it may have partly
  happened. A 503 asks the caller to come back later.
- **Q:** Honour the wait an answer asks for in `Retry-After`? **A:** Yes, when it is longer than the computed wait,
  and capped at one day. _Rationale:_ a service that says when to come back should not be asked sooner.
- **Q:** Retry a refusal of the request itself? **A:** No. The same request is refused the same way the next time.
- **Q:** Start another attempt when its wait would pass the budget? **A:** No. The last outcome is returned.
- **Q:** Why is jitter subtracted from the wait rather than added?
  **A:** Reducing the wait keeps the configured maximum a real maximum.

## Referenced by

[[Std Http]]
