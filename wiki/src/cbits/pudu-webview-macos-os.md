---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_webview_macos_os.m"
fidelity: Active
grammar: "grammar/c11"
aliases: [Pudu Webview macOS OS]
---
# Pudu Webview macOS OS

## Purpose and interface

macOS native OS integration unit for the `pudu_webview.h` record channel:
- System tray (`tray <id> create|title|tooltip|icon|menu|destroy`) backed by `NSStatusBar.systemStatusBar` (`NSStatusItem`), PNG `NSImage` icons, and `NSMenu`.
- Global shortcuts (`shortcut register|unregister|clear`) backed by `NSEvent` global + local `NSEventMaskKeyDown` monitors matching canonical `cmd+ctrl+alt+shift+<key>` chords.
- Clipboard (`system clipboard-read|clipboard-write|clipboard-write-html|clipboard-clear`) backed by `NSPasteboard.generalPasteboard`.
- Multi-monitor screen queries (`system displays <ticket>`) backed by `NSScreen.screens` (frame, visibleFrame, backingScaleFactor, maximumFramesPerSecond, primary).
- Power & sleep monitoring (`system power-watch 0|1`) backed by `NSWorkspace.sharedWorkspace.notificationCenter` (`NSWorkspaceWillSleepNotification`, `NSWorkspaceDidWakeNotification`, `NSWorkspaceScreensDidSleepNotification`, `NSWorkspaceScreensDidWakeNotification`).
- Native notifications (`system notify <ticket> <title> <body> <subtitle> <sound>`) dispatched via AppleScript/NSUserNotificationCenter bridge without requiring a signed bundle identifier in dev mode. The text is passed as `osascript` arguments; see Notification text.
- Deep links (`deep-link <url>`): registers an `NSAppleEventManager` handler for `kInternetEventClass`/`kAEGetURL` on initialization so custom URL scheme launches emit `["deep-link", url]` into the host event queue.

Command handlers in `pudu_webview_macos_os.m`, dispatched by the `pudu_webview_os_command` entry point:
- `static int32_t pudu_tray_command(PuduWebHost *host, pudu_field *fields, int count);`
- `static int32_t pudu_shortcut_command(PuduWebHost *host, pudu_field *fields, int count);`
- `static int32_t pudu_system_command(PuduWebHost *host, pudu_field *fields, int count);`
- `int32_t pudu_webview_window_vibrancy(PuduWebHost *host, PuduWebWindow *owner, NSString *kind);`

## Invariants and failures

- All entry points execute on the main thread (enforced by `pudu_webview_send`).
- Malformed field counts return `PUDU_WEBVIEW_MALFORMED` with a diagnostic message in `host.failure`.
- Unknown tray ids return `PUDU_WEBVIEW_UNKNOWN`.
- Window vibrancy installs or updates a single `NSVisualEffectView` behind content views (`NSVisualEffectBlendingModeBehindWindow`) and removes it cleanly on `none`.

## Grill Log

- **Q:** Why keep OS integrations in their own `pudu_webview_macos_os.m` translation unit? **A:** `pudu_webview_macos.m` is already 498 lines (at the 500-line limit). Isolating tray, shortcuts, clipboard, displays, power, notifications, and vibrancy keeps every unit well under 500 lines with clear responsibility boundaries.
- **Q:** Can a quote or a shell command in notification text reach the script? **A:** No: the text is an argument, the script is fixed, and the notify record cannot change what runs.

## Notification text

`pudu_notify_arguments` builds the `osascript` argument vector. The script is a fixed `on run argv` handler that reads the body, title and subtitle as `argv` items 1 to 3; the sound suffix is the only part that varies, and it is chosen by the flag. The text is never concatenated into script source, so a quote, a backslash or a command substitution in it is displayed as written. Arguments follow a `--` separator so a leading dash is not read as an option. The record answers before the notifier finishes; a failed launch is ignored.

## OS user verification (#833)

`system verify <ticket> <reason>` evaluates the device-owner policy (`LAPolicyDeviceOwnerAuthentication`): biometrics, with the account password as the fallback. When `canEvaluatePolicy` fails, the record answers `verified <ticket> unavailable` at once and never prompts. LocalAuthentication replies on a queue of its own; the reply computes the outcome there and records the event on the main queue, where the event buffer is owned. A failed reply maps its `LAError` code through `PUDU_VERIFY_OUTCOMES`: user, system and app cancellation and the user choosing the fallback are `cancelled`; no passcode, no biometry, biometry not enrolled and not interactive are `unavailable`; any other code is `failed`. A blank reason is refused as malformed before any prompt.

## Dependencies and consumers

[[Pudu Webview macOS Adapter]] · Pudu Webview macOS Header · [[Std Desktop Tray]] · [[Std Desktop Shortcut]] · [[Std Desktop System]] · [[Std Desktop Window]] · [[src/_MOC]]

## Referenced by

[[src/cbits/_MOC]]
