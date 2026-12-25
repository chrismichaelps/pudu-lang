---
type: module
path: "@root/website/src/Function.pudu"
fidelity: Active
tags: [website, pudu, lambda, serverless]
aliases: [website Function]
---
# Website Function

Loads the compact generated search catalogue and public package search document once and serves `Web.Dynamic` through
`Std.Http.Server.Lambda`. It translates supported invocation event shapes into one request target
and returns status, headers, and body in the platform response envelope.
Vercel's provided runtime wraps its HTTP request as JSON text in the outer invocation's `body` field;
the reader unwraps that documented platform envelope before applying the ordinary path rules.

Resolved Grill Log: the serverless graph contains only dynamic search and not-found handling; its
package loader reads the compact project index without requiring release trees. Static
documentation is already emitted to the edge. Search ranking, result HTML, and response policy remain
shared with the local server and tests, while omitting unrelated page and asset modules from startup.

## Startup and the playground

`main` loads the serving settings through `Config.loadServing`, which returns the settings and an
optional reason the playground is off. The compact search index is read from
`website/data/search-index.pudu-data`, the playground examples from their configured path, and the package
snapshot through `Packages.loadCompact`. Each failure is `couldNotStart`: the reason is written, sent to
the platform's runtime when `Lambda.fromEnvironment` finds one, and the process returns `1`.

The playground runs programs in this function only when the runner is local and the isolation is
`Config.ISOLATION_CONFINED`. Any other combination logs a warning and serves the playground switched
off with `Config.switchedOff()`.

## Invocation shapes

`requestOf` builds the route request from the invocation. Vercel's runtime wraps the HTTP request as JSON
text in `body` when the event is marked `Action: Invoke`; a gateway event carries it in place. The method
is read from `method`, `httpMethod`, or `requestContext.http.method`, defaulting to `GET`. The body is
decoded from base64 when the event says so, and kept as binary when it is not text. `pathIn` reads the
target from `rawPath`, `path`, or `url`, and appends `rawQueryString` when the target has no query.
`headersIn` lower-cases the names and joins a repeated header with `, `.

`answered` writes the response envelope: `statusCode`, `headers` as an object, `body`, and
`isBase64Encoded: false`. Headers are carried so content type, caching, and the canonical address reach
the reader.

## Live packages (#367)

The function builds its `Web.Dynamic` with `LivePackages.over(LiveSource.fromEnvironment())`, which
reads `GITHUB_TOKEN` when the platform sets it. Nothing is fetched at start: GitHub is asked lazily by
the first package request and remembered per instance ([[website Service LiveSource]]).

Resolved Grill Log: start-up must not depend on GitHub; a cold start that cannot reach it still
serves the compact snapshot.

## Application and logging

Builds [[website Edge]] once per cold start, assembles [[website App Dynamic]] over it, and answers every
invocation through it. Startup warnings and a stopped invocation loop are log events; the Vercel build
sets `PUDU_SITE_LOG_FORMAT=json` so the platform's log search reads them.

## Grill Log

- **Q:** Must startup succeed when GitHub cannot be reached? **A:** Yes; nothing is fetched at start, and a cold start that cannot reach GitHub still serves the compact snapshot.
- **Q:** Does the serverless graph include the static page modules? **A:** No; it contains only dynamic search and not-found handling, since static documentation is already emitted to the edge.

## Referenced by

[[website Site]]
