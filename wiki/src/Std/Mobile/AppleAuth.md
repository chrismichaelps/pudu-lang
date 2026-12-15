# Std.Mobile.AppleAuth

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/AppleAuth.pudu`
- Layer: Mobile Authentication (depends on `Std.Mobile.Stream`)

## Purpose

Launches native Sign in with Apple (`ASAuthorizationAppleIDProvider` / `ASAuthorizationController` on iOS) over `APPLE_AUTH = 170` / `View.AppleAuthed`. On Android, delivers `AppleAuthed(tag, false, "")` immediately so callers can fall back to `Std.Mobile.AuthSession`.

## Factory Dispatch

`SCOPE_BIT` (`Map[Scope, UInt32]`) maps `FullName` (`1u32`) and `Email` (`2u32`) to the `scopesMask` wire bitmask.

## Grill Log

- **Q:** How are the credential fields encoded in `View.AppleAuthed(tag, ok, payload)`?
  **A:** Resolved. Tab-separated `userId\tidentityToken\tauthCode\temail\tfullName`.

## Referenced by

[[src/Std/_MOC]]
