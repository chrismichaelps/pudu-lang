---
type: module
path: "@root/website/src/Web/Playground.pudu"
fidelity: Active
tags: [website, playground, routing]
aliases: [website Web Playground]
---
# Website Playground Routes

Serves `/playground`, examples, shared programs, the no-script form post, `POST /api/playground/run`, and `POST /api/playground/assist`. The JSON APIs require `application/json`; the form post requires same-origin provenance. Every answer about one reader's program is `no-store` and `noindex`.

A run carries an optional `arguments` string, at most 1000 characters, beside `source` and `action`. The form post reads it from the `arguments` field. A shared link carries it as the `arguments` query parameter, truncated to the same bound, and the page opens with it filled in.

Resolved Grill Log: the site's server and the serverless function differ only in the reader rule, the gates, and the missing-page answer, which `Serving` carries.

## Commands through the mediator

`Serving` carries the application's mediator and kinds instead of gates. A run and a question are the
[[website App Playground]] commands, whose admission behaviors decide whether the reader waits; the
routes keep their status codes, `retry-after`, and `no-store`. A failure of the site itself is answered
as the playground being unavailable.

## Grill Log

- **Q:** What differs between the site's server and the serverless function? **A:** Only the reader rule, the gates, and the missing-page answer, which Serving carries.
- **Q:** Are answers about a reader's program cached? **A:** No; every such answer is no-store and noindex.

## Referenced by

[[website Site]]
