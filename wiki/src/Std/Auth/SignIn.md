---
type: module
path: "@root/lib/Std/Auth/SignIn.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, auth, signin, session]
aliases: [Std Auth SignIn]
---
# Std Auth SignIn
## Purpose
Carry a sign-in from one instance of an application to a provider and back, so that a sign-in begun by one
instance can be finished by any other instance that shares the store.
## Interface
`SignIn` joins an `Oidc.Provider`, a `Shared.Store`, a session `Carrier` and an answer for failures. `Arrival`
holds the identity a provider signed and the page the person was going to. `Account` gives the application's own
identity and session values. `SignInError` names `Unknown`, `Declined`, `Provider`, `NotKept`, `NoSession` and
`NoEntropy`. `through(provider, store)` builds a `SignIn`. The `Welcoming` trait gives `carriedBy`,
`whenFailing`, `begin`, `complete`, `starting`, `arriving` and `leaving`. `explain` and `statusOf` describe a
failure for a log and for a response.
## Governance and algorithm
**A sign-in is kept in the shared store while it is on its way.** `begin` creates a verifier, a nonce and a state,
and records them under a key derived from the digest of the state, with a lifetime of ten minutes. Because the
store is shared, the instance that receives the return need not be the one that began the sign-in.

**The browser that began a sign-in must be the one that finishes it.** `begin` gives the browser a cookie holding a
random value, and stores only the digest of that value with the sign-in. `complete` requires the cookie, compares
the digest of its value in constant time, and refuses a sign-in whose browser does not match. A sign-in begun in
another browser is therefore `Unknown`.

**A sign-in is used once.** `complete` removes the stored sign-in before it accepts the return. Of two requests that
carry the same state, only the one that removes it proceeds; the other finds nothing and is `Unknown`.

**The issuer on the return must match.** A return that names an `iss` other than the configured issuer is refused as
`Unknown`, before the code is exchanged.

**The landing page is kept within the site.** The page a person was going to passes through the safe redirect
check, and anything refused falls back to the home address. The `starting` route reads the target from `return`.

**The session begins only after the identity is accepted.** `arriving` completes the sign-in, asks the application
for the account behind the identity, and then begins a session with the account's identity and values. When the
application refuses the account, its answer is returned instead of a session.

**Sign-out ends the session before the provider's.** `leaving` ends the local session first, and then sends the
browser to the provider's end-session address, or to the address given when the provider has none. It is a route
for POST so that a link cannot sign somebody out.

**Failures keep their category.** `statusOf` answers 400 for `Unknown`, 403 for a declined sign-in, 502 for a
provider failure, and 503 for the rest. The default answer is a bare problem response with that status.

## Grill Log
- **Q:** Keep pending sign-ins in the memory of the instance that began them? **A:** No. They are kept in the shared
  store, so a return that reaches another instance can still be finished.
- **Q:** Store the browser's cookie value in the store? **A:** No. Only its digest is stored, so the store does not
  hold a value that would let a stolen record finish a sign-in.
- **Q:** Finish a sign-in that was begun in a different browser? **A:** No. The browser digest must match, and the
  refusal is `Unknown`.
- **Q:** Accept the same sign-in twice? **A:** No. The record is removed before the return is accepted.
- **Q:** Send a person to any landing address they name? **A:** No. The address passes the safe redirect check and
  falls back to the home address when refused.
- **Q:** Sign out through a link? **A:** No. The sign-out route is declared for POST, so a link cannot end a session.

## Referenced by
[[src/Std/_MOC]] · [[Std Auth Oidc]] · [[Std Auth OAuth]] · [[Std Http Safe]] · [[Std Http Server Route]] · [[Std App Sessions]] · [[Std App Problem]] · [[Std Crypto]]
