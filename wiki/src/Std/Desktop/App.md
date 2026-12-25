---
type: module
path: "@root/lib/Std/Desktop/App.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, desktop, webview]
aliases: [Std Desktop App]
---

# Std Desktop App

## Purpose and interface

The application and its run loop. `App` holds the assets, policy, command registry, capability
grants, plugins, window plans, development settings, frontend event listeners and an optional
per-turn `tick`. `newApp(name, commands, grants)` gives one window with one view of `index.html`;
`windowPlan` and `viewPlan` build plans; `locateAssets` finds the installed frontend; `run` opens everything,
answers every request, and returns when the last window closes.

## Semantics

- With `PUDU_DESKTOP_TYPES=<path>` set, `run` writes `Ipc.typescript` there and returns without
  opening a window; `pudu desktop types` uses this.
- With `PUDU_DESKTOP_DEV=1`, every view is inspectable, console errors from the page are printed
  with their source position, a configured `devUrl` replaces the bundled origin (and is added to the
  navigation allowlist), and the frontend directory is rescanned about every 300 ms: a change only
  to style sheets swaps them in place, any other change reloads every view.
- Every plugin is checked before any window opens; one refusal stops the start with
  `PluginRefused`.
- Each view gets a fresh 128-bit invoke key from the secure random source, a data store named by
  the canonical JSON pair `[app.name, view.label]`, and the bridge as its first script. `name` is
  the stable logical storage namespace: changing it creates fresh storage; the same name and label
  intentionally reuse storage under the same launcher. Legacy label-only stores are bypassed.
- Requests: the reserved commands `pudu:emit`, `pudu:console`, `pudu:window`, `pudu:devtools`, and
  `pudu:os` are answered through a const factory table after the invoke key is checked; other
  `/.pudu/ipc/` calls go to [[Std Desktop Ipc]] `dispatch`; everything else is an asset from
  [[Std Desktop Protocol]]. A frontend event `name` reaches listeners only when a capability grants
  the command `event:<name>` to the view; `pudu:os` actions require their corresponding `os:*` grant
  from [[Std Desktop System]].
- Lifecycle and OS events: `App.startup` commands are sent immediately after initial windows open;
  `App.onEvent` receives every platform event (including `TrayClicked`, `TrayMenuChosen`,
  `ShortcutPressed`, `NotificationClicked`, `ClipboardRead`, `PowerChanged`, `DisplaysListed`,
  `DeepLinkOpened`, `Verified`, `MenuChosen`, `DialogAnswered`, `FileDropped`) and returns follow-up commands.
  Setting `quitOnLastWindowClosed: false` keeps tray/background apps running after all windows close
  until an `["app", "quit"]` command is returned. Setting `singleInstance: true` acquires an atomic
  [[Std Desktop Instance]] lock before opening windows (forwarding any CLI deep-link URLs to the
  active instance before failing with `AlreadyRunning`) and releases it cleanly when `run` returns.
  Initial CLI deep links and forwarded links drained from the instance lock are delivered through
  the same `Webview.DeepLinkOpened` path as macOS Apple Events. `ClipboardRead`, `DisplaysListed`,
  `PowerChanged`, and `DeepLinkOpened` are also emitted to views as `pudu:clipboard`,
  `pudu:displays`, `pudu:power`, and `pudu:deep-link` frontend events. A `Verified` event is
  broadcast to every view as `pudu:verified` with `{id, outcome}`; the broadcast is informational, so
  a backend gates secrets on the ticket it issued ([[Std Desktop Auth]]).
- A request the page stopped waiting for is dropped silently; any other respond failure ends `run`.
- A close request closes that window; `run` returns `Ok` when none remain. A crashed view is
  reloaded. A blocked navigation to `http` or `https` opens in the system browser when
  `openExternal` is set.

- `devtools` explicitly enables release inspection; `openDevtools` controls automatic opening in
  development. Programmatic `pudu:devtools` actions (`open`, `close`, `toggle`, `state`) dispatch
  through the `DEVTOOLS_ACTIONS` `Map[Str, DevtoolsFactory]` table and succeed whenever `isDev()`
  or `app.devtools` is enabled. `rememberWindows` persists known placements. `ViewPlan.fileDrop`
  intercepts file drops.
