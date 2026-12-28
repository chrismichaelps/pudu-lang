---
type: module
path: "@root/lib/Std/App/TestClient/Jar.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, testing, cookies]
aliases: [Std App TestClient Jar]
---
# Std App TestClient Jar
## Purpose
The cookies one test browser holds, updated by each answer and read for each request, as a browser would hold them.
## Interface
`Jar` — the cookies held. `Kept` — a cookie's name, value, path, and the moment it ends, or nothing for one that lasts as long as the jar.

`empty()` — a jar with no cookies. `after(jar, headers, path, now)` — the jar after an answer to a request for `path` at `now`. `sent(jar, path, now)` — the cookies a request for `path` carries at `now`, closest path first.
## Governance and algorithm
**An answer replaces the cookie it names.** A `Set-Cookie` line removes the held cookie with the same name and path before it adds its own, so a later answer is the one that counts.

**A cookie that has ended is removed, not kept.** A cookie whose time has passed is not added, and the one it replaces is taken away, so an expired cookie is never sent.

**The attributes a browser reads are the ones kept.** `Path` places the cookie, `Max-Age` gives it a time from the moment of the answer, and `Expires` gives an HTTP date. When both `Max-Age` and `Expires` are present, the code keeps `Max-Age` whichever is written first. The comment on the function says the first one written wins, which the code does not do; see the note in the report on this page.

**A cookie with no path belongs to the folder it was set from.** The default path is the folder of the request that set it, and a cookie covers its own path and the paths below it.

**The closest path is sent first.** The cookies a request carries are ordered by path length, so a cookie for a deeper path is sent before one for its parent, as browsers order them.
## Grill Log
- **Q:** Keep an expired cookie in the jar? **A:** No; it is removed. _Rationale:_ an expired cookie sent to the server would be a request the browser would never make. _Rejected:_ keeping expired cookies and filtering on send.
- **Q:** Prefer `Expires` when both are given? **A:** No; `Max-Age` wins in the code. _Rationale:_ the code's rule is the one that runs; the comment that describes it differently is a documentation gap. _Rejected:_ `Expires` first.

## Source notes

- The doc comment on `ending` says a cookie naming both "goes by the first, wherever that is written". The code gives `Max-Age` priority in either order, so the comment and the behaviour differ.
## Referenced by
[[src/Std/_MOC]] · [[Std App TestClient]] · [[Std Http]]
