#include "pudu_webview_win.h"

#include <cstring>
#include <map>
#include <mutex>
#include <sstream>
#include <unordered_map>
#include <utility>

/* Windows Hello is reached through the user-consent verifier's window
   interop, whose headers ship with the Windows SDK; a toolchain without them
   answers every verification as unavailable. */
#if defined(__has_include)
#if __has_include(<UserConsentVerifierInterop.h>) && __has_include(<windows.security.credentials.ui.h>) && \
    __has_include(<wrl/event.h>)
#define PUDU_WIN_HELLO 1
#endif
#endif

#ifdef PUDU_WIN_HELLO
#include <UserConsentVerifierInterop.h>
#include <roapi.h>
#include <windows.security.credentials.ui.h>
#include <wrl/client.h>
#include <wrl/event.h>
#include <wrl/wrappers/corewrappers.h>
#pragma comment(lib, "runtimeobject.lib")
#endif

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

/* Verification outcomes finish on a thread-pool thread; they wait here until
   the host thread's pump records them, since only that thread owns events. */
static std::mutex pudu_verified_lock;
static std::vector<std::pair<std::string, std::string>> pudu_verified_ready;

static void pudu_verified_later(const std::string &ticket, const char *outcome) {
  {
    std::lock_guard<std::mutex> guard(pudu_verified_lock);
    pudu_verified_ready.emplace_back(ticket, outcome);
  }
  PostThreadMessageW(pudu_host().thread, WM_APP, 0, 0);
}

void pudu_settle_verified() {
  std::vector<std::pair<std::string, std::string>> ready;
  {
    std::lock_guard<std::mutex> guard(pudu_verified_lock);
    ready.swap(pudu_verified_ready);
  }
  for (const auto &entry : ready) pudu_event({"verified", entry.first, entry.second});
}

#ifdef PUDU_WIN_HELLO
namespace {
using ABI::Windows::Foundation::AsyncStatus;
using ABI::Windows::Foundation::IAsyncOperation;
using ABI::Windows::Foundation::IAsyncOperationCompletedHandler;
using ABI::Windows::Security::Credentials::UI::UserConsentVerificationResult;

/* Each verifier result and the outcome word it means. */
struct PuduHelloOutcome {
  UserConsentVerificationResult result;
  const char *outcome;
};

const PuduHelloOutcome PUDU_HELLO_OUTCOMES[] = {
  { UserConsentVerificationResult::UserConsentVerificationResult_Verified, "verified" },
  { UserConsentVerificationResult::UserConsentVerificationResult_Canceled, "cancelled" },
  { UserConsentVerificationResult::UserConsentVerificationResult_DeviceNotPresent, "unavailable" },
  { UserConsentVerificationResult::UserConsentVerificationResult_NotConfiguredForUser, "unavailable" },
  { UserConsentVerificationResult::UserConsentVerificationResult_DisabledByPolicy, "unavailable" },
};

const char *pudu_hello_outcome(UserConsentVerificationResult result) {
  for (const auto &entry : PUDU_HELLO_OUTCOMES)
    if (entry.result == result) return entry.outcome;
  return "failed";
}

/* The prompt is owned by the application's first window, or the foreground window before one exists. */
HWND pudu_hello_owner() {
  for (const auto &entry : pudu_host().windows)
    if (entry.second != nullptr && entry.second->hwnd != nullptr) return entry.second->hwnd;
  return GetForegroundWindow();
}
}  // namespace
#endif

static int32_t pudu_win_verify(const std::vector<std::string> &fields) {
  const std::string &ticket = fields[2];
  if (fields[3].empty()) return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "a verification needs a reason");
#ifndef PUDU_WIN_HELLO
  pudu_event({"verified", ticket, "unavailable"});
  return PUDU_WEBVIEW_DONE;
#else
  using Microsoft::WRL::Callback;
  using Microsoft::WRL::ComPtr;
  using Microsoft::WRL::Wrappers::HStringReference;
  ComPtr<IUserConsentVerifierInterop> interop;
  HStringReference verifier(RuntimeClass_Windows_Security_Credentials_UI_UserConsentVerifier);
  if (FAILED(RoGetActivationFactory(verifier.Get(), IID_PPV_ARGS(&interop))) || interop == nullptr) {
    pudu_event({"verified", ticket, "unavailable"});
    return PUDU_WEBVIEW_DONE;
  }
  std::wstring message = pudu_wide(fields[3]);
  HStringReference reason(message.c_str());
  ComPtr<IAsyncOperation<UserConsentVerificationResult>> operation;
  if (FAILED(interop->RequestVerificationForWindowAsync(pudu_hello_owner(), reason.Get(), IID_PPV_ARGS(&operation))) ||
      operation == nullptr) {
    pudu_event({"verified", ticket, "failed"});
    return PUDU_WEBVIEW_DONE;
  }
  auto completed = Callback<IAsyncOperationCompletedHandler<UserConsentVerificationResult>>(
      [ticket](IAsyncOperation<UserConsentVerificationResult> *done, AsyncStatus status) -> HRESULT {
        UserConsentVerificationResult result = UserConsentVerificationResult::UserConsentVerificationResult_Canceled;
        const char *outcome = "failed";
        if (status == AsyncStatus::Completed && SUCCEEDED(done->GetResults(&result))) outcome = pudu_hello_outcome(result);
        else if (status == AsyncStatus::Canceled) outcome = "cancelled";
        pudu_verified_later(ticket, outcome);
        return S_OK;
      });
  if (FAILED(operation->put_Completed(completed.Get()))) pudu_event({"verified", ticket, "failed"});
  return PUDU_WEBVIEW_DONE;
#endif
}

static int32_t pudu_win_system_command(const std::vector<std::string> &fields) {
  static const PuduWinOsFactory table[] = {
    { "clipboard-read", 3, pudu_win_clip_read },
    { "verify", 4, pudu_win_verify },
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
