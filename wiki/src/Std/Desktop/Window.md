---
type: module
path: "@root/lib/Std/Desktop/Window.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, desktop, webview]
aliases: [Std Desktop Window]
---

# Std Desktop Window

## Purpose and interface

Window chrome and state, and the frontend's window API. Builders: `minimize`, `unminimize`,
`maximize`, `unmaximize`, `toggleMaximize`, `setAlwaysOnTop`, `setDecorations`, `setClosable`,
`setMinimizable`, `setMaximizable`, `setResizable`, `setBackground`, `setTitleBar`,
`requestAttention`, `setBadge`, `setContentProtected`, `setKeepActive`, `queryState`, and for views `toggleDevtools`,
`queryDevtools`, `printPage` and `clearData`. `action(window, name, values)` builds the record for one
frontend action through a const factory table; `actions` lists every name.

## Semantics

- A frontend action named `name` runs only when a capability grants the command `window:<name>`
  ([[Std Desktop App]]); there is no grant by default.
- Values arrive as text: flags accept `true`, `false`, `1` and `0`; sizes and positions must be
  non-negative whole numbers; `titlebar` accepts `visible`, `transparent` and `overlay`. A value
  that does not fit is refused with the action named, before anything is sent.
- `close` from the frontend is a close request, handled by the run loop like the close button.

## Grill Log

- **Q:** Why route frontend window control through capabilities rather than always allow it? **A:**
  A page that can hide, move or always-raise its window can mislead the person using it; the
  application states which of those its pages may do, as it does for every other command.
- **Q:** Why a separate builder rather than a plan field alone? **A:** The flag can change while the
  program runs, and a builder sends the same record the frontend action sends. The plan field
  ([[Std Desktop App]]) sets it once at open.
- **Q:** Why does Linux refuse `1`? **A:** The desktop protocol offers no way to keep a hidden page
  running, so the refusal is explicit rather than a silent idle.

## Idle pages (#1304)

- `setKeepActive(window, wanted)` emits `["window", "<id>", "keep-active", "<0|1>"]`. It is
  `@since("0.1.6")`. A frontend action `"keep-active"` is capability-gated like the other flags, as
  `window:keep-active`.
- While the flag is set, the window's pages keep their timers and animation frames running while the
  window is hidden or minimised. Without it, a page nobody can see idles. The flag belongs to the
  window it names and is set again by the program after a reopen.
- Linux refuses `1` as Unsupported and accepts `0` as a no-op. macOS and Windows accept both values.

## Dependencies and consumers

Uses [[Std Desktop Webview]]. Consumed by [[Std Desktop App]] and applications.

## Referenced by

[[src/Std/_MOC]] · [[architecture/DESKTOP-WEBVIEW]]

Resolved Grill Log: close is included in the action catalogue, with no arguments.

Resolved Grill Log: the print command builder is named `printPage`, avoiding ambiguity with the language output builtin.

## Window vibrancy / backdrop material (#833)

- `type Vibrancy = NoVibrancy | Sidebar | Hud | Popover | Sheet | UnderWindow | Mica | Acrylic | Tabbed`
- `setVibrancy(window: Int, vibrancy: Vibrancy) -> Array[Str]` emits `["window", "<id>", "vibrancy", "<kind>"]`.
- Frontend action `"vibrancy"` accepts `"none"`, `"sidebar"`, `"hud"`, `"popover"`, `"sheet"`, `"under-window"`, `"mica"`, `"acrylic"`, and `"tabbed"` (capability-gated via `window:vibrancy`).
- Resolved Grill Log: unified material vocabulary across macOS (`NSVisualEffectView`), Windows 11 (`DWMWA_SYSTEMBACKDROP_TYPE`), and Linux compositors, returning `Unsupported` where a platform lacks a material rather than failing silently.
