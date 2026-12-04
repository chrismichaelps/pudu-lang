#include "pudu_webview_win.h"

#include <cstring>
#include <map>
#include <mutex>
#include <sstream>
#include <unordered_map>
#include <utility>


using PuduWinOsHandler = int32_t (*)(const std::vector<std::string> &fields);

struct PuduWinOsFactory {
  const char *kind;
  size_t expectedCount;
  PuduWinOsHandler handler;
};

static bool pudu_win_power_watching = false;
static std::map<std::string, int> pudu_win_hotkeys;
static std::map<int, std::string> pudu_win_hotkey_chords;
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

static void pudu_clip_put(UINT format, const void *data, size_t bytes) {
  HGLOBAL mem = GlobalAlloc(GMEM_MOVEABLE, bytes);
  if (mem == nullptr) return;
  void *dst = GlobalLock(mem);
  if (dst != nullptr) {
    memcpy(dst, data, bytes);
    GlobalUnlock(mem);
    SetClipboardData(format, mem);
  } else {
    GlobalFree(mem);
  }
}

static int32_t pudu_win_clip_write_text(const std::string &text) {
  std::wstring wide = pudu_wide(text);
  if (OpenClipboard(nullptr)) {
    EmptyClipboard();
    pudu_clip_put(CF_UNICODETEXT, wide.c_str(), (wide.size() + 1) * sizeof(wchar_t));
    CloseClipboard();
  }
  return PUDU_WEBVIEW_DONE;
}

static std::string pudu_format_cf_html(const std::string &fragment) {
  static const char prefix[] = "<html>\r\n<body>\r\n<!--StartFragment-->";
  static const char suffix[] = "<!--EndFragment-->\r\n</body>\r\n</html>";
  const size_t startHtml = 97;
  const size_t startFrag = startHtml + sizeof(prefix) - 1;
  const size_t endFrag = startFrag + fragment.size();
  const size_t endHtml = endFrag + sizeof(suffix) - 1;
  char header[128];
  snprintf(header, sizeof header,
           "Version:0.9\r\nStartHTML:%010zu\r\nEndHTML:%010zu\r\nStartFragment:%010zu\r\nEndFragment:%010zu\r\n",
           startHtml, endHtml, startFrag, endFrag);
  return std::string(header) + prefix + fragment + suffix;
}

static int32_t pudu_win_clip_write(const std::vector<std::string> &fields) { return pudu_win_clip_write_text(fields[2]); }

static int32_t pudu_win_clip_write_html(const std::vector<std::string> &fields) {
  std::string cfHtml = pudu_format_cf_html(fields[2]);
  std::wstring wide = pudu_wide(fields[3]);
  UINT htmlFmt = RegisterClipboardFormatW(L"HTML Format");
  if (OpenClipboard(nullptr)) {
    EmptyClipboard();
    if (htmlFmt != 0) pudu_clip_put(htmlFmt, cfHtml.c_str(), cfHtml.size() + 1);
    pudu_clip_put(CF_UNICODETEXT, wide.c_str(), (wide.size() + 1) * sizeof(wchar_t));
    CloseClipboard();
  }
  return PUDU_WEBVIEW_DONE;
}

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
  return PUDU_WEBVIEW_DONE;
}

void pudu_win_power_event(WPARAM wparam) {
  if (!pudu_win_power_watching) return;
  struct PuduPowerKind {
    WPARAM event;
    const char *state;
  };
  static const PuduPowerKind table[] = {
    { PBT_APMSUSPEND, "suspend" },
    { PBT_APMRESUMEAUTOMATIC, "resume" },
    { PBT_APMRESUMESUSPEND, "resume" },
  };
  for (const auto &entry : table) {
    if (wparam == entry.event) {
      pudu_event({"power", entry.state});
      return;
    }
  }
  if (wparam == PBT_APMPOWERSTATUSCHANGE) {
    SYSTEM_POWER_STATUS status = {};
    if (GetSystemPowerStatus(&status)) {
      if (status.ACLineStatus == 0) pudu_event({"power", "battery"});
      else if (status.ACLineStatus == 1) pudu_event({"power", "ac"});
    }
  }
}

