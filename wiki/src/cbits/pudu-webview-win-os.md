---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_webview_win_os.cpp"
fidelity: Active
grammar: "grammar/c11"
aliases: [Pudu Webview Windows OS]
---
# Pudu Webview Windows OS

## Purpose and interface

Windows Win32/WebView2 OS integration unit for the `pudu_webview.h` record channel:
- Clipboard (`system clipboard-read|clipboard-write|clipboard-write-html|clipboard-clear`) backed by Win32 `OpenClipboard` / `GetClipboardData(CF_UNICODETEXT)` / `SetClipboardData` (`CF_UNICODETEXT` and `CF_HTML` 0.9 format for HTML writes).
- Multi-monitor screen queries (`system displays <ticket>`) backed by `EnumDisplayMonitors`, `GetMonitorInfoW`, and `EnumDisplaySettingsW` (geometry, workarea, refresh rate, primary flag).
- Global shortcuts (`shortcut register|unregister|clear`) backed by `RegisterHotKey` / `UnregisterHotKey` with canonical `cmd+ctrl+alt+shift+<key>` modifier mapping, reverse id-to-chord tracking, and `WM_HOTKEY` delivery through `pudu_win_hotkey_fired` from the host message pump.
- System tray (`tray <id> create|title|tooltip|icon|menu|destroy`) and shell notifications (`system notify`) delegated to [[Pudu Webview Windows Tray]].
- Power watch (`system power-watch 0|1`) emitting `suspend`, `resume`, `battery`, and `ac` events from `WM_POWERBROADCAST` via `pudu_win_power_event`.
- Window vibrancy (`window <id> vibrancy <kind>`) backed by dynamically loaded `DwmSetWindowAttribute` (`DWMWA_SYSTEMBACKDROP_TYPE = 38`) supporting Windows 11 `mica` (2), `acrylic` (3), `tabbed` (4), and `none` (1), returning `PUDU_WEBVIEW_UNSUPPORTED` on older Windows builds or macOS-only materials.

Exports (declared in `pudu_webview_win.h`):
- `int32_t pudu_win_os_command(const std::vector<std::string> &fields);`
- `int32_t pudu_win_window_vibrancy(PuduWindow *owner, const std::string &kind);`
- `void pudu_win_hotkey_fired(int id);`
- `void pudu_win_power_event(WPARAM wparam);`

## Grill Log

- **Q:** Why dynamically load `DwmSetWindowAttribute` from `dwmapi.dll`? **A:** Avoids adding a mandatory `dwmapi` link dependency across MinGW/Wine toolchains and degrades cleanly to `PUDU_WEBVIEW_UNSUPPORTED` on pre-Windows-11 hosts.

## OS user verification (#833)

`system verify <ticket> <reason>` runs Windows Hello through the user-consent verifier's window interop (`RequestVerificationForWindowAsync`). The interfaces are declared in this file, so no SDK WinRT headers are needed and the GHC/MinGW build has the same behaviour as any other toolchain. The interop needs Windows 11 (build 22000); on Windows 10 the activation fails and the answer is `unavailable`.

The file loads `WindowsCreateString`, `WindowsDeleteString` and `RoGetActivationFactory` from `combase.dll` at run time, so the binary has no link dependency on WinRT. Interface ids: the interop's id comes from the Win32 metadata; the `IAsyncOperation` and completed-handler ids are derived from their WinRT parameterized signatures, and both match the published header. The owner window is the application's first window, or the foreground window before one exists.

The completion handler is agile (`IAgileObject`), so the verifier may call it on a thread-pool thread. It does not record the event there: it queues the ticket and outcome and posts a thread message to the host thread, and `pudu_settle_verified` records them, since only that thread owns events.

Results map through `PUDU_HELLO_OUTCOMES`:

| Source | Outcome |
| --- | --- |
| Verifier result 0 (Verified) | `verified` |
| Verifier result 6 (Canceled) and an async cancellation | `cancelled` |
| Verifier results 1 (DeviceNotPresent), 2 (NotConfiguredForUser) and 3 (DisabledByPolicy) | `unavailable` |
| Any other verifier result, a failed completion status, or a failed `GetResults` | `failed` |
| A failed `put_Completed` after the request was accepted | `failed` |
| No `combase` entry point, a failed string or activation step (including Windows 10), or a refused request | `unavailable` |

Grill Log:

- **Q:** Depend on the SDK's interop and WRL headers? **A:** No: the shipped compiler is built with a toolchain that lacks them, which would make every Windows verification unavailable. _Rejected:_ header-guarded code.

## Dependencies and consumers

[[Pudu Webview Windows Adapter]] · [[Pudu Webview Windows Control]] · [[Std Desktop Tray]] · [[Std Desktop Shortcut]] · [[Std Desktop System]] · [[Std Desktop Window]] · [[src/_MOC]]

## Referenced by

[[src/cbits/_MOC]]
