#include "pudu_webview_win.h"

#include <winhttp.h>

#include <mutex>
#include <thread>

/* Requests a block-cookies rule matches never reach the WebView2 network stack,
   which attaches cookies after WebResourceRequested runs and stores every
   Set-Cookie it receives. They are sent from a worker thread through WinHTTP
   with its cookie handling disabled, and the answer returns on the UI thread
   through the request's deferral. */

namespace {

/* WinHTTP decodes compressed bodies where the SDK offers the option; the encoding header then no longer applies. */
#ifdef WINHTTP_OPTION_DECOMPRESSION
constexpr bool PUDU_DECOMPRESSES = true;
#else
constexpr bool PUDU_DECOMPRESSES = false;
#endif

struct PuduFetched {
  int64_t id = 0;
  bool ok = false;
  DWORD status = 0;
  std::wstring reason;
  std::wstring headers;
  std::string body;
};

std::mutex pudu_fetched_lock;
std::vector<PuduFetched> pudu_fetched;

/* Headers WinHTTP or the page's own stack decides: cookies, framing and encoding. */
bool pudu_dropped_header(const std::wstring &name) {
  static const wchar_t *const dropped[] = {L"cookie",         L"cookie2",           L"set-cookie",
                                           L"set-cookie2",    L"content-length",    L"transfer-encoding",
                                           L"connection",     L"host"};
  for (const wchar_t *candidate : dropped)
    if (_wcsicmp(name.c_str(), candidate) == 0) return true;
  return false;
}

/* The raw response headers without the status line and the dropped headers. */
std::wstring pudu_kept_headers(const std::wstring &raw) {
  std::wstring kept;
  size_t start = raw.find(L"\r\n");
  while (start != std::wstring::npos && start + 2 < raw.size()) {
    size_t from = start + 2;
    size_t end = raw.find(L"\r\n", from);
    std::wstring line = raw.substr(from, end == std::wstring::npos ? std::wstring::npos : end - from);
    size_t colon = line.find(L':');
    std::wstring name = colon == std::wstring::npos ? std::wstring() : line.substr(0, colon);
    if (!name.empty() && !pudu_dropped_header(name) && !(PUDU_DECOMPRESSES && _wcsicmp(name.c_str(), L"content-encoding") == 0))
      kept += line + L"\r\n";
    start = end;
  }
  return kept;
}

std::wstring pudu_query_text(HINTERNET request, DWORD what) {
  DWORD size = 0;
  WinHttpQueryHeaders(request, what, WINHTTP_HEADER_NAME_BY_INDEX, WINHTTP_NO_OUTPUT_BUFFER, &size, WINHTTP_NO_HEADER_INDEX);
  if (size == 0) return std::wstring();
  std::wstring text(size / sizeof(wchar_t), L'\0');
  if (!WinHttpQueryHeaders(request, what, WINHTTP_HEADER_NAME_BY_INDEX, &text[0], &size, WINHTTP_NO_HEADER_INDEX))
    return std::wstring();
  text.resize(size / sizeof(wchar_t));
  return text;
}

/* One request sent without cookies; redirects are answered to the page, which follows them itself. */
void pudu_send_cookieless(PuduFetched &fetched, const std::wstring &uri, const std::wstring &method,
                          const std::wstring &headers, const std::string &body, const std::wstring &agent) {
  URL_COMPONENTS parts = {};
  parts.dwStructSize = sizeof parts;
  parts.dwHostNameLength = (DWORD)-1;
  parts.dwUrlPathLength = (DWORD)-1;
  parts.dwExtraInfoLength = (DWORD)-1;
  if (!WinHttpCrackUrl(uri.c_str(), (DWORD)uri.size(), 0, &parts)) return;
  std::wstring host(parts.lpszHostName, parts.dwHostNameLength);
  std::wstring path(parts.lpszUrlPath, parts.dwUrlPathLength);
  path.append(parts.lpszExtraInfo, parts.dwExtraInfoLength);
  HINTERNET session = WinHttpOpen(agent.empty() ? L"Pudu" : agent.c_str(), WINHTTP_ACCESS_TYPE_AUTOMATIC_PROXY,
                                  WINHTTP_NO_PROXY_NAME, WINHTTP_NO_PROXY_BYPASS, 0);
  HINTERNET connection = session ? WinHttpConnect(session, host.c_str(), parts.nPort, 0) : nullptr;
  DWORD secure = parts.nScheme == INTERNET_SCHEME_HTTPS ? WINHTTP_FLAG_SECURE : 0;
  HINTERNET request = connection ? WinHttpOpenRequest(connection, method.c_str(), path.c_str(), nullptr, WINHTTP_NO_REFERER,
                                                      WINHTTP_DEFAULT_ACCEPT_TYPES, secure)
                                 : nullptr;
  if (request != nullptr) {
    DWORD disabled = WINHTTP_DISABLE_COOKIES | WINHTTP_DISABLE_REDIRECTS;
    WinHttpSetOption(request, WINHTTP_OPTION_DISABLE_FEATURE, &disabled, sizeof disabled);
#ifdef WINHTTP_OPTION_DECOMPRESSION
    DWORD decompression = WINHTTP_DECOMPRESSION_FLAG_ALL;
    WinHttpSetOption(request, WINHTTP_OPTION_DECOMPRESSION, &decompression, sizeof decompression);
#endif
    LPVOID payload = body.empty() ? WINHTTP_NO_REQUEST_DATA : (LPVOID)body.data();
    BOOL sent = WinHttpSendRequest(request, headers.empty() ? WINHTTP_NO_ADDITIONAL_HEADERS : headers.c_str(),
                                   headers.empty() ? 0 : (DWORD)-1L, payload, (DWORD)body.size(), (DWORD)body.size(), 0);
    if (sent && WinHttpReceiveResponse(request, nullptr)) {
      DWORD status = 0, size = sizeof status;
      WinHttpQueryHeaders(request, WINHTTP_QUERY_STATUS_CODE | WINHTTP_QUERY_FLAG_NUMBER, WINHTTP_HEADER_NAME_BY_INDEX,
                          &status, &size, WINHTTP_NO_HEADER_INDEX);
      fetched.status = status;
      fetched.reason = pudu_query_text(request, WINHTTP_QUERY_STATUS_TEXT);
      fetched.headers = pudu_kept_headers(pudu_query_text(request, WINHTTP_QUERY_RAW_HEADERS_CRLF));
      char chunk[65536];
      DWORD read = 0;
      bool complete = true;
      for (;;) {
        if (!WinHttpReadData(request, chunk, sizeof chunk, &read)) { complete = false; break; }
        if (read == 0) break;
        fetched.body.append(chunk, read);
      }
      fetched.ok = complete && status >= 100 && status <= 999;
    }
  }
  if (request != nullptr) WinHttpCloseHandle(request);
  if (connection != nullptr) WinHttpCloseHandle(connection);
  if (session != nullptr) WinHttpCloseHandle(session);
}

void pudu_answer_fetched(PuduPending &pending, const PuduFetched &fetched) {
  ICoreWebView2WebResourceResponse *response = nullptr;
  HRESULT created = E_FAIL;
  if (fetched.ok) {
    IStream *stream = SHCreateMemStream(reinterpret_cast<const BYTE *>(fetched.body.data()), (UINT)fetched.body.size());
    if (stream != nullptr) {
      created = pending.environment->CreateWebResourceResponse(stream, (int)fetched.status, fetched.reason.c_str(),
                                                               fetched.headers.c_str(), &response);
      stream->Release();
    }
  }
  if (FAILED(created) || response == nullptr) {
    if (response != nullptr) response->Release();
    response = nullptr;
    pending.environment->CreateWebResourceResponse(nullptr, 502, L"Cookieless request failed", L"", &response);
  }
  if (response != nullptr) {
    pending.args->put_Response(response);
    response->Release();
  }
  pudu_finish_request(pending);
}

}  // namespace