static int32_t pudu_win_notify(const std::vector<std::string> &fields) { return pudu_win_tray_notify(fields); }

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

/* Windows Hello through the user-consent verifier's window interop. The
   interfaces are declared here, so any toolchain builds it without the SDK's
   WinRT headers; combase is loaded at run time. The interop needs Windows 11
   (build 22000); where activation or the interface is missing the answer is
   unavailable. Interface ids: the interop's from the Win32 metadata, the two
   parameterized ids derived from their WinRT signatures. */
namespace {
constexpr IID PUDU_IID_HELLO_INTEROP = {0x39e050c3, 0x4e74, 0x441a, {0x8d, 0xc0, 0xb8, 0x11, 0x04, 0xdf, 0x94, 0x9c}};
constexpr IID PUDU_IID_HELLO_OPERATION = {0xfd596ffd, 0x2318, 0x558f, {0x9d, 0xbe, 0xd2, 0x1d, 0xf4, 0x37, 0x64, 0xa5}};
constexpr IID PUDU_IID_HELLO_COMPLETED = {0x0cffc6c9, 0x4c2b, 0x5cd4, {0xb3, 0x8c, 0x7b, 0x8d, 0xf3, 0xff, 0x5a, 0xfb}};
constexpr IID PUDU_IID_AGILE = {0x94ea2b94, 0xe9cc, 0x49e0, {0xc0, 0xff, 0xee, 0x64, 0xca, 0x8f, 0x5b, 0x90}};
constexpr IID PUDU_IID_UNKNOWN = {0x00000000, 0x0000, 0x0000, {0xc0, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x46}};
constexpr int PUDU_ASYNC_COMPLETED = 1, PUDU_ASYNC_CANCELED = 2;

using PuduHstring = void *;
using PuduCreateString = HRESULT(WINAPI *)(const wchar_t *, UINT32, PuduHstring *);
using PuduDeleteString = HRESULT(WINAPI *)(PuduHstring);
using PuduActivationFactory = HRESULT(WINAPI *)(PuduHstring, REFIID, void **);

struct PuduHelloInteropVtbl {
  HRESULT(STDMETHODCALLTYPE *QueryInterface)(void *, REFIID, void **);
  ULONG(STDMETHODCALLTYPE *AddRef)(void *);
  ULONG(STDMETHODCALLTYPE *Release)(void *);
  HRESULT(STDMETHODCALLTYPE *GetIids)(void *, ULONG *, IID **);
  HRESULT(STDMETHODCALLTYPE *GetRuntimeClassName)(void *, PuduHstring *);
  HRESULT(STDMETHODCALLTYPE *GetTrustLevel)(void *, int *);
  HRESULT(STDMETHODCALLTYPE *RequestVerificationForWindowAsync)(void *, HWND, PuduHstring, REFIID, void **);
};
struct PuduHelloInterop { const PuduHelloInteropVtbl *vtbl; };

struct PuduHelloOperationVtbl {
  HRESULT(STDMETHODCALLTYPE *QueryInterface)(void *, REFIID, void **);
  ULONG(STDMETHODCALLTYPE *AddRef)(void *);
  ULONG(STDMETHODCALLTYPE *Release)(void *);
  HRESULT(STDMETHODCALLTYPE *GetIids)(void *, ULONG *, IID **);
  HRESULT(STDMETHODCALLTYPE *GetRuntimeClassName)(void *, PuduHstring *);
  HRESULT(STDMETHODCALLTYPE *GetTrustLevel)(void *, int *);
  HRESULT(STDMETHODCALLTYPE *put_Completed)(void *, void *);
  HRESULT(STDMETHODCALLTYPE *get_Completed)(void *, void **);
  HRESULT(STDMETHODCALLTYPE *GetResults)(void *, int *);
};
struct PuduHelloOperation { const PuduHelloOperationVtbl *vtbl; };

/* Each verifier result and the outcome word it means. */
struct PuduHelloOutcome {
  int result;
  const char *outcome;
};
const PuduHelloOutcome PUDU_HELLO_OUTCOMES[] = {
  { 0, "verified" },     /* Verified */
  { 1, "unavailable" },  /* DeviceNotPresent */
  { 2, "unavailable" },  /* NotConfiguredForUser */
  { 3, "unavailable" },  /* DisabledByPolicy */
  { 6, "cancelled" },    /* Canceled */
};

const char *pudu_hello_outcome(int result) {
  for (const auto &entry : PUDU_HELLO_OUTCOMES)
    if (entry.result == result) return entry.outcome;
  return "failed";
}

/* The completion handler: agile, so the operation calls it on whichever
   thread finishes instead of marshalling back to a UI thread. */
struct PuduHelloHandler;
struct PuduHelloHandlerVtbl {
  HRESULT(STDMETHODCALLTYPE *QueryInterface)(PuduHelloHandler *, REFIID, void **);
  ULONG(STDMETHODCALLTYPE *AddRef)(PuduHelloHandler *);
  ULONG(STDMETHODCALLTYPE *Release)(PuduHelloHandler *);
  HRESULT(STDMETHODCALLTYPE *Invoke)(PuduHelloHandler *, PuduHelloOperation *, int);
};
struct PuduHelloHandler {
  const PuduHelloHandlerVtbl *vtbl;
  LONG references;
  std::string *ticket;
};

ULONG STDMETHODCALLTYPE pudu_hello_add_ref(PuduHelloHandler *self) { return (ULONG)InterlockedIncrement(&self->references); }

ULONG STDMETHODCALLTYPE pudu_hello_release(PuduHelloHandler *self) {
  LONG left = InterlockedDecrement(&self->references);
  if (left == 0) {
    delete self->ticket;
    delete self;
  }
  return (ULONG)left;
}

HRESULT STDMETHODCALLTYPE pudu_hello_query(PuduHelloHandler *self, REFIID riid, void **out) {
  if (IsEqualIID(riid, PUDU_IID_UNKNOWN) || IsEqualIID(riid, PUDU_IID_HELLO_COMPLETED) || IsEqualIID(riid, PUDU_IID_AGILE)) {
    *out = self;
    pudu_hello_add_ref(self);
    return S_OK;
  }
  *out = nullptr;
  return E_NOINTERFACE;
}

HRESULT STDMETHODCALLTYPE pudu_hello_invoke(PuduHelloHandler *self, PuduHelloOperation *operation, int status) {
  const char *outcome = "failed";
  int result = 0;
  if (status == PUDU_ASYNC_COMPLETED && operation != nullptr && SUCCEEDED(operation->vtbl->GetResults(operation, &result)))
    outcome = pudu_hello_outcome(result);
  else if (status == PUDU_ASYNC_CANCELED)
    outcome = "cancelled";
  pudu_verified_later(*self->ticket, outcome);
  return S_OK;
}

const PuduHelloHandlerVtbl PUDU_HELLO_HANDLER_VTBL = {pudu_hello_query, pudu_hello_add_ref, pudu_hello_release, pudu_hello_invoke};

/* The prompt is owned by the application's first window, or the foreground window before one exists. */
HWND pudu_hello_owner() {
  for (const auto &entry : pudu_host().windows)
    if (entry.second != nullptr && entry.second->hwnd != nullptr) return entry.second->hwnd;
  return GetForegroundWindow();
}

/* Starts the verification; false when the verifier cannot be reached, which answers unavailable. */
bool pudu_hello_request(const std::string &ticket, const std::string &reason) {
  HMODULE combase = GetModuleHandleW(L"combase.dll");
  if (combase == nullptr) combase = LoadLibraryW(L"combase.dll");
  if (combase == nullptr) return false;
  auto create = reinterpret_cast<PuduCreateString>(reinterpret_cast<void *>(GetProcAddress(combase, "WindowsCreateString")));
  auto destroy = reinterpret_cast<PuduDeleteString>(reinterpret_cast<void *>(GetProcAddress(combase, "WindowsDeleteString")));
  auto factory = reinterpret_cast<PuduActivationFactory>(reinterpret_cast<void *>(GetProcAddress(combase, "RoGetActivationFactory")));
  if (create == nullptr || destroy == nullptr || factory == nullptr) return false;
  static const wchar_t klass[] = L"Windows.Security.Credentials.UI.UserConsentVerifier";
  PuduHstring name = nullptr;
  if (FAILED(create(klass, (UINT32)(sizeof klass / sizeof klass[0] - 1), &name))) return false;
  PuduHelloInterop *interop = nullptr;
  HRESULT activated = factory(name, PUDU_IID_HELLO_INTEROP, reinterpret_cast<void **>(&interop));
  destroy(name);
  if (FAILED(activated) || interop == nullptr) return false;
  std::wstring wide = pudu_wide(reason);
  PuduHstring message = nullptr;
  PuduHelloOperation *operation = nullptr;
  HRESULT requested = E_FAIL;
  if (SUCCEEDED(create(wide.c_str(), (UINT32)wide.size(), &message))) {
    requested = interop->vtbl->RequestVerificationForWindowAsync(interop, pudu_hello_owner(), message, PUDU_IID_HELLO_OPERATION,
                                                                 reinterpret_cast<void **>(&operation));
    destroy(message);
  }
  interop->vtbl->Release(interop);
  if (FAILED(requested) || operation == nullptr) return false;
  auto *handler = new PuduHelloHandler{&PUDU_HELLO_HANDLER_VTBL, 1, new std::string(ticket)};
  HRESULT attached = operation->vtbl->put_Completed(operation, handler);
  pudu_hello_release(handler);
  operation->vtbl->Release(operation);
  if (FAILED(attached)) pudu_verified_later(ticket, "failed");
  return true;
}
}  // namespace

