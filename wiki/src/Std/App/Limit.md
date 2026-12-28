---
type: module
path: "@root/lib/Std/App/Limit.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, rate-limiting, http]
aliases: [Std App Limit]
---
# Std App Limit
## Purpose
Count how often one caller asks for a route, across every instance of a service that shares a store, and refuse the asks that exceed the rate.
## Interface
`perAddress(store, group, rate)` — a limit on each client address under the name of what it protects. Two limits with one group and one store count together.

`Limit` — the store, the group, the rate, the function that names the caller, and what happens while the store does not answer.

`Adjusting` — `by(caller)` counts by something other than the address, such as an account; a request for which the caller function answers nothing is not counted. `whenFailing(failing)` chooses between admitting and refusing while the store fails. `step()` returns the limit as a middleware around handlers.

`Failing` — `Admit` or `Refuse`.
## Governance and algorithm
**The count lives in the store, not in the process.** A limit kept in one process allows each instance its full rate, so a service on four instances admits four times what it states. Counting in a shared [[Std App Shared]] store makes the rate a property of the service.

**A caller is named by a digest.** The caller is written into the store under a digest of its name, because an address or an account is not a fit for a table of counters and may be longer than a name the store accepts.

**A request that names no caller is not counted.** The caller function may answer nothing, and such a request passes without touching the store. A limit that counts by account therefore does not count anonymous requests against an address it was never meant to hold.

**A refused request says when to come back.** A refusal answers with the number of seconds until the next allowed request, rounded up, so a client that waits that long is not refused again for the same reason.

**A store that does not answer is a choice the program makes.** While the store fails, `Admit` lets the request through and `Refuse` answers unavailable with a one-second wait. The default is `Admit`, so a broken store does not make a service refuse every caller; a program that must not exceed its rate chooses `Refuse`.

**The failure table is a constant.** The two failure behaviours are a table keyed by the failure kind, not a branch on it, so adding a kind adds an entry.
## Grill Log
- **Q:** Count in process memory? **A:** No, by default; the store is the program's choice. _Rationale:_ an in-process count multiplies the rate by the number of instances. _Rejected:_ a per-instance counter as the only option.
- **Q:** Store the caller's name as written? **A:** No; under a digest. _Rationale:_ addresses and accounts are not counter names, and a digest keeps the table's keys bounded. _Rejected:_ raw caller names as keys.
- **Q:** Refuse anonymous requests? **A:** No; a request the caller function names nothing for is not counted. _Rationale:_ a limit on accounts must not refuse people who have no account. _Rejected:_ a shared bucket for anonymous requests.
- **Q:** Default to refusing when the store fails? **A:** No; the default admits. _Rationale:_ a store outage should degrade a rate limit, not take the service down. _Rejected:_ refusing by default.
## Referenced by
[[src/Std/_MOC]] · [[Std App]] · [[Std App Shared]] · [[Std Http]]
