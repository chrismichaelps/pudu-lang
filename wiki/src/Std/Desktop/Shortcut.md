---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Shortcut.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
aliases: [Std Desktop Shortcut]
---
# Std Desktop Shortcut

## Purpose and interface

Validated global OS-wide keyboard shortcut registration (`globalShortcut` parity
with Electron and Tauri), encoded over the `pudu_webview.h` record channel.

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
