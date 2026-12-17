---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Tray.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
aliases: [Std Desktop Tray]
---
# Std Desktop Tray

## Purpose and interface

Pure record builders for native system tray / menu-bar icons (`NSStatusItem` on
macOS, StatusNotifier/AppIndicator on Linux, `Shell_NotifyIcon` on Windows),
encoded over the existing six-entry `pudu_webview.h` record channel.

Exports:
- `type TraySpec = { id: Str, title: Str, tooltip: Str, icon: Option[Bytes], menu: Array[Native.Entry] }`
- `tray(id: Str, title: Str) -> TraySpec`: constructs a default tray specification.
- `create(spec: &TraySpec) -> Result[Array[Str], Native.NativeError]`: builds the `tray <id> create` record, validating menu items through `Native.encodeEntries` and encoding any icon PNG bytes as base64.
- `setTitle(id: Str, title: Str) -> Array[Str]`
- `setTooltip(id: Str, tooltip: Str) -> Array[Str]`
- `setIcon(id: Str, pngBytes: &Bytes) -> Array[Str]`
- `setMenu(id: Str, entries: &Array[Native.Entry]) -> Result[Array[Str], Native.NativeError]`
- `destroy(id: Str) -> Array[Str]`

## Invariants and failures

- Empty tray `id` is refused by the adapter with `Malformed`.
- Menu item names share the uniqueness and non-empty invariant of [[Std Desktop Native]].
- Selecting a tray menu item reports `Webview.TrayMenuChosen(id, itemName)`; clicking a tray without a menu reports `Webview.TrayClicked(id, button)`.

## Negative Logic

- No platform I/O or foreign calls here; records are pure arrays of strings handed to `Webview.send`.

## Resolved Grill Log

- **Q:** Why reuse `Native.Entry` for tray menus instead of a second menu AST? **A:** Application menu bars and tray context menus have the exact same submenu/item/divider tree and chord syntax; reusing `Native.Entry` keeps one menu validator and one wire format.
- **Q:** Why encode the icon over the record channel instead of passing a filesystem path? **A:** Bundled applications serve assets from embedded archives, not loose files; passing `Bytes` works identically for bundled PNGs, generated canvases, and dev-mode files.

## Dependencies and consumers

[[Std Desktop Native]] · [[Std Bytes]] · [[Std Desktop Webview]] · [[Pudu Webview macOS OS]] · [[src/_MOC]]

## Grill Log

- **Q:** When are menu items checked?
  **A:** Before the tray record is built. An invalid menu is refused at creation, not when the icon is shown.

## Referenced by

[[src/Std/_MOC]]
