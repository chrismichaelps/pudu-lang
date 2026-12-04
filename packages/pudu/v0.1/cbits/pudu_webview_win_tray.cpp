#include "pudu_webview_win.h"

#include <shellapi.h>

#include <cstring>
#include <map>
#include <string>
#include <vector>

namespace {

constexpr wchar_t PUDU_TRAY_CLASS[] = L"PuduWebviewTrayWindow";
constexpr UINT PUDU_WM_TRAY = WM_APP + 10;
constexpr UINT PUDU_NOTIFY_UID = 1;
constexpr UINT PUDU_FIRST_TRAY_UID = 2;
constexpr UINT PUDU_FIRST_TRAY_CMD = 0x5000;

struct PuduWinTrayEntry {
  UINT uid = 0;
  std::string id;
  std::string title;
  std::string tooltip;
  std::string menuEncoding;
};

HWND pudu_tray_hwnd = nullptr;
UINT pudu_next_tray_uid = PUDU_FIRST_TRAY_UID;
std::map<std::string, PuduWinTrayEntry> pudu_trays_by_id;
std::map<UINT, std::string> pudu_trays_by_uid;
bool pudu_notify_icon_added = false;
std::string pudu_last_notify_ticket;

void pudu_copy_wide(wchar_t *dst, size_t capacity, const std::string &utf8) {
  if (capacity == 0) return;
  std::wstring wide = pudu_wide(utf8);
  size_t count = wide.size() < capacity - 1 ? wide.size() : capacity - 1;
  if (count > 0) memcpy(dst, wide.c_str(), count * sizeof(wchar_t));
  dst[count] = L'\0';
}

std::vector<std::string> pudu_tray_split(const std::string &text, char sep) {
  std::vector<std::string> parts;
  size_t start = 0;
  for (size_t i = 0; i <= text.size(); i++) {
    if (i == text.size() || text[i] == sep) {
      parts.push_back(text.substr(start, i - start));
      start = i + 1;
    }
  }
  return parts;
}

void pudu_show_tray_menu(const PuduWinTrayEntry &entry) {
  if (entry.menuEncoding.empty() || pudu_tray_hwnd == nullptr) return;
  HMENU root = CreatePopupMenu();
  if (root == nullptr) return;
  std::vector<HMENU> stack = {root};
  std::vector<std::string> itemIds;
  for (const std::string &line : pudu_tray_split(entry.menuEncoding, '\n')) {
    if (line.empty()) continue;
    std::vector<std::string> parts = pudu_tray_split(line, '\t');
    long depth = parts.size() > 1 ? strtol(parts[1].c_str(), nullptr, 10) : -1;
    if (depth < 0 || (size_t)depth >= stack.size()) continue;
    stack.resize((size_t)depth + 1);
    HMENU parent = stack.back();
    if (parts[0] == "menu" && parts.size() == 3) {
      HMENU sub = CreatePopupMenu();
      AppendMenuW(parent, MF_POPUP | MF_STRING, (UINT_PTR)sub, pudu_wide(parts[2]).c_str());
      stack.push_back(sub);
    } else if (parts[0] == "item" && parts.size() == 5) {
      UINT cmd = PUDU_FIRST_TRAY_CMD + (UINT)itemIds.size();
      itemIds.push_back(parts[2]);
      AppendMenuW(parent, MF_STRING, cmd, pudu_wide(parts[4]).c_str());
    } else if (parts[0] == "separator" || parts[0] == "sep") {
      AppendMenuW(parent, MF_SEPARATOR, 0, nullptr);
    }
  }
  POINT pt = {};
  GetCursorPos(&pt);
  SetForegroundWindow(pudu_tray_hwnd);
  UINT chosen = (UINT)TrackPopupMenu(root, TPM_RETURNCMD | TPM_RIGHTBUTTON | TPM_NONOTIFY, pt.x, pt.y, 0, pudu_tray_hwnd, nullptr);
  DestroyMenu(root);
  if (chosen >= PUDU_FIRST_TRAY_CMD) {
    size_t idx = (size_t)(chosen - PUDU_FIRST_TRAY_CMD);
    if (idx < itemIds.size()) {
      pudu_event({"tray-menu", entry.id, itemIds[idx]});
    }
  }
}

LRESULT CALLBACK pudu_tray_proc(HWND hwnd, UINT message, WPARAM wparam, LPARAM lparam) {
  if (message == PUDU_WM_TRAY) {
    UINT uid = (UINT)wparam;
    UINT ev = LOWORD(lparam);
    if (ev == NIN_BALLOONUSERCLICK && !pudu_last_notify_ticket.empty()) {
      pudu_event({"notify-click", pudu_last_notify_ticket});
      return 0;
    }
    auto itUid = pudu_trays_by_uid.find(uid);
    if (itUid != pudu_trays_by_uid.end()) {
      auto itEntry = pudu_trays_by_id.find(itUid->second);
      if (itEntry != pudu_trays_by_id.end()) {
        if (ev == WM_LBUTTONUP) {
          pudu_event({"tray-click", itEntry->second.id, "primary"});
        } else if (ev == WM_MBUTTONUP) {
          pudu_event({"tray-click", itEntry->second.id, "middle"});
        } else if (ev == WM_RBUTTONUP) {
          pudu_event({"tray-click", itEntry->second.id, "secondary"});
          pudu_show_tray_menu(itEntry->second);
        }
      }
    }
    return 0;
  }
  return DefWindowProcW(hwnd, message, wparam, lparam);
}

bool pudu_ensure_tray_window() {
  if (pudu_tray_hwnd != nullptr) return true;
  HINSTANCE instance = GetModuleHandleW(nullptr);
  WNDCLASSEXW cls = {};
  cls.cbSize = sizeof cls;
  cls.lpfnWndProc = pudu_tray_proc;
  cls.hInstance = instance;
  cls.lpszClassName = PUDU_TRAY_CLASS;
  RegisterClassExW(&cls);
  pudu_tray_hwnd = CreateWindowExW(0, PUDU_TRAY_CLASS, L"PuduTray", 0, 0, 0, 0, 0, nullptr, nullptr, instance, nullptr);
  return pudu_tray_hwnd != nullptr;
}

std::string pudu_tray_tip(const PuduWinTrayEntry &entry) {
  if (!entry.tooltip.empty()) return entry.tooltip;
  if (!entry.title.empty()) return entry.title;
  return entry.id;
}

void pudu_tray_modify(const PuduWinTrayEntry &entry) {
  if (pudu_tray_hwnd == nullptr) return;
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof nid;
  nid.hWnd = pudu_tray_hwnd;
  nid.uID = entry.uid;
  nid.uFlags = NIF_TIP;
  pudu_copy_wide(nid.szTip, sizeof nid.szTip / sizeof nid.szTip[0], pudu_tray_tip(entry));
  Shell_NotifyIconW(NIM_MODIFY, &nid);
}

using PuduWinTrayHandler = int32_t (*)(const std::string &id, const std::vector<std::string> &fields);

struct PuduWinTrayFactory {
  const char *kind;
  size_t expectedCount;
  PuduWinTrayHandler handler;
};

int32_t pudu_tray_destroy_id(const std::string &id) {
  auto it = pudu_trays_by_id.find(id);
  if (it != pudu_trays_by_id.end()) {
    if (pudu_tray_hwnd != nullptr) {
      NOTIFYICONDATAW nid = {};
      nid.cbSize = sizeof nid;
      nid.hWnd = pudu_tray_hwnd;
      nid.uID = it->second.uid;
      Shell_NotifyIconW(NIM_DELETE, &nid);
    }
    pudu_trays_by_uid.erase(it->second.uid);
    pudu_trays_by_id.erase(it);
  }
  return PUDU_WEBVIEW_DONE;
}

int32_t pudu_tray_create(const std::string &id, const std::vector<std::string> &fields) {
  if (!pudu_ensure_tray_window()) return pudu_refuse(PUDU_WEBVIEW_PLATFORM, "tray window could not be created");
  pudu_tray_destroy_id(id);
  PuduWinTrayEntry entry;
  entry.uid = pudu_next_tray_uid++;
  entry.id = id;
  entry.title = fields[3];
  entry.tooltip = fields[4];
  entry.menuEncoding = fields[6];
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof nid;
  nid.hWnd = pudu_tray_hwnd;
  nid.uID = entry.uid;
  nid.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  nid.uCallbackMessage = PUDU_WM_TRAY;
  nid.hIcon = LoadIconW(nullptr, MAKEINTRESOURCEW(32512));
  pudu_copy_wide(nid.szTip, sizeof nid.szTip / sizeof nid.szTip[0], pudu_tray_tip(entry));
  if (!Shell_NotifyIconW(NIM_ADD, &nid)) return pudu_refuse(PUDU_WEBVIEW_PLATFORM, "Shell_NotifyIconW refused tray creation");
  pudu_trays_by_uid[entry.uid] = id;
  pudu_trays_by_id[id] = std::move(entry);
  return PUDU_WEBVIEW_DONE;
}

int32_t pudu_tray_title(const std::string &id, const std::vector<std::string> &fields) {
  auto it = pudu_trays_by_id.find(id);
  if (it == pudu_trays_by_id.end()) return pudu_refuse(PUDU_WEBVIEW_UNKNOWN, "tray icon does not exist");
  it->second.title = fields[3];
  pudu_tray_modify(it->second);
  return PUDU_WEBVIEW_DONE;
}

int32_t pudu_tray_tooltip(const std::string &id, const std::vector<std::string> &fields) {
  auto it = pudu_trays_by_id.find(id);
  if (it == pudu_trays_by_id.end()) return pudu_refuse(PUDU_WEBVIEW_UNKNOWN, "tray icon does not exist");
  it->second.tooltip = fields[3];
  pudu_tray_modify(it->second);
  return PUDU_WEBVIEW_DONE;
}

int32_t pudu_tray_icon(const std::string &id, const std::vector<std::string> &) {
  if (pudu_trays_by_id.find(id) == pudu_trays_by_id.end()) return pudu_refuse(PUDU_WEBVIEW_UNKNOWN, "tray icon does not exist");
  return PUDU_WEBVIEW_DONE;
}

int32_t pudu_tray_menu(const std::string &id, const std::vector<std::string> &fields) {
  auto it = pudu_trays_by_id.find(id);
  if (it == pudu_trays_by_id.end()) return pudu_refuse(PUDU_WEBVIEW_UNKNOWN, "tray icon does not exist");
  it->second.menuEncoding = fields[3];
  return PUDU_WEBVIEW_DONE;
}

int32_t pudu_tray_destroy(const std::string &id, const std::vector<std::string> &) { return pudu_tray_destroy_id(id); }

}  // namespace

