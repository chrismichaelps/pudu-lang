#include "pudu_webview_win.h"

#include <cstring>
#include <map>
#include <sstream>
#include <unordered_map>

using PuduWinOsHandler = int32_t (*)(const std::vector<std::string> &fields);

struct PuduWinOsFactory {
  const char *kind;
  size_t expectedCount;
  PuduWinOsHandler handler;
};

static bool pudu_win_power_watching = false;
static std::map<std::string, int> pudu_win_hotkeys;
static int pudu_win_next_hotkey = 100;

struct PuduMonitorCtx {
  std::ostringstream out;
  int index = 0;
};

static BOOL CALLBACK pudu_monitor_enum(HMONITOR monitor, HDC, LPRECT, LPARAM data) {
  auto *ctx = reinterpret_cast<PuduMonitorCtx *>(data);
  MONITORINFOEXW info = {};
  info.cbSize = sizeof info;
  if (!GetMonitorInfoW(monitor, &info)) return TRUE;
  DEVMODEW mode = {};
  mode.dmSize = sizeof mode;
  int hz = 60;
  if (EnumDisplaySettingsW(info.szDevice, ENUM_CURRENT_SETTINGS, &mode) && mode.dmDisplayFrequency > 0) {
    hz = (int)mode.dmDisplayFrequency;
  }
  std::string name = pudu_narrow(info.szDevice);
  bool primary = (info.dwFlags & MONITORINFOF_PRIMARY) != 0;
  if (ctx->index > 0) ctx->out << '\n';
  ctx->out << ctx->index << '\t' << name << '\t'
           << info.rcMonitor.left << '\t' << info.rcMonitor.top << '\t'
           << (info.rcMonitor.right - info.rcMonitor.left) << '\t'
           << (info.rcMonitor.bottom - info.rcMonitor.top) << '\t'
           << info.rcWork.left << '\t' << info.rcWork.top << '\t'
           << (info.rcWork.right - info.rcWork.left) << '\t'
           << (info.rcWork.bottom - info.rcWork.top) << '\t'
           << 1000 << '\t' << hz << '\t' << (primary ? 1 : 0);
  ctx->index += 1;
  return TRUE;
}

static bool pudu_parse_win_chord(const std::string &chord, UINT &mods, UINT &vk) {
  static const std::unordered_map<std::string, UINT> modTable = {
    { "cmd", MOD_WIN }, { "ctrl", MOD_CONTROL }, { "alt", MOD_ALT }, { "shift", MOD_SHIFT }
  };
  static const std::unordered_map<std::string, UINT> keyTable = {
    { "space", VK_SPACE }, { "enter", VK_RETURN }, { "escape", VK_ESCAPE }, { "tab", VK_TAB }
  };
  mods = 0;
  vk = 0;
  size_t start = 0;
  while (start < chord.size()) {
    size_t plus = chord.find('+', start);
    std::string part = chord.substr(start, plus == std::string::npos ? std::string::npos : plus - start);
    start = plus == std::string::npos ? chord.size() : plus + 1;
    auto modIt = modTable.find(part);
    if (modIt != modTable.end()) { mods |= modIt->second; continue; }
    auto keyIt = keyTable.find(part);
    if (keyIt != keyTable.end()) { vk = keyIt->second; continue; }
    if (part.size() == 1 && part[0] >= 'a' && part[0] <= 'z') { vk = (UINT)('A' + (part[0] - 'a')); continue; }
    if (part.size() == 1 && part[0] >= '0' && part[0] <= '9') { vk = (UINT)part[0]; continue; }
    return false;
  }
  return vk != 0;
}

