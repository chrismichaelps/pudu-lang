---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Auth.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
aliases: [Std Desktop Auth]
---
# Std Desktop Auth

## Purpose and interface

Operating-system user verification: the application asks the device to verify the person (biometrics
or the account password on macOS, Windows Hello on Windows, polkit on Linux) and reads the answer.
The request travels as the `system verify` record through [[Std Desktop System]]; the answer arrives as
`Webview.Verified(ticket, word)` and is read here.

Exports:
- `type Outcome = Verified | Cancelled | Unavailable | Failed`
- `OUTCOMES: Map[Str, Outcome]` — a const table keyed by the host outcome words `verified`, `cancelled`, `unavailable` and `failed`.
- `request(ticket: Str, reason: Str) -> Array[Str]` — builds the `system verify` record through [[Std Desktop System]].
- `outcomeOf(word: Str) -> Outcome` — the outcome a host word names; any other word reads as `Failed`.
- `passed(outcome: Outcome) -> Bool` — true only for `Verified`.

`Unavailable` means the device has no way to verify (no biometrics, no password set, no polkit agent),
so the application chooses its own fallback. `Cancelled` is the person or the system dismissing the
prompt. `Failed` is a verification that did not succeed.

## Invariants and failures

- A word the module does not recognise decodes to `Failed`, never `Verified`. An unknown outcome cannot
  count as a verification.
- `passed` is the only test that reports a verification, and it accepts `Verified` alone.
- The ticket is caller-chosen and echoed unchanged, so an answer is matched to the request that asked for it.
- The reason is bounded by the system action (see [[Std Desktop System]]: 1 to 200 characters) and is passed
  to the native prompt as a string, never through a shell or script.

## Negative Logic

- The page-visible `pudu:verified` event is informational. A decision that protects a secret is taken in
  the Pudu backend from `Webview.Verified` for a ticket the backend issued, never from the page.
- Linux does not display the reason: polkit shows its own action message. On Linux the packaged
  per-application polkit action challenges the current user each time; unpackaged runs answer
  unavailable.
- No direct OS or FFI calls in this module; the request and the answer are records.

## Resolved Grill Log

- **Q:** Let the page decide on the verification outcome? **A:** No; the page can be less trusted than the backend and sees every broadcast; the backend matches the ticket it issued. _Rejected:_ page-side gating.
- **Q:** Fail open on an unknown host word? **A:** No; anything unrecognised reads as `Failed`. _Rejected:_ treating unknown as verified.

## Dependencies and consumers

[[Std Desktop System]] · [[Std Desktop Webview]] · [[Std Desktop App]] · [[Pudu Webview macOS OS]] · [[Pudu Webview GTK OS]] · [[Pudu Webview Windows OS]] · [[src/_MOC]]

## Grill Log

- **Q:** How is an unavailable verification treated?
  **A:** As a distinct outcome. `Unavailable` means the device cannot verify and the application chooses its own fallback, so the library never substitutes one silently.
- **Q:** What does an unknown outcome word from a host read as?
  **A:** `Failed`, so an unrecognized answer never counts as success.

## Referenced by

[[src/Std/_MOC]]
