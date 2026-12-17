---
type: module
path: "@root/test-fixtures/stdlib/UsesAppContractsAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, http, contracts]
aliases: [Uses App Contracts All]
grammar: "[[grammar/pudu]]"
---

# Uses App Contracts All

## Purpose and interface

Executable fixture for the application contract modules: `Std.App.Problem`, `Std.App.Page`, and `Std.App.Idempotency`. The function `problems` checks status phrases, typed problems, extensions, responses, validation reports turned into 422 responses with per-field messages, malformed bodies, and the uniform step. The function `pages` checks cursor encoding and paging limits and links. The function `idempotency` checks the keyed decisions (proceed, pending, mismatched, replay, full) and the guarded step that runs a handler once per key. `main` combines the three totals into one number.

## Grill Log

- **Q:** Why does the uniform step rewrite plain failures and leave other responses alone? **A:** The file checks two cases: a plain 404 body is replaced with a problem document carrying the request path, and a response already in the problem form is returned unchanged. Rewriting only the plain failures keeps a response that already names its problem from being changed.

## Referenced by

[[00-INDEX]]