static int32_t pudu_win_clip_read(const std::vector<std::string> &fields) {
  std::string result;
  if (OpenClipboard(nullptr)) {
    HANDLE handle = GetClipboardData(CF_UNICODETEXT);
    if (handle != nullptr) {
      const wchar_t *text = static_cast<const wchar_t *>(GlobalLock(handle));
      if (text != nullptr) {
        result = pudu_narrow(text);
        GlobalUnlock(handle);
      }
    }
    CloseClipboard();
  }
  pudu_event({"clipboard", fields[2], result});
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_clip_write_text(const std::string &text) {
  std::wstring wide = pudu_wide(text);
  if (OpenClipboard(nullptr)) {
    EmptyClipboard();
    size_t bytes = (wide.size() + 1) * sizeof(wchar_t);
    HGLOBAL mem = GlobalAlloc(GMEM_MOVEABLE, bytes);
    if (mem != nullptr) {
      void *dst = GlobalLock(mem);
      if (dst != nullptr) {
        memcpy(dst, wide.c_str(), bytes);
        GlobalUnlock(mem);
        SetClipboardData(CF_UNICODETEXT, mem);
      } else {
        GlobalFree(mem);
      }
    }
    CloseClipboard();
  }
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_clip_write(const std::vector<std::string> &fields) { return pudu_win_clip_write_text(fields[2]); }
static int32_t pudu_win_clip_write_html(const std::vector<std::string> &fields) { return pudu_win_clip_write_text(fields[3]); }

static int32_t pudu_win_clip_clear(const std::vector<std::string> &) {
  if (OpenClipboard(nullptr)) {
    EmptyClipboard();
    CloseClipboard();
  }
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_displays(const std::vector<std::string> &fields) {
  PuduMonitorCtx ctx;
  EnumDisplayMonitors(nullptr, nullptr, pudu_monitor_enum, reinterpret_cast<LPARAM>(&ctx));
  pudu_event({"displays", fields[2], ctx.out.str()});
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_power_watch(const std::vector<std::string> &fields) {
  pudu_win_power_watching = fields[2] == "1";
  (void)pudu_win_power_watching;
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_notify(const std::vector<std::string> &) { return PUDU_WEBVIEW_DONE; }

static int32_t pudu_win_system_command(const std::vector<std::string> &fields) {
  static const PuduWinOsFactory table[] = {
    { "clipboard-read", 3, pudu_win_clip_read },
    { "clipboard-write", 3, pudu_win_clip_write },
    { "clipboard-write-html", 4, pudu_win_clip_write_html },
    { "clipboard-clear", 2, pudu_win_clip_clear },
    { "displays", 3, pudu_win_displays },
    { "power-watch", 3, pudu_win_power_watch },
    { "notify", 7, pudu_win_notify },
  };
  if (fields.size() < 2) return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "a system record is too short");
  for (const auto &entry : table) {
    if (fields[1] == entry.kind && fields.size() == entry.expectedCount) return entry.handler(fields);
  }
  return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "unknown system command");
}

static int32_t pudu_win_shortcut_register(const std::vector<std::string> &fields) {
  UINT mods = 0, vk = 0;
  if (!pudu_parse_win_chord(fields[2], mods, vk))
    return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "unsupported Windows shortcut chord");
  int id = pudu_win_next_hotkey++;
  if (!RegisterHotKey(nullptr, id, mods, vk))
    return pudu_refuse(PUDU_WEBVIEW_PLATFORM, "RegisterHotKey refused the shortcut");
  pudu_win_hotkeys[fields[2]] = id;
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_shortcut_unregister(const std::vector<std::string> &fields) {
  auto it = pudu_win_hotkeys.find(fields[2]);
  if (it != pudu_win_hotkeys.end()) {
    UnregisterHotKey(nullptr, it->second);
    pudu_win_hotkeys.erase(it);
  }
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_shortcut_clear(const std::vector<std::string> &) {
  for (const auto &entry : pudu_win_hotkeys) UnregisterHotKey(nullptr, entry.second);
  pudu_win_hotkeys.clear();
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_shortcut_command(const std::vector<std::string> &fields) {
  static const PuduWinOsFactory table[] = {
    { "register", 3, pudu_win_shortcut_register },
    { "unregister", 3, pudu_win_shortcut_unregister },
    { "clear", 2, pudu_win_shortcut_clear },
  };
  if (fields.size() < 2) return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "a shortcut record is too short");
  for (const auto &entry : table) {
    if (fields[1] == entry.kind && fields.size() == entry.expectedCount) return entry.handler(fields);
  }
  return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "unknown shortcut command");
}

static int32_t pudu_win_tray_unsupported(const std::vector<std::string> &) {
  return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "tray icons require a registered notification window on Windows");
}

int32_t pudu_win_os_command(const std::vector<std::string> &fields) {
  static const PuduWinOsFactory table[] = {
    { "system", 0, pudu_win_system_command },
    { "shortcut", 0, pudu_win_shortcut_command },
    { "tray", 0, pudu_win_tray_unsupported },
  };
  for (const auto &entry : table) {
    if (fields[0] == entry.kind) return entry.handler(fields);
  }
  return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "unknown os record");
}

int32_t pudu_win_window_vibrancy(PuduWindow *owner, const std::string &kind) {
  static const std::unordered_map<std::string, int> backdrops = {
    { "none", 1 }, { "mica", 2 }, { "acrylic", 3 }, { "tabbed", 4 }
  };
  auto it = backdrops.find(kind);
  if (it == backdrops.end()) return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "vibrancy material is not supported on Windows");
  int backdrop = it->second;
  HMODULE dwm = LoadLibraryW(L"dwmapi.dll");
  if (dwm == nullptr) return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "dwmapi.dll is unavailable");
  using DwmSetAttr = HRESULT(WINAPI *)(HWND, DWORD, LPCVOID, DWORD);
  auto fn = reinterpret_cast<DwmSetAttr>(reinterpret_cast<void *>(GetProcAddress(dwm, "DwmSetWindowAttribute")));
  HRESULT hr = fn != nullptr ? fn(owner->hwnd, 38 /* DWMWA_SYSTEMBACKDROP_TYPE */, &backdrop, sizeof backdrop) : E_NOTIMPL;
  FreeLibrary(dwm);
  if (FAILED(hr)) return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "system backdrop requires Windows 11 22H2+");
  return PUDU_WEBVIEW_DONE;
}
