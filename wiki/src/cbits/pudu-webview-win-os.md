---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_webview_win_os.cpp"
fidelity: Active
grammar: "[[grammar/c11]]"
aliases: [Pudu Webview Windows OS]
---
# Pudu Webview Windows OS

## Purpose and interface

Windows Win32/WebView2 OS integration unit for the `pudu_webview.h` record channel:
- Clipboard (`system clipboard-read|clipboard-write|clipboard-write-html|clipboard-clear`) backed by Win32 `OpenClipboard` / `GetClipboardData(CF_UNICODETEXT)` / `SetClipboardData`.
- Multi-monitor screen queries (`system displays <ticket>`) backed by `EnumDisplayMonitors`, `GetMonitorInfoW`, and `EnumDisplaySettingsW` (geometry, workarea, refresh rate, primary flag).
- Global shortcuts (`shortcut register|unregister|clear`) backed by `RegisterHotKey` / `UnregisterHotKey` with canonical `cmd+ctrl+alt+shift+<key>` modifier mapping.
- System tray (`tray <id> create|title|tooltip|icon|menu|destroy`) backed by `Shell_NotifyIconW`.
- Power watch (`system power-watch 0|1`) stateful toggle integrated with `WM_POWERBROADCAST`.
- Window vibrancy (`window <id> vibrancy <kind>`) backed by dynamically loaded `DwmSetWindowAttribute` (`DWMWA_SYSTEMBACKDROP_TYPE = 38`) supporting Windows 11 `mica` (2), `acrylic` (3), `tabbed` (4), and `none` (1), returning `PUDU_WEBVIEW_UNSUPPORTED` on older Windows builds or macOS-only materials.

Exports (declared in `pudu_webview_win.h`):
- `int32_t pudu_win_os_command(const std::vector<std::string> &fields);`
- `int32_t pudu_win_window_vibrancy(PuduWindow *owner, const std::string &kind);`

## Resolved Grill Log

- **Q:** Why dynamically load `DwmSetWindowAttribute` from `dwmapi.dll`? **A:** Avoids adding a mandatory `dwmapi` link dependency across MinGW/Wine toolchains and degrades cleanly to `PUDU_WEBVIEW_UNSUPPORTED` on pre-Windows-11 hosts.

## OS user verification (#833)

When the Windows SDK user-consent verifier headers are present (`PUDU_WIN_HELLO`), `system verify <ticket> <reason>` calls the verifier's window interop (`RequestVerificationForWindowAsync`) for Windows Hello. The owner window is the application's first window, or the foreground window before one exists. A toolchain without those headers answers every verification `unavailable`. The completion handler runs on a thread-pool thread, so it does not record the event: it queues the ticket and outcome and posts a thread message to the host thread, and `pudu_settle_verified` records them there, since only that thread owns events. Results map through `PUDU_HELLO_OUTCOMES`: verified is `verified`; canceled and an async cancellation are `cancelled`; device not present, not configured for the user and disabled by policy are `unavailable`; any other result, a failed status, or a failed call is `failed`. Failure to obtain the verifier's activation factory is `unavailable`.

## Dependencies and consumers

[[Pudu Webview Windows Adapter]] · [[Pudu Webview Windows Control]] · [[Std Desktop Tray]] · [[Std Desktop Shortcut]] · [[Std Desktop System]] · [[Std Desktop Window]] · [[src/_MOC]]
