---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Shortcut.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
aliases: [Std Desktop Shortcut]
---
# Std Desktop Shortcut

## Purpose and interface

Validated global OS-wide keyboard shortcut registration for macOS, Linux and
Windows, encoded over the `pudu_webview.h` record channel. The module provides
system-wide chord registration, unregistration and a clear-all operation. macOS and Windows deliver pressed chords (macOS via event monitors, Windows via `RegisterHotKey` and `WM_HOTKEY` in the message pump); the Linux adapter refuses every shortcut record as unsupported because global shortcuts need the desktop portal, which it does not use yet.

Exports:
- `type ShortcutError = EmptyChord | UnknownModifier(Str) | DuplicateModifier(Str) | MissingKey | MultipleKeys`
- `normalize(chord: Str) -> Result[Str, ShortcutError]`: validates and canonicalizes a shortcut chord into lowercase modifier order `cmd+ctrl+alt+shift+<key>` (accepting `command`/`meta`/`super` as `cmd`, `control` as `ctrl`, `option` as `alt`).
- `register(chord: Str) -> Result[Array[Str], ShortcutError]`: emits `["shortcut", "register", canonical]`.
- `unregister(chord: Str) -> Result[Array[Str], ShortcutError]`: emits `["shortcut", "unregister", canonical]`.
- `unregisterAll() -> Array[Str]`: emits `["shortcut", "clear"]`.
- `explain(problem: &ShortcutError) -> Str`: human-readable diagnostic.

## Invariants and failures

- A chord must contain at least one key token and zero duplicate modifiers.
- Canonical ordering ensures `"Shift+Cmd+K"` and `"cmd+shift+k"` normalize to the identical key `"cmd+shift+k"` so registration, unregistration, and `Webview.ShortcutPressed(chord)` always match.

## Negative Logic

- No platform calls here; the adapter enforces OS availability and returns `Unsupported` where a display server forbids global grabs.

## Resolved Grill Log

- **Q:** Why normalize chords in Pudu before sending to the adapter? **A:** Normalizing once in pure Pudu guarantees identical canonical chords across macOS, Linux, and Windows and lets callers compare `ShortcutPressed(chord)` without platform-specific casing or modifier aliases.

## Dependencies and consumers

[[Std Desktop Webview]] · [[Pudu Webview macOS OS]] · [[src/_MOC]]

## Grill Log

- **Q:** Is a shortcut chord stored as the person typed it?
  **A:** No. A chord is validated and canonicalized to `cmd+ctrl+alt+shift+<key>`, so the same shortcut has one spelling however it was written.

## Referenced by

[[src/Std/_MOC]]
