---
type: module
path: "@root/lib/Std/Http/Server.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, server]
aliases: [Std Http Server]
---
# Std Http Server
## Request containment disposal

Each contained request joins its private task, forgets the completed registration, copies the
response out of its holder and disposes that cell before returning either success or a 500.
Startup failure disposes the empty holder too. Applications need no cleanup wiring.
Resolved Grill Log: copy the answer before retiring its cell; preserve handler failure reporting
and repeatable joins for public task handles. Cleanup does not interrupt a handler that never ends.

Local sequential containment measurements include application dependency linking and fresh request
payloads. [[App Retention Probe]] retains the workload; it checks response identity and accepts
`PUDU_RETENTION_COUNT` after `pudu build bench/app/Retention.pudu`. Peak resident bytes were:

| Requests | Before disposal | After disposal |
| --- | ---: | ---: |
| 1000 | 161366016 | 138199040 |
| 10000 | 422445056 | 138231808 |
| 100000 | 1750728704 | 137527296 |

Repeating 100000 requests reached 138149888 bytes; the repository probe with exact response-body
assertions reached 138264576. These are local retention measurements, without
transport or concurrent production traffic; they establish neither capacity nor a global memory bound.

## Delivery moved to Deliver

Writing an answer, including its framing and a body written while it is sent, is
[[Std Http Server Deliver]]. This module hands it the answer, the request's terms and the connection.
Answers written while sent are made by [[Std Http Server Flow]], and WebSocket conversations by
[[Std Http Server Talk]].

## Request arrival moved to Arrival and Intake

Reading a request's head and framing is [[Std Http Server Arrival]], and reading its body while it arrives is
[[Std Http Server Intake]]. `answering` gives the handler the server's chain, with a step that failed answered like a
handler that did. The server asks [[Std Http Server Route]] for `receivers`, the limits of routes that read their own
bodies, so a `receiving` route is handed its request before the body arrives. A connection whose body was not read to
its end carries no further request, and it lingers briefly so that an answer already sent is not discarded.

## Failed handler log line

A handler that fails is still answered 500. The line written to the error stream beside its request
starts with the failure's message. When the run knows where the failure happened, the next lines carry
that position and the calls it passed through. The containment reads [[Std Concurrent]] `attemptTraced`
for this, so a native build writes the message alone.

## Purpose
Read requests off connections, answer them, and stop when asked.
## Interface
A server over a router, the chain of steps wrapped around its handlers, the limits a request may
not exceed, starting and stopping a listener, serving one connection or accepting until a bound is
reached, and a step that reports every request once its answer is known. Routing is
[[Std Http Server Route]] and the answers themselves are [[Std Http Server Reply]].
## Governance and algorithm
The head and body limits are not tuning: without them a client that opens a connection and never
sends the blank line ending the head makes the server hold everything it did send, and enough such
clients are the whole of the attack. Each open connection is served by a worker thread of its own, so one slow
request does not hold up every other client, and a quiet connection holds only that thread. Every response states its own length, so a client
knows where the body ends without waiting for the connection to close to tell it. A malformed
message is answered rather than raised — a server told nonsense is working correctly when it says
so — while a listener that failed stays a `ServerError`. Closing the listener is what ends the
accept loop, because accepting does not answer until a connection arrives; the flag says the
failure was asked for.

A head that is not UTF-8 is answered 400 and the connection closed. A body that is UTF-8 arrives as
the request's text body; any other body arrives as its exact bytes in `binaryBody` with the text body
empty, so a binary upload reaches the handler intact rather than as empty text it could not tell apart
from a request that sent nothing. Framing comes from [[Std Http Safe]]: a request stating its length two
ways, or a transfer coding other than `chunked` is answered 501, and a declared length above the limit is refused before
any body byte is read. A chunked body is read by [[Std Http Server Intake]], so its bytes are consumed before the
next request is read and none is left on a kept-alive connection to be parsed as the next request.
## Grill Log
- **Q:** Rebuild the chain of steps per request? **A:** No. _Rationale:_ it is the same for every
  request, and rebuilding would put the server's whole configuration in its hot path. _Rejected:_
  unlimited request buffering; socket access in handlers.
- **Q:** Close the connection after each request? **A:** No. _Rationale:_ opening one costs a round
  trip and a client fetching a page makes many requests. _Rejected:_ ignoring the header that asks
  for it to close.
