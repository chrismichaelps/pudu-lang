---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_webview_win_cookieless.cpp"
fidelity: Active
aliases: [Pudu Webview Windows Cookieless]
tags: [module, runtime, desktop, windows, policy, network]
---
# Pudu Webview Windows Cookieless

## Purpose and interface

Own the cookieless send path for requests that a `block-cookies` rule matches on WebView2. The
unit takes the request's deferral, sends the exchange from a worker thread through WinHTTP, and
answers the page from the UI thread. Private interfaces expose `pudu_fetch_cookieless` to
[[Pudu Webview Windows Request]] and `pudu_settle_cookieless` to the host's pump loop, and
[[Pudu Webview Windows Adapter]] finishes the in-flight exchanges when a view closes.

## Semantics

A request that a `block-cookies` rule matches is not released to the WebView2 network stack.
The stack attaches cookies after the request event and stores every `Set-Cookie` it receives, so
the rule cannot prevent either effect by editing the request. The unit instead sends the exchange
itself.

`pudu_fetch_cookieless` takes the request's deferral first. It copies the method, the URI, the
headers and the body. The headers it drops are `Cookie`, `Cookie2`, `Set-Cookie`, the framing
headers and `Host`. The exchange runs on a worker thread through WinHTTP with cookies and
redirects disabled. A redirect is returned to the page as the answer, and the page follows it
through the same policy, so no redirect is followed inside this unit. Decompression is enabled
where the SDK offers the option, and only then is `Content-Encoding` dropped from the answer, so
the page never receives a body labelled with an encoding it no longer has.

`pudu_settle_cookieless` runs on the UI thread from the host's pump loop. The worker posts a
thread message that wakes the pump. Each finished exchange is answered with
`CreateWebResourceResponse`: the status, the reason, the headers without `Set-Cookie`, and the
body. The response headers are not passed through as raw lines. They are rebuilt from name/value
pairs that pass validation: a name must be made of HTTP token characters, a value loses its
surrounding blanks and may not contain a line break or NUL, and folded continuation lines are
dropped. Outgoing headers from the page pass the same validation before they are sent.

An answer longer than `PUDU_COOKIELESS_BODY_LIMIT` (32 MiB) fails the exchange. When the exchange
failed, the answer is a 502. Each exchange has resolve (10 s), connect (15 s), send (30 s) and
receive (30 s) limits.

Closing a view finishes its in-flight cookieless requests together with the other pending
requests of that view.

## Invariants and negative logic

- The unit never touches the WebView2 cookie store, in either direction.
- The unit never follows redirects itself. A redirect is always answered to the page.
- The unit never calls WebView2 off the UI thread. The worker only performs WinHTTP calls and posts
  a message.
- A `Set-Cookie` header never reaches the page through this path.
- A `Cookie` header from the page is never sent by this path.
- Cookie handling in the WinHTTP session is disabled. The unit does not rely on a shared cookie
  jar.
- Response headers are rebuilt from validated name/value pairs. No padded or folded spelling carries
  `Set-Cookie` past the drop list.
- Outgoing headers pass the same name and value validation before they are sent.
- An answer longer than 32 MiB fails the exchange with 502.
- Every exchange is bounded by resolve, connect, send and receive limits.
- The network effect of a live exchange against a real site is not proved by this page. Only the
  header rules and the thread rules are stated here.

## Grill Log

- **Q:** Remove the `Cookie` header in the request event? **A:** No. The header is attached later by
  the network stack, so removing it changed nothing, and the policy gate saw the cookie arrive.
  _Rejected:_ header edits.
- **Q:** Block the UI thread on the exchange? **A:** No. The deferral lets the page keep running,
  and the worker posts a thread message that wakes the pump. _Rejected:_ a synchronous WinHTTP call
  in the event.
- **Q:** Pass response header lines through after checking the name? **A:** No: a padded name or a
  folded line would compare unequal to `Set-Cookie` and still reach the response; the block is
  rebuilt from pairs that pass token and value validation. _Rejected:_ raw line pass-through.

## Dependencies and consumers

Uses [[Pudu Webview Windows Host]] for the UI thread and the pump, and [[Pudu Webview Records]]
for the framing of the answers. Called by [[Pudu Webview Windows Request]], finished by
[[Pudu Webview Windows Adapter]] when a view closes, and registered in [[Pudu Cabal Manifest]]
under `os(windows) && flag(webview2)`, with `winhttp` among the extra libraries.

## Referenced by

[[src/cbits/_MOC]] · [[Pudu Webview Windows Request]] · [[Pudu Webview Windows Adapter]]
