---
type: module
path: "@root/test-fixtures/stdlib/UsesSharedStore.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, shared, cache, limit, session]
aliases: [Uses Shared Store]
---

# Uses Shared Store

## Purpose and interface

Executable fixture for [[Std App Shared]] and the features that sit on it: [[Std App Shared Memory]], [[Std App Shared Table]], [[Std App Limit]], [[Std App Cached]] and [[Std App Sessions]]. Its exported `main` returns the number of held assertions.

The fixture runs its store checks over an in-memory store with a long time to live, then checks a contest in which sixteen tasks race to add one name and take a rate, so that exactly one add succeeds and exactly the rate's allowance is admitted. It checks the rate's wait and remaining count, and that a refused count reports the wait for the next one. The limit group checks per-address and per-key limits, the rejection status and `Retry-After` header, and both failure behaviours against a store that was never started. The cache group checks that concurrent requests share one making, that a failed making is not kept, that a long key is stored under a digest, and that a stale answer is served while a renewal runs. The session group checks sign-in, the cookie attributes, a change of values from several tasks, the end of a session by its identity, and expiry of a one-second lifetime.

The fixture also checks the in-memory store's eviction, and runs the database store and its sweeping stage when `PUDU_FIXTURE_DATABASE` is set or by default in memory, checking that an expired name is swept.

## Grill Log

- **Q:** Should a sixteen-way race be checked by timing? **A:** No. The fixture asserts counts, so a fast machine and a slow one reach the same result.
- **Q:** Should a broken store refuse or admit requests? **A:** The fixture checks both behaviours. The default admits, and a limit that is set to refuse answers 503 while the store does not answer.
- **Q:** Should an expired session be checked by waiting? **A:** It is checked by a one-second lifetime and a short sleep, the only waiting in the group.

## Referenced by

[[Std App Shared]] · [[Std App Cached]] · [[Std App Limit]] · [[Std App Sessions]] · [[Std App Shared Table]]
