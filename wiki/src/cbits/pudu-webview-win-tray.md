---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_webview_win_tray.cpp"
fidelity: Active
grammar: "grammar/c11"
aliases: [Pudu Webview Windows Tray]
---
# Pudu Webview Windows Tray

## Purpose and interface

Windows notification-area tray icons and shell balloon notifications backed by `Shell_NotifyIconW`
on a dedicated hidden message window (`PuduWinTrayWindow`). Dispatches tray commands
(`create`, `title`, `tooltip`, `icon`, `menu`, `destroy`) through a declarative `PuduWinTrayFactory`
table, builds popup `HMENU` hierarchies from the `Std.Desktop.Native` tab-delimited menu encoding,
and emits `tray-click`, `tray-menu`, and `notify-click` events into the host event queue.

Exports (declared in `pudu_webview_win.h`):
- `int32_t pudu_win_tray_command(const std::vector<std::string> &fields);`
- `int32_t pudu_win_tray_notify(const std::vector<std::string> &fields);`

## Invariants and negative logic

- The hidden message window is created lazily on the first tray or notification command and lives on the host UI thread.
- Notification text is truncated safely to Win32 `NOTIFYICONDATAW` fixed-buffer bounds (`szTip`, `szInfoTitle`, `szInfo`).
- `tray <id> create` replaces any existing entry with the same `id` after removing its prior icon cleanly.
- `tray <id> destroy` is idempotent for unknown ids.

## Grill Log

- **Q:** Why split tray and shell notifications into `pudu_webview_win_tray.cpp` instead of appending to `pudu_webview_win_os.cpp`? **A:** `pudu_webview_win_os.cpp` is near the 500-line module limit and owns clipboard, monitors, power, hotkeys, vibrancy, and Windows Hello; isolating `Shell_NotifyIconW` and popup menu state keeps both units cohesive and well below the limit. _Rejected:_ monolithic OS file.
- **Q:** Why use `Shell_NotifyIconW` `NIF_INFO` for notifications instead of WinRT `ToastNotificationManager`? **A:** `Shell_NotifyIconW` works on both Windows 10 and Windows 11 with zero WinRT XML or AppUserModelID shortcut registration requirements, supports silent flags and click callbacks (`NIN_BALLOONUSERCLICK`), and compiles cleanly under both MSVC and MinGW. _Rejected:_ WinRT toast XML.

## Dependencies and consumers

[[Pudu Webview Windows OS]] · [[Pudu Webview Windows Adapter]] · [[Std Desktop Tray]] · [[Std Desktop System]] · [[src/_MOC]]

## Referenced by

[[src/cbits/_MOC]]
