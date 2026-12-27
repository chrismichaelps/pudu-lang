---
type: module
path: "@root/lib/Std/App/Shared/Memory.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, state, memory, testing]
aliases: [Std App Shared Memory]
---
# Std App Shared Memory
## Purpose
A [[Std App Shared]] store held inside this process, for one instance of a service and for tests.
## Interface
`store(capacity)` — a store of at most `capacity` names, on the monotonic clock. `timedBy(capacity, clock)` — the same over a clock the caller gives, in microseconds, so a test can set the time.
## Governance and algorithm
**A store in memory is bounded.** It holds `capacity` names, and a write beyond that releases the name that was used longest ago. A process that caches answers under a name per request therefore cannot grow without limit, and the least recently used answer is the one given up.

**Every change happens under one mutex and one cell.** A change reads the entries, computes the next entries and the answer together, and writes them back under a lock. The answer is computed from the entries it was given, so no two changes interleave.

**Expiry is compared with the clock given.** A text is alive while its expiry is later than the moment asked about. Reads, adds, swaps and extensions all take that moment from the same clock, so a test that gives a clock controls every expiry.

**The clock is in microseconds.** The rate arithmetic in [[Std App Shared Pace]] works in microseconds, so the store reads its clock in microseconds to match. The default clock is the monotonic clock, which does not move backwards when the system clock is set.

**Sweeping counts what it removes.** A sweep removes up to the number it is given and reports how many it removed, so the sweeping stage knows whether another batch is worth taking.

**Rate state shares the table.** A rate's count is kept as an entry whose expiry is the moment it is next free, in the same table as texts, so one expiry rule covers both and no second table is needed.
## Grill Log
- **Q:** Bound the in-memory store by count or by size? **A:** By count. _Rationale:_ the names and texts a program keeps here are short, and a count is what a program can reason about. _Rejected:_ byte budgets.
- **Q:** Read the system clock for expiry? **A:** The monotonic clock by default, and a given clock for tests. _Rationale:_ a system clock change would otherwise extend or end every text at once, and tests should not wait. _Rejected:_ wall-clock expiry.
- **Q:** Keep rate counts apart from texts? **A:** No; they share the one table. _Rationale:_ one table with one expiry rule has fewer ways to disagree. _Rejected:_ a separate counter table.
## Referenced by
[[src/Std/_MOC]] · [[Std App Shared]] · [[Std App Shared Pace]] · [[Std LruCache]]