static int32_t pudu_win_verify(const std::vector<std::string> &fields) {
  if (fields[3].empty()) return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "a verification needs a reason");
  if (!pudu_hello_request(fields[2], fields[3])) pudu_event({"verified", fields[2], "unavailable"});
  return PUDU_WEBVIEW_DONE;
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
  auto existing = pudu_win_hotkeys.find(fields[2]);
  if (existing != pudu_win_hotkeys.end()) {
    UnregisterHotKey(nullptr, existing->second);
    pudu_win_hotkey_chords.erase(existing->second);
    pudu_win_hotkeys.erase(existing);
  }
  int id = pudu_win_next_hotkey++;
  if (!RegisterHotKey(nullptr, id, mods, vk))
    return pudu_refuse(PUDU_WEBVIEW_PLATFORM, "RegisterHotKey refused the shortcut");
  pudu_win_hotkeys[fields[2]] = id;
  pudu_win_hotkey_chords[id] = fields[2];
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_shortcut_unregister(const std::vector<std::string> &fields) {
  auto it = pudu_win_hotkeys.find(fields[2]);
  if (it != pudu_win_hotkeys.end()) {
    UnregisterHotKey(nullptr, it->second);
    pudu_win_hotkey_chords.erase(it->second);
    pudu_win_hotkeys.erase(it);
  }
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_win_shortcut_clear(const std::vector<std::string> &) {
  for (const auto &entry : pudu_win_hotkeys) UnregisterHotKey(nullptr, entry.second);
  pudu_win_hotkeys.clear();
  pudu_win_hotkey_chords.clear();
  return PUDU_WEBVIEW_DONE;
}

void pudu_win_hotkey_fired(int id) {
  auto it = pudu_win_hotkey_chords.find(id);
  if (it != pudu_win_hotkey_chords.end()) {
    pudu_event({"shortcut", it->second});
  }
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

int32_t pudu_win_os_command(const std::vector<std::string> &fields) {
  static const PuduWinOsFactory table[] = {
    { "system", 0, pudu_win_system_command },
    { "shortcut", 0, pudu_win_shortcut_command },
    { "tray", 0, pudu_win_tray_command },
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
