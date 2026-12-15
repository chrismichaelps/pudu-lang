---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Session.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, desktop, auth, oauth, session]
aliases: [Std Desktop Session]
---
# Std Desktop Session

## Purpose and interface

Desktop sign-in through the system browser. The module runs the OAuth flow from [[Std Auth OAuth]], receives the redirect on a loopback listener, and keeps the refresh token in [[Std Desktop Vault]].

Exports:
- `Keeper = { service: Str, account: Str }` — the credential-store entry for one signed-in identity.
- `SessionError = Flow(OAuthError) | Store(VaultError) | Listen(Str)`
- `SIGN_IN_MILLIS` — the sign-in wait (300 000 ms).
- `CALLBACK_PATH` — `/callback`, the redirect path registered for loopback clients.
- `signIn(provider: &Provider, keeper: &Keeper, millis: Int) -> Result[Tokens, SessionError]`
- `restore(provider: &Provider, keeper: &Keeper) -> Phase` — renews the kept refresh token at launch.
- `refresh(provider: &Provider, keeper: &Keeper, phase: &Phase, nowMillis: Int) -> Phase`
- `signOut(provider: &Provider, keeper: &Keeper, phase: &Phase) -> Result[(), SessionError]`
- `page(outcome: &Result[Str, OAuthError]) -> Http.Response` — the page the browser shows after the redirect.
- `callbackQuery(target: Str) -> Option[Str]` — the query of a callback target, or `None` for any other path.

## Invariants and negative logic

- `signIn` binds `127.0.0.1` on an ephemeral port and sets the redirect to that port's `/callback`. The listener answers exactly one matching redirect and then closes.
- Other paths receive 404 and do not end the sign-in.
- A callback whose state does not match is answered 400 and ignored, so the sign-in keeps waiting for the real redirect.
- Each request head must arrive within 3 seconds and before the sign-in deadline. A connection that stays idle is dropped without stalling the loop.
- When the deadline passes, a waker thread connects to the listener so the blocking accept returns and the loop sees the deadline.
- Token requests never follow redirects, and insecure endpoints are refused before any request is sent.
- A refused refresh re-reads the kept token. If another renewal has already rotated it, the session renews with the kept token instead of signing out.
- `signOut` revokes on a best-effort basis and always deletes the kept token, whatever the provider answers.

## Resolved Grill Log

- **Q:** Should an idle speculative browser connection be allowed to stall the redirect loop? **A:** No. Browsers open speculative connections that send nothing; each connection gets its own head deadline, bounded by the sign-in deadline, so the loop moves on.
- **Q:** Should a forged loopback callback be able to end the sign-in? **A:** No. Any web page or local process can send a request to the loopback port, so a callback counts only when its state matches this attempt. A mismatched callback is answered 400 and ignored.
- **Q:** What happens when a refresh is refused but the token on disk has changed? **A:** A provider that rotates refresh tokens refuses a renewal another one already spent, so the kept token may be current. The module re-reads the store before signing out and renews with the current token instead of deleting it.
- **Q:** Should token requests follow redirects? **A:** No. A redirect would replay the code, verifier, or refresh token to wherever it points. Token requests are sent with redirects disabled.

## Dependencies and consumers

Uses [[Std Auth OAuth]], [[Std Desktop Vault]], [[Std Desktop System]], [[Std Http]], [[Std Http Client]], [[Std Http Message]], [[Std Net]], Std Net Read, [[Std Concurrent]], [[Std Concurrent Cancel]], and [[Std Concurrent Timer]].

## Grill Log

- **Q:** Where is the refresh token kept?
  **A:** In the operating system's credential store, under one service and account per signed-in identity, not in a file.
- **Q:** Can an idle browser connection stall the sign-in loop?
  **A:** No. Each connection has a time limit for sending its request head, so an idle speculative connection is dropped.

## Referenced by

[[src/Std/_MOC]] · [[Std Auth OAuth]] · [[Std Desktop Vault]] · [[audits/2026-12-02-desktop-auth]]
