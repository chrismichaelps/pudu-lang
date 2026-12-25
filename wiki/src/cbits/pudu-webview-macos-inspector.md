---
type: module
path: "@root/cbits/pudu_webview_macos_inspector.m"
fidelity: Active
tags: [module, runtime, desktop, webview, macos]
aliases: [Pudu Webview macOS Inspector]
---

# Pudu Webview macOS Inspector

## Purpose and interface

The page inspector of a macOS view: opening, closing and toggling it on request, answering its state,
and reporting when a person opens or closes it. The two entry points are:

```c
int32_t pudu_webview_inspect(PuduWebHost *host, PuduWebView *view, NSString *verb);
void pudu_webview_watch_inspectors(void);
```

`pudu_webview_inspect` is called by [[Pudu Webview macOS Window]] for every `devtools-` verb.
`pudu_webview_watch_inspectors` is called by [[Pudu Webview macOS View]] when a view with developer
tools is realized.

## Semantics

- `devtools-open` shows the inspector, `devtools-close` closes it, and `devtools-toggle` shows it when
  it is hidden and closes it when it is shown. `devtools-state` changes nothing. Any other `devtools-`
  verb closes the inspector, since it is not an open, toggle or state request.
- A view not configured with developer tools refuses every verb with `PUDU_WEBVIEW_UNSUPPORTED` and the
  message that developer tools are disabled for it.
- The inspector is read through the WebView's private inspector object: its visibility by `isVisible`,
  and its show and close by the selector of the same name. When that object or selector is missing, a
  request to open or close refuses with `PUDU_WEBVIEW_UNSUPPORTED` and the message that the inspector
  cannot be opened programmatically.
- A request that is applied records `devtools <view> open|closed` as an event, with the state the request
  leaves, not the state the platform has reached. A refused request records nothing.
- After an open request the view allows 20 looks, at half a second each, for the inspector to become
  visible. A look that finds it still hidden inside that allowance records nothing. When the allowance
  ends, a hidden inspector is recorded as closed.
- The inspectors are looked at twice a second, on one timer for the process. The timer runs only while
  a view with developer tools has its web view, and it stops itself when no such view remains. Its
  tolerance is a quarter second, so the platform may coalesce the wake-ups.
- A look records a change only when the inspector's visibility differs from the state last recorded
  for the view. A person who opens or closes the inspector is therefore reported within about half a
  second, which the platform does not otherwise report.

## Grill Log

- **Q:** Why look at the inspector on a timer rather than wait for an event? **A:** The platform reports
  no open or close made by the person, so the inspector's own visibility is the only signal. The timer
  runs only while a view allows developer tools, so a program without them does no polling.
- **Q:** Why keep an allowance after an open request? **A:** Showing the inspector is not immediately
  reflected in its visibility. Without the allowance the state would be recorded as closed straight
  after the request that opened it.
- **Q:** Why one timer for every view? **A:** The inspectors are looked at from one place, and the timer
  stops when no view allows them, so each view does not keep its own.

## Dependencies and consumers

Uses [[Pudu Webview macOS Host]]; dispatched from [[Pudu Webview macOS Window]] and started from
[[Pudu Webview macOS View]].

## Referenced by

[[src/cbits/_MOC]]