- 2026-12-25 **Q:** Start every worker up front, or grow the thread count with demand? **A:** Start
  `workers` threads and grow toward `connections` as connections arrive. _Rationale:_ each kept
  connection holds a thread while it waits, so a fixed pool of 16 let 16 quiet clients hold the next
  client for the whole read deadline (29,987 ms measured, 2 ms after). _Rejected:_ a larger
  fixed pool, which spends threads whether or not clients are present.
- 2026-12-25 **Q:** Give a quiet connection the full read deadline while the server is full? **A:** No.
  The idle wait shrinks as open connections approach the bound, to a floor of one second. _Rationale:_
  a full server frees its threads from clients asking nothing, and the floor keeps a connection from
  being dropped before a slow client's next request can arrive.
- 2026-12-25 **Q:** Discard bytes that arrive after a request? **A:** No. They begin the next request.
  _Rationale:_ a client may pipeline requests, and dropping those bytes loses a request or
  desynchronizes the stream. _Rejected:_ reading one request per write.
- 2026-12-25 **Q:** End the accept loop at the first refused accept? **A:** No. A refusal lowers the
  open bound to the current count, waits 50 ms and retries; 200 refusals in a row end the loop.
  _Rationale:_ a process short of descriptors recovers as connections close, and one transient refusal
  should not end the server.
- 2026-12-25 **Q:** Tell a client of a version that closes by default when its connection is kept? **A:**
  Yes, with `Connection: keep-alive`. Nothing is stated when the version's default already keeps the
  connection. _Rationale:_ such a client waits for the server to close unless the answer says the
  connection continues, so the answer states it. _Rejected:_ stating `keep-alive` on every
  answer, which repeats what the default of the version already says.
## Referenced by
[[src/Std/_MOC]] · [[Std Http Server Lambda]] · [[Std Http Server Route]] · [[Std Http Server Reply]] · [[Std Http]] · [[Std Net]] · [[architecture/STDLIB]]

## Request read deadlines

Server.readMillis defaults to 30000 and is set through Server.withReadDeadline. Application
configuration server.readMillis must be in 1..86400000 and is validated before startup. The wait for the first byte of a request is the idle share described under bounded connection
workers. From that byte, head shares one absolute clock deadline of readMillis, through
Std.Net.Read `untilAfter`, so a slow sender is still bounded. The body has its own budget, readMillis plus one second for each 1024 bytes received, kept by Intake.
A request whose bytes arrived with the
previous request takes readMillis from the start of its read. Header limits count delimiter bytes. This does not interrupt handler work,
bound response writes or impose a complete shutdown deadline.
Resolved Grill Log: retain an absolute deadline across partial reads; timeout per packet lets
a slow sender hold a worker indefinitely.

## Bounded response writes

Server.writeMillis defaults to 30000, configured by withWriteDeadline and server.writeMillis
(1..86400000 at application startup). Both ordinary and fallback responses use Net.sendTextWithin.
A failed/expired write ends connection reuse. The budget covers socket sending, not handler
execution or response serialization. Tune for expected payload sizes and slow legitimate clients;
timeouts protect capacity and do not increase available network bandwidth.
Resolved Grill Log: bound fallback writes too, and preserve configured deadlines through server
copy helpers. No tests, builds, reviews or measurements run.

## Bounded connection workers

Server starts `workers` threads (16 by default, at least one) and starts another whenever an accepted
connection finds every started thread busy, up to `connections` open at once (1024 by default).
`withConnections` sets that bound. `withWorkers` sets the starting count and the bound together, so it
still limits the threads. A program that writes the whole `Server.Server` record, or a `ServerLimits[Server.Server]` value, must state `connections`; a server made with `Server.server` needs no change. Each worker holds one connection until its client closes it or the server
stops, and serves the requests on it in turn. `queueCapacity` (64 by default) bounds accepted
connections waiting for a worker. App validates server.workers in 1..1024, server.openConnections in
1..65536 and server.queueCapacity in 1..65536 before startup. The operating-system listen backlog is
separate.

