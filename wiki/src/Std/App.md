---
type: module
path: "@root/lib/Std/App.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, lifecycle]
aliases: [Std App]
---
# Std App

## Watched application refresh

Before starting stages, `run` obtains the optional [[Std App Reload]] middleware. Positive watched
generations enable it after the declared steps, retaining their protective wrapping. Ordinary runs
leave the pipeline unchanged. Revision creation failure is a Configuration refusal before resources
open. Saved sources and explicitly watched assets restart the process and refresh connected pages.
Resolved Grill Log: automatic watched-run integration requires no application package wiring and
does not read development state while building the application value.

## Concurrent request measurements

Each `measuring` step owns a mutex shared by its requests. Handler execution stays outside the lock;
duration is captured on handler return. Read, counter/distribution update and snapshot write occur
under that mutex. A missing cell does not alter the handler's response or invent an empty snapshot.
Separately constructed steps and external writers over the same cell must coordinate their writes.
Resolved Grill Log: protect the compound update, retain caller-owned state and serialize no handlers.
[[Uses App Metrics Concurrent]] proves exact totals and concurrent handler execution.
## Purpose
The program itself as a value: what it is made of, what starts it, and what stops it.
## Interface
`serve` — a name and a router, and a service is running: configuration found, health answered,
stopping graceful. That is the whole of the interface a first program needs.

Beneath it, for a program that outgrew one call: `web` builds the same application without running
it, `using` adds a stage, `start`, `stop`, and `run` drive one, and `stagesOf`, `configOf`, and
`routerOf` read one back. A `Stage` names what to start and how to stop it. A `Report` names the
stage that failed rather than only saying that one did.

`describing(app, document, path)` publishes an [[Std App OpenApi]] document and refuses to build
the application when the document is inconsistent, describes an operation the router does not
serve, or leaves a served route undescribed. The published API therefore cannot drift from the code
that answers it.
## Governance and algorithm
**One call, then a way down.** `serve` is not a wrapper written for demonstrations; it is the
default path, and it is composed of exactly the pieces below it, so a program that starts there and
later needs a migration stage adds one without rewriting what it had. Nothing is hidden that has to
be un-hidden: `serve` is a short function whose body is the same `web`, `with`, and `run` a program
would have written. What makes it short is that the defaults are real defaults rather than absences
— a port, a health route, and a stop that waits are what a service wants, so they are what it gets
without asking.


Start runs the stages in the order they were added; stop runs them in reverse, so a pool opened
after the migration that used a connection closes before that connection. Nothing infers an order
from what a stage needs, because a written order can be read without running the program and an
inferred one cannot. A stage that fails to start stops every stage already started, in reverse, so a
program that cannot come up does not leave half of itself running — the failure is reported after
that unwinding rather than before it, since a caller told a start failed will not then be told to
clean up. Stop attempts every stage even after one fails, because a second failure is not a reason
to leak the third resource; every failure is collected and reported together.

An application does not read a clock, a file, or an environment when it is built. It is a value, so
a test builds one, reads its stages and its routes, and never binds a port; the same value started
in a test and in production differs only in the configuration it was handed.
## What this composes, and what it deliberately does not

An application carries the protective steps, can be told which origins may read
its answers, mounts a health report and its own measurements where the program
says, and starts and stops its stages in order. Those are wired here because
they are framework concerns: a service that lacks them lacks them by accident.

What is deliberately left as a leaf, and why — because an unused module is
either a gap or a decision, and these are decisions:

- [[Std App Access]] builds a router; a program hands the result here. The
  framework does not choose a program's authorisation model, and wiring one in
  would mean choosing.
- [[Std App Password]] and [[Std App Session]] are what a program's own sign-in
  handler uses. Forcing either would settle how a service authenticates, which
  is the program's decision and not this one's.
- [[Std Db Migrate]] and [[Std Db]] are reached from a stage the program writes,
  which is five lines. The alternative is for every program that never touches
  a database to carry one.
- [[Std Http Client]] is what a handler calls out with; nothing here needs it.

## Grill Log
- **Q:** Make the explicit form the only form, since it is the honest one? **A:** No. _Rationale:_ a
  framework whose smallest program is twenty lines of wiring loses to one whose smallest program is
  one line, and it loses for a good reason — most of that wiring is the same every time. The answer
  is not to hide the wiring but to ship the common arrangement of it as a value. _Rejected:_
  requiring every program to assemble its own stages.
- **Q:** Give `serve` options for everything it defaults? **A:** No. _Rationale:_ that grows one call
  into the whole interface and reintroduces the ceremony it exists to remove. A program needing
  something `serve` does not offer drops to `web` and `with`, which is one step rather than a
  cliff. _Rejected:_ an options record on `serve`.
- **Q:** Infer stage order from what each stage needs? **A:** No. _Rationale:_ that is the container
  model's inferred order, and it needs a directive to correct it in exactly the cases that matter.
  A list is legible without running anything. _Rejected:_ a dependency-ordered start.
- **Q:** Keep a registry of components keyed by type? **A:** No. _Rationale:_ a dependency is a
  parameter, and a missing parameter is a type error at the place it is missing; a registry moves
  that failure to where the registry is built and stops it being a type error. See
  [[ADR-0016 An Application Is a Value]]. _Rejected:_ a typed component registry.
- **Q:** Leave the protective steps to each program? **A:** No; they are part of
  the application. _Rationale:_ [[ADR-0017 What the Web Layer Refuses]] says the
  protections are on and turned off deliberately, and for a while that was only
  true of the steps themselves — a service built the ordinary way here got none
  of them, because nothing wired them. A default that has to be remembered is
  not a default. _Rejected:_ documenting the step and leaving it out.