- An answer to a bridge call carries `Server-Timing: pudu;dur=<milliseconds>` when developer tools are
  on (`app.devtools`, or a development build). `timed` measures from the start of the request to the
  moment the answer is built and rounds to the microsecond. The header is set on the answer before it
  is sent, so the inspector's network panel shows the program's share of the call. Release builds
  without developer tools send no timing header.
- `Chrome.observe` updates state and emits per-window notifications before handling each event.
  Both platform close requests and frontend close actions use the same persistence and teardown.

## Grill Log

- **Q:** Why is the loop owned by the library rather than written by each application? **A:** Every
  application needs the same routing, key checks and shutdown order, and each hand-written copy is a
  place to forget one. Applications extend it through commands, listeners, plugins and `tick`.
- **Q:** Why poll the frontend directory instead of a file-system notification? **A:** Polling the
  modification times of a frontend's files costs little at this interval, behaves the same on every
  platform, and needs no new runtime effect.
- **Q:** Can a common view label share data across applications? **A:** Distinct logical names
  must remain separate. Encode both names as a JSON pair to prevent delimiter collisions. Do not
  migrate an old label-only store: it may contain data from several unrelated applications.
- **Q:** Why a plan field and not only the builder? **A:** The plan states the choice with the window
  it belongs to, so an application that needs it cannot forget it when it opens the window.
- **Q:** Why is a refusal ignored at open? **A:** An application that asks for a page to keep running
  on a desktop that cannot do it should still open and run, as the idle page does.
- **Q:** Why put the timing in a header rather than in the body or a separate record? **A:** The
  inspector already lists every response with its headers, so the figure appears beside the request
  it describes without a second channel. The body stays the command's declared type, and the header
  is only added when developer tools are on, so release answers keep their bytes.
- **Q:** Why time the answer on the program side instead of only in the page? **A:** The page measures
  the whole trip, including the window adapter and the network stack. The program's share is the part
  a developer can change, so it is measured where the work happens and reported with the trip.

## Dependencies and consumers

Uses [[Std Desktop Webview]], [[Std Desktop Protocol]], [[Std Desktop Ipc]], [[Std Desktop Bridge]],
[[Std Desktop Capability]], [[Std Desktop Plugin]], [[Std Desktop Chrome]], [[Std Desktop Window]],
[[Std Desktop Reload]], [[Std Env]], [[Std Process]], [[Std Hex]], [[Std Io]], [[Std Json]] and
[[Std Path]].
Consumed by applications and by [[Std Desktop Cli]] templates.

## Idle pages (#1304)

- `WindowPlan` has a `keepActive: Bool` field. `windowPlan` sets it to `false`. A program that wants
  a window's pages to keep running while the window is hidden sets it to `true`.
- When `opened` builds the windows, each plan with `keepActive` is recorded. After the batch that
  creates and shows the windows is sent, each recorded window is sent `Window.setKeepActive(window,
  true)`. The request is optional: a refusal, including Linux's Unsupported, does not stop the
  application.

## Referenced by

[[src/Std/_MOC]] · [[architecture/DESKTOP-WEBVIEW]]

## Window integration contract

Resolved Grill Log: reserved handlers return both a response and backend commands. Respond before
closing; retain the returned Loop. Observe every event through Chrome before handling it, so state
queries and placement persistence see the latest platform event. Window close paths share cleanup.
Initial window-state queries are optional probes outside the startup batch: unsupported commands
on existing adapters must not prevent application startup. Inspector auto-open is development-only.
An unsupported inspector shortcut returns an IPC failure without terminating the application.

Resolved Grill Log: frontend modification snapshots and change classification live in
[[Std Desktop Reload]]. Startup batches flush before optional pre-realization native permissions;
unsupported optional records cannot abort startup. Execute window controls before answering IPC
so a native refusal becomes a typed failure without ending the loop. Close remains response-first.

Resolved Grill Log: send optional window-authority records with the action, origin and the view invoke key before realization. Old window-action records remain for the macOS native frame-metadata path; adapters refuse unsupported optional records without preventing startup.

Resolved Grill Log: `Webview.Refused(_, why)` ends `run` with `Platform(why)`. The application asked
for a view the platform would not admit, such as private storage the runtime cannot provide;
continuing would show a window without the requested view, and retrying cannot succeed.
