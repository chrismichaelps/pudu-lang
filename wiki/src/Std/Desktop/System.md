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
enumeration — giving Pudu Desktop full parity with Electron (`Notification`,
`clipboard`, `powerMonitor`, `screen`) and Tauri plugins through the single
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

## Invariants and failures

- Every asynchronous query carries a caller-chosen `ticket` string echoed back in `Webview.ClipboardRead(ticket, text)` or `Webview.DisplaysListed(ticket, payload)`.
- `parseDisplays` decodes newline-separated, tab-delimited display rows (`id\tname\tx\ty\tw\th\twx\twy\tww\twh\tscaleMilli\trefreshHz\tprimary`) and skips malformed lines without panicking.

## Negative Logic

- No direct OS or FFI calls in this module; all effects travel as records through [[Std Desktop Webview]].

## Resolved Grill Log

- **Q:** Why use tab-delimited display rows instead of JSON in the adapter? **A:** The C/Objective-C/C++ adapters avoid building JSON by hand; tab-delimited fields match `pudu_webview_records.c` and keep every adapter simple, allocation-minimal, and identical across platforms.

## Dependencies and consumers

[[Std Desktop Webview]] · [[Pudu Webview macOS OS]] · [[src/_MOC]]
