---
type: module
path: "@root/lib/Std/Http/Server/Route.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, routing]
aliases: [Std Http Server Route]
---
# Std Http Server Route
## Purpose
Decide which handler answers a request, and give that handler what routing produced.
## Interface
The routed request, the handler and middleware shapes, route constructors for each method, a router
built from a list of them with a fallback, direct dispatch, and access to a captured parameter, a
query parameter, a header, and the body — as text through `body` and as exact bytes through
`bodyBytes`. `formOf` reads a multipart form from those bytes, so a binary file part is not lost to a
text conversion. `dispatching(target: &Router) -> Handler` arranges the routes once and returns the
handler that answers from that arrangement; `dispatch` answers one request through the same
arrangement.
## Governance and algorithm
A route made with `receiving(most)` is one whose handler reads its body while it arrives, with at most `most` bytes.
The `Request` carries that reader in `arriving`, and the body is then empty. `receivers(router)` gives the lookup the
server makes before a body arrives: for a method and a path it answers the limit of the route that would take the
request, or nothing when the body is read first. A router with no receiving route answers nothing. `addressOf(request)`
gives the peer address without its port, which is what counts and remembers clients, since each connection opens from
a new port.

Routing needs no connection, so everything here is a value in and a value out and a program checks
its routes by calling them. Routes are tried in the order they are written, first match wins, and a
path that exists for another method is answered as a wrong method rather than as a missing path —
to a client those are different things. A trailing separator names the same place. The query is read
once and the path the router matches against has it removed, so no handler parses a target again.

The routes are arranged as a tree keyed by the pieces of their patterns. A branch holds the literal
pieces that may follow it, the branch after a `:name`, the routes that end there, and the routes whose
`*rest` begins there. A request reads only the pieces of its own path. The walk keeps every branch the
path can be in, so a literal piece and a capture at the same place are both followed. Among the routes
found, the one written first with the request's method answers; a path found only under another method
is a wrong method.
A pattern with no capture and no `*rest` piece is written out in full. When the routes are arranged, the
path it names, with its leading separator, is looked up once and mapped to every route that takes that
path, including routes whose patterns hold a capture or a `*rest`. A request for such a path is answered
from that map without taking the path apart. A route that holds a capture still takes the path apart to
fill its parameters. A path with an extra separator is not a key of the map, so it goes through the tree
as before. Measured on two routes, a written-out path went from 23 to 14 µs per request and a path with a
capture from 29 to 32 µs.
A `HEAD` request with no route written for `HEAD` is answered by the route for `GET` on the same path, and
the server leaves the body out of what it sends. A path that matches only other methods answers 405
with an `Allow` header listing the methods the path does answer, with `HEAD` after `GET` when a `GET`
route is among them.

`through(steps)` puts steps around one `Route`, or around every route of a `Router`. The first step of the
list is the outermost. A second call wraps what the first one made, so the steps of an outer group run
before those of a group inside it. The handler is wrapped when `through` is called, so a request pays
only for the calls to the steps. A step runs after routing: it sees the captured parameters, and it does
not run for a path or method the group does not answer. The fallback of a router is left as it is.
`stepped(steps, handler)` is the one place a chain is built; [[Std Http Server]] builds its own with it.

## Grill Log
- **Q:** Let the most specific pattern win? **A:** No. _Rationale:_ source order is visible on the
  page and needs no comparison between patterns. _Rejected:_ scoring specificity.
- **Q:** Give handlers the connection? **A:** No. _Rationale:_ a handler that cannot reach a socket
  can be checked without binding a port. _Rejected:_ passing the connection through the request.
- **Q:** Hand a `:name` capture over with its escapes? **A:** No. _Rationale:_ handlers wanted the
  name, `Ana Paz`, and had to decode it themselves, without reading `+` as a space. The
  capture reads through `Url.decodeSegment`. A `*rest` capture stays as written, so an escaped
  slash cannot become a `..` the router never matched.
- **Q:** Does a literal piece now win over a `:name` written earlier? **A:** No. _Rationale:_ the order
  written still decides; the tree only finds which routes match.
- **Q:** Why keep `dispatch`? **A:** A program checks its routes by calling it once. A server uses
  `dispatching` so the tree is built once.
- 2026-12-25 **Q:** Answer `HEAD` with 405 when only `GET` is written? **A:** No; the `GET` route answers
  it. _Rationale:_ a client asking for the head of a resource it may get should learn its length without
  a second route to write. _Rejected:_ a `HEAD` route registered beside every `GET`.
- 2026-12-25 **Q:** Name no methods in a 405? **A:** No; the 405 carries `Allow`. _Rationale:_ a
  refusal that names nothing leaves the client to guess which request would work.

- 2026-12-25 **Q:** Why look up a written-out path once, at arrangement? **A:** Its key is known before any
  request arrives, so the routes for it are found once and a request costs one map lookup in place of a
  walk of the tree. Measured on two routes: 23 to 14 µs.
- 2026-12-25 **Q:** Why does that lookup hold every route that takes the path, including captures and
  `*rest` patterns? **A:** The method choice and the 405 `Allow` header depend on the whole set of routes
  that match, in the order written. A map holding only literal routes would answer a path a capture route
  also takes with a 404, or with the wrong route.
- 2026-12-25 **Q:** Why does a path with an extra slash still go through the tree? **A:** The map is keyed
  by the exact written path, so a spelling with an extra separator is not in it. Sending it through the
  tree gives it the same routes as before, without a key for every spelling.
- 2026-12-27 **Q:** Add one step for each call, as `Server.using` does? **A:** No; `through` takes the list.
  _Rationale:_ a route holds one handler, so a call wraps what is there and a later call is outside an
  earlier one. That is right for a group inside a group and backwards for a list written one call at a
  time. A list reads in the order it runs. _Rejected:_ a list of steps kept on `Route`, which
  breaks every route written as a record.
- 2026-12-27 **Q:** Run a group's steps for a path under its prefix that no route answers? **A:** No.
  _Rationale:_ a router joined to another has no prefix of its own, and the answer for an unknown path
  belongs to the whole program. _Rejected:_ matching a prefix before the routes.

- **Q:** Read the body of every request before routing it? **A:** No, for a route made with `receiving`. _Rationale:_
  the steps around such a route see the request before its body arrives, so they can refuse it without reading the
  rest. The handler reads the body through `Std.Http.Server.Upload`. _Rejected:_ a single body limit for all routes.
- **Q:** Count clients by their full peer address? **A:** No. _Rationale:_ every connection from one client opens from
  a new port, so counting by the full address gives each connection its own count. `addressOf` removes the port.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Reply]] · [[Std Http Server Arrival]] · [[Std Http Server Upload]] · [[Std Http]]
