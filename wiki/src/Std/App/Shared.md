---
type: module
path: "@root/lib/Std/App/Shared.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, state, cache, rate-limiting]
aliases: [Std App Shared]
---
# Std App Shared
## Purpose
Short texts kept under names with a time to live, shared by every part of a program that holds the same store, and by every instance of a service whose store is a database.
## Interface
`Store` — a record of operations over texts under names: read, write, add only when absent, swap only when the text is what was expected, extend, remove, take one count against a rate, and sweep expired names.

`Sharing` — the same operations with their checks: a name has one to two hundred characters, a time to live is from one millisecond to ten years, and a rate allows from one to a million in its time.

`Rate` — how many times something may happen, `most`, in any `millis`. `Taken` — whether one more is allowed, how many more would be at this moment, and the milliseconds until the next. `Kept` — a text and the milliseconds it has left.

`sweeping(store, millis)` — a lifecycle stage that removes expired names at an interval while the service runs.

Where the texts are is the strategy the store is built with: [[Std App Shared Memory]] for this process, [[Std App Shared Table]] for a database table every instance reads.
## Governance and algorithm
**Every operation is one step.** No operation on a store can be interleaved with another on the same name, so programs that share a store need no lock of their own. The check-then-set that a caller would otherwise write is a single operation such as `add` or `swap`.

**A time to live is required.** Every write names how long its text stays, so nothing is kept forever by accident. A long-lived text is a long time to live, not an absence of one.

**Expiry is judged, not swept.** An expired text reads as absent whether or not a sweep has removed it. The sweep only reclaims space, so the sweeping stage is a matter of memory and not of correctness.

**A sweep stops after a batch.** One sweep removes at most a thousand names. A stage that finds a full batch sweeps again at once, and one that finds fewer waits for its next turn, so a sweep never holds the table for a long pass.

**Rate limiting is an arithmetic of one moment.** A rate is a pace: each allowed count moves a moment later by an equal step, and a count is refused when it would move the moment more than one full rate-window away. A burst up to the rate is allowed, and a refusal reports the wait until the next count fits. The arithmetic lives in [[Std App Shared Pace]], so every store answers the same way.

**The store belongs to the program.** A store is a value the program creates and passes where it is needed. Nothing here is global, so two programs or two tests do not share texts unless they were given the same store.
## Grill Log
- **Q:** Offer a lock to callers instead of single-step operations? **A:** No; each operation is atomic on its own. _Rationale:_ a lock held across a store call is held across a network round trip in a shared store, and a lock left by a crashed holder blocks every instance. _Rejected:_ caller-held locks.
- **Q:** Allow a text with no time to live? **A:** No; every write names one. _Rationale:_ a text kept forever by omission is memory nobody chose to hold. _Rejected:_ optional lifetimes.
- **Q:** Remove expired texts at the moment they are read? **A:** Reads treat them as absent; removal is for space. _Rationale:_ correctness should not depend on a sweep having run. _Rejected:_ sweep-before-read as the only expiry.
- **Q:** Let one sweep remove every expired name? **A:** No; one batch at a time. _Rationale:_ a large sweep holds the table for as long as it takes. _Rejected:_ unbounded sweeps.
## Referenced by
[[src/Std/_MOC]] · [[Std App]] · [[Std App Cached]] · [[Std App Limit]] · [[Std App Sessions]] · [[Std App Shared Memory]] · [[Std App Shared Table]]
