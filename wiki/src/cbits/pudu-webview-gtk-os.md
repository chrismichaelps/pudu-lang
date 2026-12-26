---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_webview_gtk_os.c"
fidelity: Active
grammar: "grammar/c11"
aliases: [Pudu Webview GTK OS]
---
# Pudu Webview GTK OS

## Purpose and interface

Linux GTK3 OS integration unit for the `pudu_webview.h` record channel:
- Clipboard (`system clipboard-read|clipboard-write|clipboard-write-html|clipboard-clear`) backed by `gtk_clipboard_get(GDK_SELECTION_CLIPBOARD)`.
- Multi-monitor screen queries (`system displays <ticket>`) backed by `gdk_display_get_default` and `gdk_display_get_monitor` (geometry, workarea, scale factor, refresh rate, primary flag).
- Native notifications (`system notify <ticket> <title> <body> <subtitle> <sound>`) dispatched non-blockingly via `g_spawn_async` (`notify-send`).
- Power watch (`system power-watch 0|1`) accepted cleanly as a stateful toggle.
- Window vibrancy (`window <id> vibrancy <kind>`) enables RGBA visual transparency for `sidebar`/`hud`/`popover`/`sheet`/`under-window`, clears it on `none`, and returns `PUDU_WEBVIEW_UNSUPPORTED` for Windows-only materials (`mica`, `acrylic`, `tabbed`).
- Tray and global shortcuts validate record framing and return `PUDU_WEBVIEW_UNSUPPORTED` cleanly where no desktop-environment tray/grab daemon is linked.

Exports (declared in `pudu_webview_gtk.h`):
- `int32_t pudu_gtk_os_command(pudu_field *fields, int count);`
- `int32_t pudu_gtk_window_vibrancy(PuduWindow *owner, const char *kind);`

## Grill Log

- **Q:** Why keep GTK OS integrations in a separate C unit? **A:** Matches the macOS (`pudu_webview_macos_os.m`) and Windows (`pudu_webview_win_os.cpp`) decomposition and keeps every translation unit well under 500 lines.
- **Q:** Check the stock exec action? **A:** No: it is commonly `auth_admin_keep`, so a cached administrator authorization (or running as root) answers without challenging anyone. _Rejected:_ `org.freedesktop.policykit.exec`.
- **Q:** Can a title that starts with a dash become an option of the notifier? **A:** No: the argument vector places `--` before the title and body, so both are read as text.

## Notification text

The `notify-send` argument vector is fixed: the program name, `--`, the title, then the body. The text is passed as separate `g_spawn_async` arguments and never reaches a shell, so nothing in it is interpreted. The `--` ends the notifier's options, so a title that begins with a dash is shown. The spawn is non-blocking and its failure is ignored.

## OS user verification (#833)

`system verify <ticket> <reason>` runs `pkcheck --action-id org.pudu.app.<package>.verify --process <pid> --allow-user-interaction` for this process. `<package>` is the installed executable's name (the basename of `/proc/self/exe`), validated to `[a-z0-9-]`; the package installs that action with a policy of `auth_self` for active sessions only, so every request challenges the current user. The stock exec action is not checked (see the Grill Log). A root process, a missing or invalid action name, or a missing pkcheck answers `unavailable`, so no authorization can stand in for the person. The argument vector is fixed; the process id is the only variable value, so the reason never reaches a shell or a script. The agent shows the action's own message, so the reason is not displayed here. The child is spawned without blocking (`G_SPAWN_DO_NOT_REAP_CHILD`) and reaped by a child watch on the main loop, which owns the event buffer. Exit status 0 is `verified`, 3 is `cancelled`, 4 is `unavailable`; any other status, or a process that did not exit normally, is `failed`. A spawn failure records `unavailable`.

## Dependencies and consumers

[[Pudu Webview GTK Adapter]] · Pudu Webview GTK Header · [[Std Desktop System]] · [[Std Desktop Window]] · [[src/_MOC]]

## Referenced by

[[src/cbits/_MOC]]
