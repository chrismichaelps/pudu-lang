# Std.Mobile.AuthSession

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/AuthSession.pudu`
- Layer: Mobile Authentication (depends on `Std.Crypto`, `Std.Mobile.Media`, `Std.Mobile.Route`)

## Purpose

Implements RFC 7636 OAuth 2.0 + PKCE (`S256` / `plain`) browser authorization sessions on iOS (`SFSafariViewController`) and Android (`ACTION_VIEW` / Custom Tabs) with deep-link callback verification over `View.Linked`.

## Factory Dispatch

`METHOD_NAME` (`Map[Method, Str]`) maps `S256` and `Plain` to their RFC 7636 `code_challenge_method` wire strings.

## Grill Log

- **Q:** Does `codeChallenge` implement exact RFC 7636 Base64URL without padding?
  **A:** Resolved. `sha256` produces 8 big-endian `UInt32` words (32 bytes), encoded into 43 URL-safe Base64 characters (`-` / `_`, no `=`).
- **Q:** How are CSRF state mismatches handled?
  **A:** Resolved. `parseCallback` compares `state` against `expectedState` before accepting `code` and returns `StateMismatch` if absent or unequal.

## Referenced by

[[src/Std/_MOC]]
