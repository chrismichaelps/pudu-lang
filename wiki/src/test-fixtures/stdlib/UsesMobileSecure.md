---
type: module
path: "@root/test-fixtures/stdlib/UsesMobileSecure.pudu"
fidelity: Active
tags: [module, test-fixture, stdlib, mobile]
aliases: [UsesMobileSecure]
---

# UsesMobileSecure

## Purpose and interface

Standard-library fixture exercising every export of `[[Std Mobile Secure]]`, `Stream.keychain`/`powerQuery`/`mediaPick`, and `Events` decoding for events `72`–`74`.

## Resolved Grill Log

- **Q:** Does this fixture reach every public constant and function in `Std.Mobile.Secure`?
  **A:** Yes — all 10 constants, `PowerInfo`, and `decodePower` are asserted alongside stream encoding and event decoding. _Rejected:_ partial smoke tests.

## Referenced by

[[Std Mobile Secure]]
