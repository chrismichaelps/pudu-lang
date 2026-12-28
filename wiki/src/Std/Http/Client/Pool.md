---
type: module
path: "@root/lib/Std/Http/Client/Pool.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, client, connections]
aliases: [Std Http Client Pool]
---
# Std Http Client Pool
## Purpose
Keep finished connections between requests, by origin, so that a later request to the same origin can reuse one,
within stated bounds on how many are kept and for how long.
## Interface
`Keep` gives the bounds: connections per origin (`perOrigin`), in all (`whole`) and the idle time (`idleMillis`).
`keeping()` gives the defaults: eight per origin, sixty-four in all, and thirty seconds idle. `Pool` holds the
kept connections. `pool(keep)` makes an empty pool, `take(pool, origin)` gives back a connection that still
stands, `give(pool, origin, wire)` keeps one for later, `close(pool)` closes what is kept, and `waiting(pool)`
counts the connections kept.
## Governance and algorithm
The pool is one value shared by every task of a program. All changes to the kept connections happen under its lock,
and each change is a single step that returns the connections it removed, so that they are closed outside the lock.

**The last connection given back is the first taken.** `take` removes the most recently kept connection for the
origin. A connection is returned only if it has been idle for less than `idleMillis`, and its wire reports that
nothing is waiting to be read. Any connection that fails either test is closed, and the search continues.

**A connection is kept only when there is room.** `give` keeps a connection when the origin has fewer than
`perOrigin` and the pool holds fewer than `whole`. Otherwise the connection is closed at once. A pool that has been
closed keeps nothing.

**Closing ends what is kept and lets requests in progress finish.** `close` marks the pool closed and closes every
kept connection. A connection that is in use is not in the pool, so it is closed by its request when that request
ends.

**Origins are kept apart.** Connections are stored under the origin they were opened for, so a connection to one
host is never handed to a request for another.

## Grill Log
- **Q:** Hand out the oldest idle connection? **A:** No. The most recently returned connection is taken first, so
  connections that have stood idle longest are closed by the idle limit.
- **Q:** Keep a connection that the far end has closed? **A:** No. The quiet check closes it instead of handing it
  out.
- **Q:** Keep connections without a bound? **A:** No. The per-origin and whole limits bound what is kept, and the
  excess is closed when it is given back.
- **Q:** Keep connections after the pool is closed? **A:** No. A closed pool closes what it is given.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Client]] · [[Std Http Client Wire]] · [[Std Auth Oidc]] · [[Std Http Service]] · [[Std Concurrent]]
