---
type: module
path: "@root/lib/Std/Auth/Oidc.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, auth, oidc, provider]
aliases: [Std Auth Oidc]
---
# Std Auth Oidc
## Purpose
Sign people in through an OpenID Connect provider: describe the provider, begin a sign-in, finish it from the code
the provider sends back, and check the identity the provider signed.
## Interface
`Registration` says how this application is known to a provider: issuer, client identifier, proof, redirect
address and scopes. `Metadata` holds the provider's published endpoints. `Provider` joins the registration, a
sender, renewed metadata, a key set and a clock leeway. `Identity` is the verified subject, its claims and the
tokens granted. `OidcError` names `NotReached`, `Misdescribed`, `Exchange`, `Token` and `Unfit`.
`provider(registration)` reaches the provider over kept connections, and `reachedBy(registration, sender)` reaches
it through any sender. The `Signing` trait gives `address`, `arrive`, `refresh`, `profile`, `verify` and `leaving`.
## Governance and algorithm
**Nothing is asked of the provider until somebody signs in.** The metadata and keys are renewed lazily, so an
application starts while its provider is down and fails only the sign-ins that need it.

**The description must name the issuer that was asked for.** The description document is read from the issuer's
well-known address, and its `issuer` must equal the configured issuer character for character. Its endpoints must
all use HTTPS; the authorization, token and key set endpoints are required, while profile and end-session
endpoints are optional. An issuer that is not HTTPS is refused before anything is sent.

**Provider requests are bounded.** Requests go over kept connections, take at most ten seconds, read at most one
mebibyte, follow no redirect, and may reach only the issuer's host. A request that carries secrets is not
redirected to another place.

**The scope `openid` is always requested.** It is added to the configured scopes when absent, because without it
the provider sends no identity token.

**An identity token is checked against the application and the sign-in.** Verification requires the configured
issuer and client identifier as audience, with the configured leeway for clock differences. Beyond the signature,
the identity must name a subject, carry issuance and expiry dates, and be for this client: when it has several
audiences it must name the party in `azp`, and that party must be this client. Its `nonce` must match the one the
sign-in began, compared without leaking the position of a difference.

**Profile data is accepted only for the same subject.** `profile` asks the provider's profile address with the
access token and returns the answer only when its `sub` equals the subject of the identity it was asked about.

**Sign-out names where to return.** `leaving` appends the client identifier and the return address to the
provider's end-session address, using `&` when the address already has a query and `?` when it does not. When the
provider has no such address it answers `None`.

## Grill Log
- **Q:** Contact the provider when the application starts? **A:** No. Metadata and keys are fetched when a sign-in
  first needs them, so a provider outage fails only those sign-ins.
- **Q:** Accept a description whose issuer differs from the one asked for? **A:** No. The names must match letter by
  letter, so one provider cannot speak for another.
- **Q:** Accept endpoints that are not HTTPS? **A:** No. Each endpoint is refused unless it uses HTTPS.
- **Q:** Follow redirects from the provider? **A:** No. Requests carry secrets, so a redirect is treated as a failed
  answer.
- **Q:** Ask for a scope list without `openid`? **A:** No. `openid` is added to the configured scopes, because a
  provider sends an identity token only when it is asked for.
- **Q:** Accept an identity token whose nonce differs? **A:** No. The nonce must equal the one the sign-in began.
- **Q:** Accept profile data about another subject? **A:** No. Its `sub` must equal the identity's subject.

## Referenced by
[[src/Std/_MOC]] · [[Std Auth SignIn]] · [[Std Auth Keys]] · [[Std Auth OAuth]] · [[Std Auth ClientProof]] · [[Std Concurrent Renewed]] · [[Std Http Client Pool]] · [[Std Http Client]]
