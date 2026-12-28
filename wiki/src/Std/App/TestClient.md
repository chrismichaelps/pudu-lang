---
type: module
path: "@root/lib/Std/App/TestClient.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, testing, http]
aliases: [Std App TestClient]
---
# Std App TestClient
## Purpose
A browser for tests: it calls an application in process, with every step a connection would meet and no port, and keeps the cookies a browser would keep.
## Interface
`over(app)` and `ofServer(server)` — a client with no cookies. `running(app, action)` — starts the application's stages, runs `action` with a client, and stops the stages whatever the action answered.

`Call` — a request built with `get`, `post`, `put`, `patch`, `delete` or `on`, then given headers, a bearer token, a body as bytes, text, JSON, a form, or a multipart upload of fields and files through `Carrying`.

`Calling` — `call` makes one request and reads its answer whole; `follow` also takes redirects up to ten; `watch` hands the body over while it is written; `converse` opens a WebSocket; `cookie` reads a cookie the client would send; `fresh` gives another browser; `sending` adds a header to every request; `from` sets the caller's address; `waiting` sets how long a streamed body may run.

`Reading` — `header`, `text`, `json` and `events` read an `Answer`.

`Answer` — the status, headers, body, and `ended`, which says whether the body is whole and why it is not.
## Governance and algorithm
**A request meets the same steps a connection would.** The client calls the application's answering function, so the same middleware, limits and failure answers apply as on a port. A test that passes here passes through the same path a deployed request takes.

**A browser's own headers are sent unless the request sets them.** The client sends `Host` and `Sec-Fetch-Site: same-origin`, as a page of the application would. A request may name either itself, which is how a test makes a cross-site request.

**Cookies are kept as a browser keeps them.** Each answer's `Set-Cookie` lines update a jar. A cookie is sent to the paths it covers, the closest path first, and a cookie whose time has passed is dropped. The client's origin is `https`, so a cookie marked `Secure` comes back.

**Redirects stay inside the application.** `follow` takes a redirect only when it leads to the application's own origin, and a redirect that is not kept on its method drops the body and the content type. This keeps a test from leaving the application and reaching another host.

**Bodies are limited by the route, not the test.** A body longer than the route's receiving limit is answered with the status a connection would give, so the limit a test sees is the limit a deployed route has.

**A streamed body is checked against its stated length.** A body that writes more than its `Content-Length` is refused, and one that ends shorter is reported as short. A stream is cut when the test's `watch` function says to stop, or when the waiting time is over.

**Running starts and stops the stages.** `running` is the only function that starts stages, and it stops them after the action even when the action fails. A stage that fails to start or stop is returned as the application's error, with the stage's name.

**Forms and uploads are framed as a browser frames them.** A form is URL-encoded. An upload is multipart with a fixed boundary, and names that carry quotes or line breaks are escaped the way a browser escapes them.

**A fresh client shares nothing.** `fresh` gives a client with an empty jar and its own lock, so two browsers in one test do not share sessions.
## Grill Log
- **Q:** Call the application's handler directly, skipping its steps? **A:** No; the answering function of the server, with its steps. _Rationale:_ a test that skips the steps tests a different program from the one that runs. _Rejected:_ calling the route table directly.
- **Q:** Start the application's stages for every client? **A:** No; only `running` starts them. _Rationale:_ a client over a stopped application is useful for checking routes without a database. _Rejected:_ automatic start.
- **Q:** Follow redirects to other hosts? **A:** No; only within the application. _Rationale:_ a test that reaches an outside host is no longer a test of the application. _Rejected:_ following any redirect.
- **Q:** Share cookies between clients? **A:** No; `fresh` gives a new jar. _Rationale:_ two browsers are two sessions, and a test of sign-in across them needs them separate. _Rejected:_ a shared jar.
## Referenced by
[[src/Std/_MOC]] · [[Std App]] · [[Std App TestClient Jar]] · [[Std App TestClient Line]] · [[Std Http Server Route]] · [[Std Http Server Talk]]
