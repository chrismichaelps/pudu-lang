---
type: module
path: "@root/tools/pudu-js/bridge.js"
fidelity: Active
aliases: [Pudu JS Bridge]
tags: [module, desktop, ipc, javascript]
---
# Pudu JS Bridge

The page side of the IPC layer, injected at document start into each view's main frame and applied
to `{ key, label, dev }`: `invoke(command, args, { channel })` posts JSON or bytes to
`pudu://app/.pudu/ipc/<command>` with the invoke key and the origin captured when the bridge was
injected and answers the decoded result or rejects with
a `PuduError`; `listen`, `once` and `emit` carry events; `Channel` receives streamed messages; in
development, console errors, uncaught errors and unhandled rejections are forwarded. The installed
`window.__pudu` is frozen and non-configurable, and the key is never a property of it. Its
declarations live in `bridge.d.ts`.

## Grill Log

- **Q:** Why does the channel travel in a header rather than inside the arguments? **A:** The
  arguments decode into the command's declared type; a channel inside them would need every argument
  type to know about channels. A header keeps arguments plain data and gives the program the channel
  as its own typed parameter.

- **Q:** Where does the program's share of a call come from? **A:** From the `Server-Timing` header of the
  answer, parsed for `pudu;dur=<milliseconds>` into `programMs` on the IPC record. The body is
  untouched, so the bridge reads the figure without decoding the answer, and a missing or different
  header leaves `programMs` null.

## Referenced by

[[Std Desktop Bridge]] · [[Desktop Bridge Generator]]

Resolved Grill Log: the frozen window API invokes `pudu:window` and needs a per-action capability;
the development inspector shortcut invokes `pudu:devtools`. Native drag messages carry only the
action; the adapter checks application-granted authority and the main-frame origin.

Resolved Grill Log: when the authenticated native handler exists, drag messages carry the invoke key and captured origin inside the bridge closure. The key is never exposed on the public bridge. The legacy frame-aware native handler remains supported.

Resolved Grill Log: native interaction is asynchronous; the adapter owns authority and physical-press validation.

Resolved Grill Log: `window.setVibrancy` routes through `pudu:window` (`vibrancy`), `window.__pudu.devtools` exposes `enabled`, `open`, `close`, `toggle`, `state`, `ipcHistory`, `clearIpcHistory`, `onIpc`, `networkHistory`, `clearNetworkHistory`, and `onNetwork` with bounded 200-entry sub-millisecond telemetry ring buffers active whenever `config.dev || config.devtools` is enabled (including optional production DevTools activation), and `window.__pudu.os` exposes capability-gated `notify`, `writeClipboard`, `writeClipboardHtml`, `clearClipboard`, `readClipboard`, `listDisplays`, `watchPower`, and `openExternal` via `pudu:os`. `pudu:devtools` accepts `{ action: 'open' | 'close' | 'toggle' | 'state' }` and defaults to `'toggle'` when no action is given; keyboard shortcuts (`F12`, `Cmd+Alt+I`, `Ctrl+Shift+I`) also activate whenever `config.dev || config.devtools` is true.
