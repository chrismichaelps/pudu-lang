---
type: module
path: "@root/cbits/pudu_webview_win_inspector.cpp"
fidelity: Active
tags: [module, runtime, desktop, webview, windows]
aliases: [Pudu Webview Windows Inspector]
---

# Pudu Webview Windows Inspector

## Purpose and interface

The page inspector of a Windows view. WebView2 opens the inspector as a window of the browser process and
says nothing about it afterwards, so that window is found, matched to a view, watched and closed here.
The two entry points are:

```cpp
int32_t pudu_inspect(PuduView *view, const std::string &verb);
void pudu_watch_inspectors();
```

`pudu_inspect` is called by [[Pudu Webview Windows View]] for every `devtools-` verb.
`pudu_watch_inspectors` is called by the same unit when a view's settings enable developer tools.
The view record keeps the state this unit reads and writes; see [[Pudu Webview Windows Host]].

## Semantics

- `devtools-open` opens the inspector through the WebView2 call that opens it. `devtools-toggle` opens it
  when it is closed and closes it when it is open. `devtools-state` changes nothing. Any other
  `devtools-` verb closes the inspector.
- Closing posts the window's close message to the inspector window the view holds. WebView2 offers no call
  to close an opened inspector, so the window is asked to close, as a person would ask.
- A view not configured with developer tools refuses every verb with `PUDU_WEBVIEW_UNSUPPORTED` and the
  message that developer tools are disabled for it. A failed open refuses with `PUDU_WEBVIEW_PLATFORM` and
  the message that the inspector could not be opened.
- A request that is applied records `devtools <view> open|closed` as an event, with the state the request
  leaves, as the macOS adapter does. A refused request records nothing.
- An inspector window is one that is visible, has a title beginning `DevTools`, and belongs to a browser
  process. Every look enumerates the top-level windows and holds the ones that match.
- A window is matched to a view only among views with developer tools enabled, no inspector held, and the
  same browser process as the window. Three rules then apply in order: the first view that asked for an
  inspector and is still within its allowance; the first view whose page the title names, with the page's
  scheme left out; and the only candidate, when there is exactly one. A window that matches none stays
  unassigned.
- A view keeps the window it holds while that window exists. When the window is gone the view forgets it.
- After an open request a view allows 20 looks, at half a second each, for its inspector window to appear.
  A look that finds no window inside that allowance records nothing, and when the allowance ends a view with
  no window is recorded as closed.
- The looks run on one timer, every 500 milliseconds, started when a view with developer tools has its
  controller set up. The timer runs only while some view has developer tools, and it stops itself when
  none does.
- Each look records a change only when a view's inspector state differs from the state last recorded, so a
  person who opens or closes the inspector is reported within about half a second.

## Grill Log

- **Q:** Why find the inspector window by its title? **A:** The platform says nothing about the window it
  opens, so the window is found among the visible top-level windows of the browser process by its title.
  _Rejected:_ waiting for a platform event, since none is delivered for the inspector's own windows.
- **Q:** Why match windows to views in three steps? **A:** Views in one browser process share the process,
  so the window must be given to the view that asked for it. The page name separates views that did not
  ask, and a single remaining candidate needs no other evidence.
- **Q:** Why close the window with its close message? **A:** WebView2 offers no call to close an opened
  inspector. Earlier builds answered the close request as unsupported for that reason; the window is now
  found, so asking it to close is possible.
- **Q:** Why poll instead of waiting for a window event? **A:** The window is not a window of this program,
  so no message reaches it. The timer runs only while a view allows developer tools.

## Dependencies and consumers

Uses [[Pudu Webview Windows Host]]; dispatched from [[Pudu Webview Windows View]].

## Referenced by

[[src/cbits/_MOC]]
