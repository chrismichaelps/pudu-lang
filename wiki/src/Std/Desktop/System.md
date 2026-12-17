---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/System.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
aliases: [Std Desktop System]
---
# Std Desktop System

## Purpose and interface

Native OS integration records and parsers covering desktop notifications,
clipboard (text and HTML), power/sleep monitoring, and multi-monitor display
enumeration on macOS, Linux and Windows, all routed through the single
`pudu_webview.h` record channel.

Exports:
- `type Display = { id: Str, name: Str, x: Int, y: Int, width: Int, height: Int, workX: Int, workY: Int, workWidth: Int, workHeight: Int, scaleMilli: Int, refreshHz: Int, primary: Bool }`
- `notify(ticket: Str, title: Str, body: Str, subtitle: Str, sound: Bool) -> Array[Str]`
- `readClipboard(ticket: Str) -> Array[Str]`
- `writeClipboard(text: Str) -> Array[Str]`
- `writeClipboardHtml(html: Str, fallback: Str) -> Array[Str]`
- `clearClipboard() -> Array[Str]`
- `watchPower(enabled: Bool) -> Array[Str]`
- `queryDisplays(ticket: Str) -> Array[Str]`
- `parseDisplays(payload: Str) -> Array[Display]`
- `verify(ticket: Str, reason: Str) -> Array[Str]` — asks the operating system to verify the person at the device (biometrics or the account password on macOS, Windows Hello on Windows, polkit on Linux), showing `reason`; answered by `Webview.Verified(ticket, outcome)`. Read with [[Std Desktop Auth]].
- `openableUrl(url: Str) -> Bool` — true only for `http://` or `https://` URLs whose every character is an RFC 3986 URI character; spaces, quotes, control characters and angle brackets are refused.
- `openExternal(url: Str) -> Bool` — checks `openableUrl`, then opens the URL in the system default browser on macOS (`open`) and Linux (`xdg-open`), passing it as one argument with no shell. On Windows it uses the URL protocol handler (`rundll32 url.dll,FileProtocolHandler`), never a command shell, so `&` in a query is not a command separator.
- `requiredGrant(kind: Str) -> Option[Str]` — maps each frontend `pudu:os` action kind to its required capability grant (`os:notify`, `os:clipboard-read`, `os:clipboard-write`, `os:displays`, `os:power`, `os:open-external`, `os:verify`) via a const map.
- `VERIFY_REASON_LIMIT: Int = 200` — the longest reason a verification may show.
- `actionCommand` for `verify` refuses a missing, blank, or longer-than-200-character reason with `Err`; no native record is sent.
- `actionCommand(kind: Str, args: &Json.Json) -> Result[Option[Array[Str]], Str]` — builds the native record (or executes `openExternal`) through a const `OS_ACTION_FACTORIES` table with zero string `if/else if` chains.

## Invariants and failures

- Every asynchronous query carries a caller-chosen `ticket` string echoed back in `Webview.ClipboardRead(ticket, text)` or `Webview.DisplaysListed(ticket, payload)`.
- `parseDisplays` decodes newline-separated, tab-delimited display rows (`id\tname\tx\ty\tw\th\twx\twy\tww\twh\tscaleMilli\trefreshHz\tprimary`) and skips malformed lines without panicking.
- A verification's reason is non-blank and at most `VERIFY_REASON_LIMIT` characters; the verification itself is gated by the `os:verify` grant, which requires an Unrestricted decision.

## Negative Logic

- No direct OS or FFI calls in this module; all effects travel as records through [[Std Desktop Webview]].

## Resolved Grill Log

- **Q:** Open URLs with `cmd /c start`? **A:** No: the shell treats `&` in a query as a command separator. _Rejected:_ cmd start.
- **Q:** Why use tab-delimited display rows instead of JSON in the adapter? **A:** The C/Objective-C/C++ adapters avoid building JSON by hand; tab-delimited fields match `pudu_webview_records.c` and keep every adapter simple, allocation-minimal, and identical across platforms.

## Dependencies and consumers

[[Std Desktop Webview]] · [[Std Desktop Auth]] · [[Pudu Webview macOS OS]] · [[src/_MOC]]

## Grill Log

- **Q:** Does verification report success directly?
  **A:** No. The answer arrives later as a `Webview.Verified` event carrying an outcome, so a caller never treats the request itself as a verification.
- **Q:** Are clipboard and notification results delivered asynchronously?
  **A:** Yes. Each is answered later by an event keyed to its ticket, so a reply is matched to the request that asked for it.

## Referenced by

[[src/Std/_MOC]]
