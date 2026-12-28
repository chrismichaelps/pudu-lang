---
type: module
path: "@root/lib/Std/Concurrent/Renewed.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, concurrency, cache]
aliases: [Std Concurrent Renewed]
---
# Std Concurrent Renewed
## Purpose
Hold a value that somebody else publishes and changes now and then, serve it while it is fresh, and renew it without
making every caller wait for the renewal or ask the publisher each time.
## Interface
`Terms` gives three durations in milliseconds: `fresh`, `kept` and `rest`. `Renewed[T]` holds the terms, the maker
and the last good value. `renewed(terms, make)` builds one that makes its value when first needed. `current(source)`
answers the value as it stands, and `newer(source)` asks for a value made now, unless a making was too recent.
## Governance and algorithm
A value passes through three ages. Until `fresh` it is served as it is. Between `fresh` and `kept` it is still served,
and a new one is made in the background. Past `kept` it is no longer served, and the next request makes one.

**Only one making runs at a time.** Every request that needs a making joins the same flight, so a value is requested
from the publisher once however many callers ask. The shared answer is the same for all of them.

**A failed making keeps the last good value in service.** A failure is recorded with its message and the time it
happened, but the value that was served before stays held until it passes `kept`. A publisher that is down therefore
does not take the value away while it is still usable.

**Asking often for a value that cannot be made does not ask the publisher often.** Once a making has been tried,
`rest` is the least time before another is tried. While that rest runs, a request for a value that is past its
age is answered with the last failure rather than a new making, and `newer` answers the value in service instead.

**A background renewal ignores its own failure.** When a value is served while a newer one is made, the renewal runs
as a task and its outcome is recorded by the same path as any other making.

**Failures to read the held state are reported as text.** The error of an unreadable state is turned into a message
and handed to the caller, rather than being raised.

## Grill Log
- **Q:** Remove a value from service when its making fails? **A:** No. The last good value keeps serving until it
  passes `kept`, so a publisher outage does not stop a service that held a usable value.
- **Q:** Make a value once per caller who asks? **A:** No. Concurrent requests share one flight.
- **Q:** Ask the publisher on every request after a failure? **A:** No. The `rest` term spaces the attempts.
- **Q:** Make the renewal wait for the caller? **A:** No. Between `fresh` and `kept` the renewal runs as a background task
  while the held value is served.

## Referenced by
[[src/Std/_MOC]] · [[Std Concurrent]] · [[Std Concurrent Flight]] · [[Std Auth Keys]] · [[Std Auth Oidc]] · [[Std Sync]]