int32_t pudu_win_tray_command(const std::vector<std::string> &fields) {
  static const PuduWinTrayFactory table[] = {
    { "create", 7, pudu_tray_create },
    { "title", 4, pudu_tray_title },
    { "tooltip", 4, pudu_tray_tooltip },
    { "icon", 4, pudu_tray_icon },
    { "menu", 4, pudu_tray_menu },
    { "destroy", 3, pudu_tray_destroy },
  };
  if (fields.size() < 3) return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "tray record needs an id and verb");
  for (const auto &entry : table) {
    if (fields[2] == entry.kind && fields.size() == entry.expectedCount) return entry.handler(fields[1], fields);
  }
  return pudu_refuse(PUDU_WEBVIEW_MALFORMED, "unknown tray command");
}

int32_t pudu_win_tray_notify(const std::vector<std::string> &fields) {
  if (!pudu_ensure_tray_window()) return pudu_refuse(PUDU_WEBVIEW_PLATFORM, "notification host window could not be created");
  pudu_last_notify_ticket = fields[2];
  std::string body = fields[5].empty() ? fields[4] : (fields[5] + "\n" + fields[4]);
  bool silent = fields[6] == "1";
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof nid;
  nid.hWnd = pudu_tray_hwnd;
  nid.uID = PUDU_NOTIFY_UID;
  nid.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_INFO;
  nid.uCallbackMessage = PUDU_WM_TRAY;
  nid.hIcon = LoadIconW(nullptr, MAKEINTRESOURCEW(32512));
  nid.dwInfoFlags = NIIF_INFO | (silent ? NIIF_NOSOUND : 0);
  pudu_copy_wide(nid.szTip, sizeof nid.szTip / sizeof nid.szTip[0], fields[3]);
  pudu_copy_wide(nid.szInfoTitle, sizeof nid.szInfoTitle / sizeof nid.szInfoTitle[0], fields[3]);
  pudu_copy_wide(nid.szInfo, sizeof nid.szInfo / sizeof nid.szInfo[0], body);
  Shell_NotifyIconW(pudu_notify_icon_added ? NIM_MODIFY : NIM_ADD, &nid);
  pudu_notify_icon_added = true;
  return PUDU_WEBVIEW_DONE;
}