bool pudu_fetch_cookieless(PuduView *view, ICoreWebView2WebResourceRequest *request,
                           ICoreWebView2WebResourceRequestedEventArgs *args) {
  LPWSTR raw = nullptr, verb = nullptr;
  request->get_Uri(&raw);
  request->get_Method(&verb);
  std::wstring uri = raw == nullptr ? L"" : raw;
  std::wstring method = verb == nullptr || *verb == 0 ? L"GET" : verb;
  CoTaskMemFree(raw);
  CoTaskMemFree(verb);
  ICoreWebView2Deferral *deferral = nullptr;
  if (view->environment == nullptr || FAILED(args->GetDeferral(&deferral)) || deferral == nullptr) return false;
  std::string body;
  IStream *content = nullptr;
  if (SUCCEEDED(request->get_Content(&content)) && content != nullptr) {
    char chunk[65536];
    ULONG read = 0;
    while (SUCCEEDED(content->Read(chunk, sizeof chunk, &read)) && read > 0) body.append(chunk, read);
    content->Release();
  }
  std::wstring headers;
  ICoreWebView2HttpRequestHeaders *sent = nullptr;
  ICoreWebView2HttpHeadersCollectionIterator *iterator = nullptr;
  if (SUCCEEDED(request->get_Headers(&sent)) && sent != nullptr && SUCCEEDED(sent->GetIterator(&iterator))) {
    BOOL present = FALSE;
    while (SUCCEEDED(iterator->get_HasCurrentHeader(&present)) && present) {
      LPWSTR name = nullptr, value = nullptr;
      if (SUCCEEDED(iterator->GetCurrentHeader(&name, &value)) && name != nullptr && !pudu_dropped_header(name))
        headers += std::wstring(name) + L": " + (value == nullptr ? L"" : value) + L"\r\n";
      CoTaskMemFree(name);
      CoTaskMemFree(value);
      BOOL more = FALSE;
      iterator->MoveNext(&more);
    }
    iterator->Release();
  }
  if (sent != nullptr) sent->Release();
  PuduPending pending;
  pending.view = view->id;
  pending.lifetime = view->lifetime;
  pending.environment = view->environment;
  pending.environment->AddRef();
  args->AddRef();
  pending.args = args;
  pending.deferral = deferral;
  PuduHost &host = pudu_host();
  int64_t id = host.nextRequest++;
  host.fetching[id] = std::move(pending);
  std::wstring agent = pudu_wide(view->agent);
  DWORD thread = host.thread;
  std::thread([id, uri, method, headers, body, agent, thread]() {
    PuduFetched fetched;
    fetched.id = id;
    pudu_send_cookieless(fetched, uri, method, headers, body, agent);
    {
      std::lock_guard<std::mutex> guard(pudu_fetched_lock);
      pudu_fetched.push_back(std::move(fetched));
    }
    PostThreadMessageW(thread, WM_APP, 0, 0);
  }).detach();
  return true;
}

void pudu_settle_cookieless() {
  std::vector<PuduFetched> ready;
  {
    std::lock_guard<std::mutex> guard(pudu_fetched_lock);
    ready.swap(pudu_fetched);
  }
  auto &fetching = pudu_host().fetching;
  for (const PuduFetched &fetched : ready) {
    auto entry = fetching.find(fetched.id);
    if (entry == fetching.end()) continue;
    PuduPending pending = std::move(entry->second);
    fetching.erase(entry);
    pudu_answer_fetched(pending, fetched);
  }
}
