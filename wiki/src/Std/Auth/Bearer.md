---
type: module
path: "@root/lib/Std/Auth/Bearer.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, auth, bearer, token]
aliases: [Std Auth Bearer]
---
# Std Auth Bearer
## Purpose
Admit requests that carry a token a provider signed. A service that takes such tokens needs no session and
no secret of its own: the provider's published keys are enough to check them.
## Interface
`Bearer` pairs a `KeySet` with a `Jwt.JwtValidation` rule and a realm name. `tokens(keys, rule)` builds one
with the realm `api`, and `named(realm)` changes the realm. The `Admitting` trait gives `claims` (the verified
claims of the request's token), `identified` (a route handler that receives the claims), `granted` (the same,
for a required scope), and `step` (a middleware that lets only tokenised requests through). `scopesOf` reads
the granted scopes, `explain` says why a request was refused, and `BearerError` names the three refusals:
`Absent`, `Invalid(Keys.TokenError)` and `Lacking(scope)`.
## Governance and algorithm
A token is read only from an `Authorization` header whose scheme is `Bearer`, compared without regard to
case. A header in any other scheme counts as no token at all, so the request is refused as `Absent`.

**A token without an expiry is refused.** `claims` requires the verified token to carry an `exp` claim. A token
that verifies but names no expiry is answered as `Invalid` with the expired-token reason, so no token lives
forever by omission.

**The refusal depends on the cause.** `Absent` answers 401 with only the realm in `WWW-Authenticate`. An
invalid token answers 401 with `error="invalid_token"`. A token that lacks the wanted scope answers 403 with
`error="insufficient_scope"` and the scope named. When the keys cannot be had, the answer is 503 from the
problem response, with no challenge, because the failure belongs to this service and not to the token.

**Scopes come from either convention.** `scopesOf` reads a space-separated `scope` claim first, then a
space-separated `scp` claim, and finally a JSON list under `scp`. The first one present decides.

**Handlers and middleware carry the same check.** `identified`, `granted` and `step` each call `claims` once per
request and then either run the wrapped code or return the refusal, so a route cannot skip verification by
being wrapped differently.

## Grill Log
- **Q:** Accept a verified token that has no expiry? **A:** No. _Rationale:_ a token with no expiry would be
  valid until the keys change, which is not a lifetime the provider chose. _Rejected:_ treating a missing
  expiry as no limit.
- **Q:** Report a key-retrieval failure as an invalid token? **A:** No. The failure is answered 503 with no
  challenge, so a provider outage is not read as a rejected credential.
- **Q:** Read a token from a non-bearer scheme? **A:** No. Such a request has no token and is answered as
  `Absent`.
- **Q:** Read scopes from one convention only? **A:** No. A `scope` claim, an `scp` string and an `scp` list are
  all read, so providers that use either convention grant the same check.

## Referenced by
[[src/Std/_MOC]] · [[Std Auth Keys]] · [[Std App Jwt]] · [[Std Http Server Route]] · [[Std Http Server Guard]]
