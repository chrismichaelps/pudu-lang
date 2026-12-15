---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Auth/OAuth.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, auth, oauth, pkce, security]
aliases: [Std Auth OAuth]
---
# Std Auth OAuth

## Purpose

An authorization-code client for public applications: S256 PKCE, constant-time state checks, token parsing with refresh carry-over, offline grace, and retry backoff. The module holds the protocol and leaves transport to the host, so the same rules apply on every platform. [[Std Desktop Session]] drives it for desktop sign-in.

## Interface

- `Provider`, `Attempt`, `Tokens`, `OAuthError`, `Phase`
- `REFRESH_SKEW_MILLIS` — renewal lead time before expiry (60 000 ms).
- `challengeOf(verifier: Str) -> Str` — the S256 challenge of a verifier.
- `begin(redirect: Str) -> Result[Attempt, OAuthError]` — a fresh verifier and state from the secure random source.
- `authorizeUrl(provider: &Provider, attempt: &Attempt) -> Str` — the URL the system browser opens.
- `callback(attempt: &Attempt, query: Str) -> Result[Str, OAuthError]` — checks state first, then reads `error` or `code`.
- `secureEndpoint(endpoint: Str) -> Bool` — HTTPS, or plain HTTP to a loopback address.
- `checked(provider: &Provider) -> Result[Provider, OAuthError]` — refuses a provider with any insecure endpoint.
- `exchangeRequest`, `refreshRequest`, `revokeRequest` — form-encoded token and revocation requests.
- `tokens(response: &Http.Response, nowMillis: Int, kept: Option[Str]) -> Result[Tokens, OAuthError]` — reads a token response.
- `refreshAt`, `due`, `usable` — expiry arithmetic and the access token a request may carry.
- `settled(held: &Tokens, outcome: &Result[Tokens, OAuthError]) -> Phase` — the phase after a refresh.
- `retryDelay(attempt: Int) -> Int` — refresh retry wait in milliseconds.
- `bearer(request: &Http.Request, access: Str) -> Http.Request` — adds the bearer header.
- `explain(problem: &OAuthError) -> Str` — a sentence for the person or the log.

## Invariants

- Pure: the only I/O is the secure random source used for verifiers and states.
- PKCE uses the S256 method with a verifier of 32 random bytes (43 characters, RFC 7636).
- The state is checked first, in constant time. A request without this attempt's state can neither complete nor end a sign-in.
- Endpoints must be HTTPS, or plain HTTP only to loopback addresses.
- A refresh response that omits the refresh token keeps the one already held.
- A refresh that fails with `Network`, `TimedOut`, or a 5xx status keeps the session `Offline`. Any other refusal signs out.
- An access token is usable only before its expiry, in both `Active` and `Offline` phases.
- Retries double from one second and never wait longer than five minutes.

## Negative Logic

- The module does not verify ID tokens. `idToken` is untrusted until the caller verifies it against the issuer's keys.
- The module performs no network I/O. The host sends the requests it builds and feeds the responses back.
- The module never logs tokens, codes, or verifiers.

## Resolved Grill Log

- **Q:** Check the error before the state? **A:** No. A forged error without the state would end a sign-in that any web page could interrupt. _Rejected:_ error-first.
- **Q:** Sign out on any refresh failure? **A:** No. Unreachable or failing servers keep an offline session usable until its access token expires. _Rejected:_ signing out offline users.
- **Q:** Shared module or desktop-only? **A:** Shared. The protocol is the same on every host; only the transport differs. _Rejected:_ a desktop copy.

## Dependencies

Uses [[Std Bytes]], [[Std Crypto]], [[Std Http]], [[Std Json]], and [[Std Url]].

## Grill Log

- **Q:** Does a network failure end the session?
  **A:** No. A `Network` failure leaves the session usable offline, and `Offline` keeps tokens a refresh could not renew.
- **Q:** When are all tokens dropped?
  **A:** When the server revokes or rejects the refresh token. `SignedOut` then keeps nothing.
- **Q:** What happens when a refresh response omits the refresh token?
  **A:** The existing refresh token survives it.

## Referenced by

[[src/Std/_MOC]] · [[Std Desktop Session]] · [[Std Auth Jwt]]
