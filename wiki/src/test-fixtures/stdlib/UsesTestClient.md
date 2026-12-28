---
type: module
path: "@root/test-fixtures/stdlib/UsesTestClient.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, testing, http, websocket]
aliases: [Uses Test Client]
---

# Uses Test Client

## Purpose and interface

Executable fixture for [[Std App TestClient]], with [[Std App TestClient Jar]] for cookies and [[Std App TestClient Line]] for WebSockets. Its exported `main` returns the number of held assertions.

The fixture defines a small application of routes and a stamping step, and runs six groups of checks through the client. The request group checks path and query parameters, JSON and form bodies, method and body echo, a route that fails, a header with line breaks, a `405`, a `400` for a path without a slash, the `413` for a body over the route's limit, and the refusal of a cross-site request. The cookie group checks cookies set with paths, expiry and `Secure`, and that a fresh client shares none. The redirect group checks that a redirect within the application is followed with its method kept and that one out of the application is not. The body group checks a streamed body, a body cut by its source, server-sent events with `watch`, a timed wait, and multipart uploads. The talk group checks a WebSocket conversation in both directions and a refused origin. The whole-application group checks a session through the test client, forwarded addresses with trusted proxies, and the configuration refusals for a bad proxy list and a bad proxy header.

## Grill Log

- **Q:** Should the test client skip the application's steps? **A:** No. The fixture reaches the application through its steps, so the refusals and limits it checks are the ones a connection would meet.
- **Q:** Should a redirect to another host be followed? **A:** No. The fixture asserts that the redirect to an outside address is returned as the answer.
- **Q:** Should the WebSocket check wait for a reply? **A:** Only up to the grace the client gives. The fixture asserts the messages it expects in order.

## Referenced by

[[Std App TestClient]] · [[Std App TestClient Jar]] · [[Std App TestClient Line]] · [[Std App]]
