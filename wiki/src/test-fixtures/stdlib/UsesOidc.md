---
type: module
path: "@root/test-fixtures/stdlib/UsesOidc.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, auth]
aliases: [Uses Oidc]
---

# Uses Oidc

## Purpose and interface

What the sign-in and token checks promise, checked against a provider the fixture runs in process.

The fixture holds a provider whose description, key set, token answers and profile answers a test can change, and counts what is
asked of it. Two signing keys are fixed by name, and identity tokens are signed from claim lists the test builds.

The checks are grouped by what they prove:

- Keys: a published key set is read, a token is verified against the key it names, a token signed by a key the set does not hold
  is refused until the set is renewed, renewals are spaced by the rest term, and a set with no usable key is refused. An
  unreachable provider answers the verification as unavailable.
- Sign-in: a sign-in is begun with a PKCE challenge and a nonce and finished in the browser that began it, a return from another
  browser or without a browser is refused, a return cannot be used twice, the session carries the account the application gave,
  an account the application refuses gets its own answer, and a landing address outside the site falls back to `/`. Sign-out
  reaches the provider's end-session address.
- Refusals: identity tokens with a wrong nonce, issuer, audience, empty subject, or expiry outside the leeway are refused, an
  authorized party that names another client is refused, a token whose payload was altered is refused, the client secret is sent
  in the refresh request body where the proof says so, and a profile about another subject is refused.
- Bearer: a request whose authorization header carries a verified token is admitted, with the scheme matched without regard to
  case. Granted scopes are read from the `scope` or `scp` claims, a request for a scope the token lacks answers 403 with the scope
  named, a token that is not verified answers 401 with `invalid_token`, and a request with no token answers 401 with the realm.

The program prints each statement that does not hold and answers how many hold. `main` returns the total.

Imports:

- `import Std.Auth.Oidc as Oidc`
- `import Std.Auth.Keys as Keys`
- `import Std.Auth.SignIn as SignIn`
- `import Std.Auth.Bearer as Bearer`
- `import Std.Auth.ClientProof as ClientProof`
- `import Std.App.Shared.Memory as Memory`

## Grill Log

- **Q:** Why build the provider in process rather than against a real identity provider? **A:** The checks depend on exact answers
  the test must control, such as a wrong nonce or a key set that changes, and a live provider cannot be made to give them on demand.
- **Q:** Why count the requests the provider receives? **A:** Keys and metadata are fetched lazily and renewed on a schedule, so
  the number asked is part of what is promised.

## Referenced by

[[Std Auth Oidc]] · [[Std Auth SignIn]] · [[Std Auth Keys]] · [[Std Auth Bearer]] · [[Std Auth ClientProof]]
