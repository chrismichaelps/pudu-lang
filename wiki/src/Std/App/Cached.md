---
type: module
path: "@root/lib/Std/App/Cached.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, cache, shared-state]
aliases: [Std App Cached]
---
# Std App Cached
## Purpose
Answers kept in a [[Std App Shared]] store under a group name, so that every instance of a service shares one answer per key and one making of it at a time.
## Interface
`cached[V, E](store, group, millis)` — a cache whose answers stay `millis`. The value is written as JSON and read back as `V`.

`Caching` — `serveStale(millis)` keeps answers past their time for a window; `fetch(key, make)` answers the kept value or makes and keeps one; `keep(key, value)` puts an answer; `forget(key)` takes one out.

`Cached[V, E]` — the store, the group, the fresh and stale times, the reader and writer of values, and the in-process flight that shares one making among concurrent requests.
## Governance and algorithm
**The key is a name in the store.** A cache's name for a key is its group and its key, and a key whose name would exceed the store's limit is replaced by a digest. Two caches with different groups never share an answer.

**Concurrent requests share one making.** Requests for one key at the same time wait for one making through an in-process flight, so a popular answer is made once in this process and not once per request.

**Failed makings are not kept.** An answer that is an error is returned to the caller and not stored, so a failing source is asked again on the next request.

**A store that does not answer leaves the making to each request.** When the store fails, the cache makes the answer for each request, so a broken store degrades to no cache and not to an error.

**Stale answers are served while one instance renews them.** With `serveStale`, an answer past its fresh time but inside the stale window is returned at once, and one instance takes a renewal marker in the store and makes the new answer beside the request. Other instances go on with the old answer. The marker expires on its own after thirty seconds, so a renewal that died does not block renewals forever.

**A text that no longer reads as the type is absent.** When the type changes, the old text counts as a miss and is replaced by the next answer.
## Grill Log
- **Q:** Make every request wait for a fresh answer after expiry? **A:** No; the first request after expiry is answered with the old one while one instance renews it. _Rationale:_ a refresh that every request waits on makes a slow source visible to every caller at once. _Rejected:_ blocking refresh only.
- **Q:** Keep failed makings for a time? **A:** No. _Rationale:_ a stored failure would keep a source's outage in front of users after it recovered. _Rejected:_ negative caching.
- **Q:** Let a broken store fail the request? **A:** No; the request is made directly. _Rationale:_ a cache is an optimisation, and an outage in an optimisation should not become an outage of the service. _Rejected:_ propagating store errors.
- **Q:** Use the raw key as the stored name? **A:** No; a digest when the key is too long. _Rationale:_ the store has a name limit, and keys come from outside the program. _Rejected:_ truncating keys, which would make two keys share an answer.
## Referenced by
[[src/Std/_MOC]] · [[Std App]] · [[Std App Shared]] · [[Std Concurrent Flight]] · [[Std Crypto]]