A kept connection waits for its next request for less time as the server fills. The wait is the read
deadline divided by the bound and multiplied by the connections still free, with a floor of one second
or of the read deadline when that is shorter. An empty server gives each quiet connection about the
full read deadline; a full one gives each the floor. Measured locally, with 16 idle connections held
open, the next client's answer went from 29,987 ms to 2 ms. With 900 open connections the process used
302 MiB.

When accept refuses a connection, the server lowers the bound to the number now open, if any, waits
50 ms and accepts again. Two hundred refusals in a row, or a closed listener, end the accept loop with
an error unless stop was asked. A worker that cannot start at startup fails the run; one that cannot
start later leaves its connection waiting for a worker already running.

After acceptance ends the channel closes, queued work drains, and all workers are joined. A failed
worker start at startup closes the queue and joins started workers before returning an error. A failed
queue send closes its accepted connection. Join failures are surfaced. Workers check the stop flag
between requests on a kept connection. Handler abort/cancellation cleanup and bounded overall shutdown
remain unresolved; a handler that never returns can still hold one worker indefinitely.
Resolved Grill Log: fixed workers bound tasks and retained handles; do not describe the connection
accept count as concurrency. Do not discard worker-start or join errors. No tests or reviews run.


## Pipelined requests and answer framing

Bytes that arrive after a request's head and body begin the next request on the same connection.
`serveWith` returns them to the connection loop, and the next read starts with them, so a client may
send several requests in one write, or split one across writes, and each is answered in order. A
request that closes its connection, or whose answer could not be written, ends the connection, and the
bytes after it are not read. A refused request is answered 400 and the connection closes.

An answer is built in one pass over its headers. Each header is checked by `Safe.headerWritable` and
copied, except `Content-Length` and `Transfer-Encoding`, which the server states itself. A 1xx, 204 or
304 answer carries no length; a 205 carries zero; any other carries the length of its payload. A HEAD
answer sends its head only. `Connection: close` is added when the connection does not continue. A kept connection of a version
that closes by default is answered `Connection: keep-alive`. When the version's default already keeps
the connection, no `Connection` header is added. A refused request is answered `Connection: close`.

## Worker handler reuse

Each worker composes its middleware handler once before receiving connections, then passes that
handler into the internal request-serving function. Public serveConnection still composes a
handler for standalone use. Middleware invocation order and request-local results are unchanged.
Resolved Grill Log: reuse the immutable handler closure, never a response or request value.

## Route arrangement

`handlerOf` arranges the routes once through `dispatching` from [[Std Http Server Route]], so each
request is answered from the prepared tree rather than by trying every route in turn.

## Graceful draining deadline

`Server.drainMillis` defaults to 10000ms and is configured via `withDrainDeadline(base: &Server, millis: Int) -> Server`.
When `Server.run` or `Server.listenAndServe` is asked to stop, the listener is closed and the incoming queue finishes.
Worker tasks are joined concurrently against a deadline timer. If the timer wins, `Server.run`
returns an `Other` error containing `drain deadline exceeded`. The deadline bounds the
wait, without interrupting workers or stopping the timer when joining wins.

Resolved Grill Log:
- **Q:** Why bound worker joining with a deadline? **A:** Bound the caller's shutdown wait and
  report unfinished draining. Forced worker termination remains unresolved.


## TLS and binary compression implementation contract

Socket output uses renderResponseBytes and Net.sendWithin. Framing is regenerated from actual payload bytes, removing user Transfer-Encoding and Content-Length. HEAD emits no body but retains selected representation length; 1xx, 204, 205, and 304 emit no payload under status-specific framing rules.

Resolved Grill Log: protocol bytes must remain bytes; verified transport cannot downgrade. Errors remain explicit and resource ownership transfers once. Implementation is code-only; no validation or readiness claim.

## High-performance request pipeline and keep-alive caching

`readRequest` uses `Message.parseHead` directly on the delimited head string, avoiding re-concatenating and re-scanning `\r\n\r\n`. In persistent keep-alive connections (`serveWith`), `Net.peerOf(connection)` is cached per connection rather than invoking the `getpeername()` system call on every request.

Resolved Grill Log: the server read loop must not reconstruct delimiters that the byte transport already split; peer identity is static for the lifetime of a connection and must not incur repeated OS context switches.

## Connection header in an answer

The connection stays open only when both the request and the answer want it, so a `Connection:
close` in the answer closes it. The header is written once.
