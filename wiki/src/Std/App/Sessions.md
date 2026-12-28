---
type: module
path: "@root/lib/Std/App/Sessions.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, sessions, authentication, shared-state]
aliases: [Std App Sessions]
---
# Std App Sessions
## Purpose
Sessions that every instance of a service can read, kept in a [[Std App Shared]] store, with the browser holding nothing but a random name.
## Interface
`over(store)` — sessions kept in the store, with the standard bounds and a cookie that is secure, hidden from scripts, and withheld from cross-site requests.

`Sessions` — the store, the bounds, the cookie that carries the name, and the handler answered to a visitor nobody has identified.

`Remembering` — `lasting` and `carriedBy` set the bounds and the cookie; `refusing` sets the answer for an unidentified visitor; `visitor` reads who a request came from; `begin` starts a session for an identity; `change` edits what a session holds; `finish` ends the request's session; `endAll` ends every session of an identity on every instance; `identified` wraps a handler so it receives the visitor.

`Visitor` — the identity, when the session began, and the values the session holds. A visitor nobody has signed in has an empty identity.

`SessionError` — no entropy, a store that did not answer, or a session changed by too many requests at once.
## Governance and algorithm
**Signing in always issues a new name.** `begin` answers the session with a fresh random name, and the name a request carried is ended by the same step. No call changes who a session belongs to while keeping its name, so a name known before sign-in is worth nothing after it.

**A name comes from the system's secure random source.** Thirty-two octets are drawn, encoded as base64url, and sent to the browser. Failing to draw them fails the sign-in rather than falling back to something predictable.

**The store is keyed by a digest of the name.** The store holds each session under a digest of its name, so a reader of the store cannot use what it holds to sign in as anyone.

**The store holds the session, the cookie holds only the name.** Who the session belongs to and what it holds stay in the store. A cookie that carried those would be editable by the browser that holds it.

**Ending every session of an identity is one write.** Each identity has an era recorded in the store. Each session records the era it began in. A session whose recorded era differs from the identity's current era is overtaken and reads as absent, so `endAll` ends sessions on every instance with one write and needs no list of them.

**Two bounds answer two questions.** The lifetime bounds how long a stolen name is useful. The idle bound measures from the last use, so a screen left open is ended. The bounds are in seconds and a bound of zero is no bound.

**The idle time is renewed in steps, not on every request.** A session is written again only after an eighth of its idle time has passed, so a busy session is written a few times in that time rather than on every request.

**Changes retry against other changes.** A change reads the session, edits its values and swaps the stored text only when the text is still the one read. It is tried sixteen times, after which it answers contended rather than looping.

**The clock is the store's and the request's, not a module clock.** Expiry is compared with the current time in milliseconds when a session is read, and the store's expiry rules apply to the stored text, so expiry is enforced in two places that agree.
## Grill Log
- **Q:** Offer a call that changes the identity while keeping the name? **A:** No. _Rationale:_ it is the session fixation attack, and every defence is a new name at the moment of sign-in; making that the only path removes the chance to forget it. _Rejected:_ a `setPrincipal` call and a separate regeneration step.
- **Q:** Derive the name from the identity so a lookup needs no store? **A:** No. _Rationale:_ then knowing somebody's identity is knowing their session name. _Rejected:_ derived names.
- **Q:** Keep one bound instead of two? **A:** No. _Rationale:_ the lifetime and the idle time answer different questions, and either alone leaves the other case open. _Rejected:_ lifetime only; idle only.
- **Q:** Put the session's contents in the cookie? **A:** No. _Rationale:_ the browser holds the cookie and could edit what it says.
- **Q:** End an identity's sessions by listing them? **A:** No; by a single era write. _Rationale:_ a list of sessions on every instance is a list that can be missed.
## Referenced by
[[src/Std/_MOC]] · [[Std App]] · [[Std App Session]] · [[Std App Shared]] · [[Std App Problem]] · [[Std Random]]