- **Q:** Mount the health and metrics routes automatically? **A:** No; the
  program writes the path. _Rationale:_ an endpoint that appears without being
  written is one nobody decided to expose, and the mechanism that publishes a
  health report publishes an environment dump beside it. _Rejected:_ fixed paths.
- **Q:** Stop at the first failure when stopping? **A:** No. _Rationale:_ one resource failing to
  close is not a reason to leak the next. _Rejected:_ short-circuiting stop.
- 2026-12-25 **Q:** Fix the open-connection bound at the server default? **A:** No; the
  `server.openConnections` setting sets it, 1..65536, default 1024. _Rationale:_ the number of idle
  clients a deployment tolerates depends on its memory and descriptor limits, so it is set beside the
  worker count (#1366). _Rejected:_ a constant inside the server module.

## Referenced by
[[src/Std/_MOC]] · [[ADR-0016 An Application Is a Value]] · [[Std App Config]] · [[Std App Health]] · [[Std Http Server]]

## Lifecycle failure preservation

`startDetailed` and `stopDetailed` return `LifecycleReport` with successful stage names in
`completed` and every typed failure in `failures`, in occurrence order. Failed startup retains
its primary failure followed by reverse-order unwind failures. Legacy `Report` keeps its shape;
its first failure includes subsequent failure text. `run` reports `StopFailed` after successful
serving if shutdown fails, and appends shutdown failures to an existing listener error.
These callbacks cover typed returns, not host panic or forced cancellation.

### Resolved Grill Log

- **Q:** Discard unwind failures to preserve the startup error? **A:** No; retain both in order.
- **Q:** Return success when serving ends but teardown fails? **A:** No; return `StopFailed`.

[[Std App Database]] is the optional database stage adapter, with pool-backed parameterized queries.

## Validated server configuration

App.run validates port (0..65535), total connection limit (nonnegative), header byte limit
(positive) and body byte limit (nonnegative) before starting stages. Absent settings use defaults;
malformed settings fail as Configuration naming the key without reflecting its value. New keys
server.headBytes and server.bodyBytes feed Server.withLimits. server.connections remains a total
accept limit, not a concurrency bound. server.openConnections (default 1024, 1..65536) bounds the
connections open at once and is validated with the other server limits. Resolved Grill Log: a typo must not silently disable a
limit, and invalid configuration must not open database resources.

## Request read deadlines

Server.readMillis defaults to 30000 and is set through Server.withReadDeadline. Application
configuration server.readMillis must be in 1..86400000 and is validated before startup. One
absolute clock deadline covers the header and body once the first byte arrives, through Std.Net.Read.
The wait before that byte is the idle share described under bounded connection workers. Header limits count delimiter bytes. This does not interrupt handler work,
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

Server starts 16 workers by default and starts more as connections arrive, up to
server.openConnections (1024 by default) open at once. withWorkers sets the starting count and the
bound together; withConnections sets the bound alone. App validates server.workers in 1..1024,
server.openConnections in 1..65536 and server.queueCapacity (64 by default) in 1..65536 before startup.
A kept connection's idle wait shrinks from the read deadline toward one second as open connections
approach the bound. A bounded channel applies backpressure to accept; at most one extra
accepted connection can wait in the producer. The operating-system listen backlog is separate.
Worker handles are bounded by the connections open at once, rather than total lifetime connections.

After acceptance ends the channel closes, queued work drains, and all workers are joined. A
failed worker start closes the queue and joins started workers before returning an error. A
failed queue send closes its accepted connection. Join failures are surfaced. Workers check the
stop flag between keep-alive requests. Handler abort/cancellation cleanup and bounded overall
shutdown remain unresolved; a handler that never returns can still hold one worker indefinitely.
Resolved Grill Log: fixed workers bound tasks and retained handles; do not describe the connection
accept count as concurrency. Do not discard worker-start or join errors. No tests or reviews run.

## Configurable server draining deadline

`server.drainMillis` defaults to 10000 and is validated in `1..86400000` before application startup.
Configures `Server.withDrainDeadline` on the underlying HTTP server, ensuring in-flight requests are
allowed a bounded draining window before server shutdown terminates.

Resolved Grill Log:
- **Q:** Should draining be unlimited if `server.drainMillis` is omitted? **A:** No; defaulting to 10000ms prevents hanging processes during orchestrator rolling updates.
- 2026-12-27 **Q:** Does `sharing` start the steps over? **A:** No; the protections (`guards`) and
  the steps a program added (`steps`) are separate fields, and `sharing` changes only the first.
  `steppedBy` replaces both. _Rationale:_ a rate limit written above a `sharing` line stopped running
  and nothing said so (#1476). _Rejected:_ asking programs to call `sharing` first.

## Server built before start

`serverOf(app)` builds the server an application is served by without listening on anything: its
routes, its limits, its forwarding step and its steps, with every configured limit validated
first. `run` calls it before the refresh steps are added and before any stage starts, so an
invalid limit is refused before a database or any other resource opens. A test that needs the
server, such as [[Std App TestClient]], uses the same value and never binds a port.

Forwarded client addresses are read from `server.proxies`, a list of the addresses of proxies in
front of the service, and `server.proxyHeader`, which is `x-forwarded-for` by default or
`forwarded`. The step trusts the header only when the connection comes from one of the listed
proxies, and it sits outside every other step so the address is known to all of them. A proxy
list that does not parse, or a header name that is neither of the two, is a Configuration refusal.

Deadlines for reading, writing and draining are each validated in `1..86400000` milliseconds at
startup, with the same defaults as before.

