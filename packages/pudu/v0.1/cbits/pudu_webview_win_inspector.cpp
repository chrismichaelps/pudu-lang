/* The page inspector of a view. The platform opens one in a window of the
   browser process and says nothing about it afterwards, so that window is
   found, watched and closed here. */

#include "pudu_webview_win.h"

#include <algorithm>

/* How often the inspectors are looked at. */
static const UINT PUDU_INSPECTOR_INTERVAL = 500;

/* Looks allowed before an inspector that was asked for must have a window. */
static const int PUDU_INSPECTOR_PATIENCE = 20;

static const wchar_t PUDU_INSPECTOR_TITLE[] = L"DevTools";

static UINT_PTR pudu_inspector_timer = 0;

struct PuduInspectorWindow {
  HWND hwnd;
  DWORD process;
  std::wstring title;
};

static BOOL CALLBACK pudu_collect_inspector(HWND hwnd, LPARAM data) {
  wchar_t title[512];
  int length = GetWindowTextW(hwnd, title, 512);
  if (length > 0 && IsWindowVisible(hwnd) && wcsncmp(title, PUDU_INSPECTOR_TITLE, wcslen(PUDU_INSPECTOR_TITLE)) == 0) {
    PuduInspectorWindow found = {hwnd, 0, std::wstring(title, (size_t)length)};
    GetWindowThreadProcessId(hwnd, &found.process);
    reinterpret_cast<std::vector<PuduInspectorWindow> *>(data)->push_back(found);
  }
  return TRUE;
}

static DWORD pudu_browser_process(PuduView *view) {
  UINT32 process = 0;
  if (view->web == nullptr || FAILED(view->web->get_BrowserProcessId(&process))) return 0;
  return (DWORD)process;
}

/* Whether the title names the page the view shows; it leaves the scheme out. */
static bool pudu_inspector_names(PuduView *view, const std::wstring &title) {
  LPWSTR source = nullptr;
  if (FAILED(view->web->get_Source(&source)) || source == nullptr) return false;
  std::wstring page(source);
  CoTaskMemFree(source);
  size_t scheme = page.find(L"://");
  if (scheme != std::wstring::npos) page.erase(0, scheme + 3);
  return !page.empty() && title.find(page) != std::wstring::npos;
}

/* The view a new inspector belongs to: one that asked for it, then one whose
   page it names, then the only one it can be. */
static PuduView *pudu_inspector_owner(const PuduInspectorWindow &window) {
  std::vector<PuduView *> able;
  for (auto &entry : pudu_host().views) {
    PuduView *view = entry.second.get();
    if (view->devtools && view->inspector == nullptr && pudu_browser_process(view) == window.process) able.push_back(view);
  }
  for (PuduView *view : able) {
    if (view->inspectorPatience > 0) return view;
  }
  for (PuduView *view : able) {
    if (pudu_inspector_names(view, window.title)) return view;
  }
  return able.size() == 1 ? able.front() : nullptr;
}

static void pudu_inspector_report(PuduView *view, bool open) {
  view->inspecting = open;
  pudu_event({"devtools", std::to_string(view->id), open ? "open" : "closed"});
}

static void pudu_look_at_inspectors() {
  std::vector<PuduInspectorWindow> windows;
  EnumWindows(pudu_collect_inspector, reinterpret_cast<LPARAM>(&windows));
  auto &views = pudu_host().views;
  for (auto &entry : views) {
    PuduView *view = entry.second.get();
    auto held = std::find_if(windows.begin(), windows.end(),
                             [view](const PuduInspectorWindow &window) { return window.hwnd == view->inspector; });
    if (held == windows.end()) {
      view->inspector = nullptr;
    } else {
      windows.erase(held);
    }
  }
  for (const PuduInspectorWindow &window : windows) {
    PuduView *owner = pudu_inspector_owner(window);
    if (owner != nullptr) owner->inspector = window.hwnd;
  }
  for (auto &entry : views) {
    PuduView *view = entry.second.get();
    if (!view->devtools) continue;
    bool open = view->inspector != nullptr;
    if (open) {
      view->inspectorPatience = 0;
    } else if (view->inspectorPatience > 0) {
      view->inspectorPatience--;
      continue;
    }
    if (open != view->inspecting) pudu_inspector_report(view, open);
  }
}

static void CALLBACK pudu_inspector_tick(HWND, UINT, UINT_PTR, DWORD) {
  bool watched = false;
  for (const auto &entry : pudu_host().views) watched = watched || entry.second->devtools;
  if (watched) {
    pudu_look_at_inspectors();
  } else {
    KillTimer(nullptr, pudu_inspector_timer);
    pudu_inspector_timer = 0;
  }
}

void pudu_watch_inspectors() {
  if (pudu_inspector_timer == 0) pudu_inspector_timer = SetTimer(nullptr, 0, PUDU_INSPECTOR_INTERVAL, pudu_inspector_tick);
}

int32_t pudu_inspect(PuduView *view, const std::string &verb) {
  if (!view->devtools) {
    return pudu_refuse(PUDU_WEBVIEW_UNSUPPORTED, "developer tools are disabled for this view");
  }
  pudu_look_at_inspectors();
  bool open = view->inspector != nullptr || view->inspectorPatience > 0;
  if (verb != "devtools-state") {
    bool wanted = verb == "devtools-open" || (verb == "devtools-toggle" && !open);
    if (wanted) {
      if (FAILED(view->web->OpenDevToolsWindow())) {
        return pudu_refuse(PUDU_WEBVIEW_PLATFORM, "the inspector could not be opened");
      }
      if (view->inspector == nullptr) view->inspectorPatience = PUDU_INSPECTOR_PATIENCE;
    } else {
      view->inspectorPatience = 0;
      if (view->inspector != nullptr) PostMessageW(view->inspector, WM_CLOSE, 0, 0);
    }
    open = wanted;
  }
  pudu_inspector_report(view, open);
  return PUDU_WEBVIEW_DONE;
}
