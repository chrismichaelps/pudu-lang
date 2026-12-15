# Std.Mobile.Push

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Push.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Requests remote push notification registration from APNs (iOS) or FCM/installation token provider (Android) and delivers the hex/string token via `View.PushToken(tag, token)`.

## Wire Contract

- Instruction: `REGISTER_PUSH = 159` (`tag: UInt32`).
- Event: `PUSH_TOKEN = 80` (`View.PushToken(tag, token)`; empty string if registration failed or is unavailable).

## Grill Log

- **Q:** Does `Push.register` request notification permission implicitly?
  **A:** Resolved. Permission prompts remain explicit via `Std.Mobile.Permissions` (`Notifications`); `Push.register` registers for the remote device token and reports `""` on failure.

## Referenced by

[[src/Std/_MOC]]
