---
type: architecture
tags: [architecture, web, hydration, enterprise, capabilities]
aliases: [WEB, Web Applications]
---

# Web Applications

What this library can and cannot do for a web application, asked as the questions an organisation
actually asks before it commits, and answered with a verdict rather than a claim. Three verdicts are
used and they mean exactly what they say.

- **Ready** — it exists, it is checked, and a program can rely on it now.
- **Partial** — the mechanism exists and something is missing; the gap is named.
- **Absent** — it does not exist. Where it is absent because of a decision, the decision is given.
  Where it is absent because the work has not been done, that is said instead.

Nothing here is marked ready on the strength of a design. A verdict follows a fixture.

## On hydration

The question is asked first because it is the one that decides the shape of everything else.

**What hydration is, and what it costs.** A page rendered on the server arrives as markup. For it to
become interactive, the client normally re-creates the same view a second time in the browser, walks
it against the markup that arrived, and attaches behaviour. That second render is hydration, and it
brings three costs that are structural rather than incidental.

The first is **mismatch**. The server and the client render from what each believes the state to be,
and when those disagree the resulting page is a blend of two renders. This is the largest single
category of defect in frameworks built this way, and its signature failure is not a crash — it is a
page that looks right and behaves wrongly, because the markup came from one render and the behaviour
was attached according to another.

The second is **the state crossing twice**. The state is sent once as the markup it produced, and
again as data so the client can reproduce that markup. A page therefore carries its own content
twice, and the second copy is frequently the larger.

The third is **cost proportional to the page rather than to its interactivity**. The client walks the
whole tree, including everything that will never respond to anything.

**The position taken here: there is one renderer, and mismatch is not representable.** A view is
produced on the server, from state held on the server, by the single function that is the component.
The client is never asked to reproduce it. What crosses after the first render is the difference
between two renders — computed by comparing two values, both of which the server holds — and the
client applies that difference to the markup it already has.

So there is no second render to disagree with the first. Not "mismatches are rare", not "mismatches
are caught in development": there is no second render, so there is nothing for the first to
disagree with. The state also crosses once, as the markup it produced, because nothing on the other
end needs the state in order to reproduce anything. This is the same move as the escaping decision in
[[Std Html]] — the failure is removed by making it unrepresentable rather than prevented by a rule
someone has to remember.

**What that costs, stated plainly.** State held on the server is memory per viewer, and a difference
computed on the server is a round trip per interaction that needs one. Neither is hidden and neither
is free. The mitigation is in [[Std Ui]] and it is a design choice rather than an optimisation:
which events need the far end is a property of the event, stated once by the component, so an
interaction that only needs what is already on the screen does not make the trip. A framework that
decides this per interaction on the programmer's behalf gets it wrong in one direction or the other.

**What this rules out.** An application that must keep working with the connection gone, or that must
do substantial computation in the browser, is not served by this model and is not served by this
library at all — see the rendering table below. That limit is real and is not worked around.

## Rendering and delivery

| Question | Verdict | Where it stands |
|---|---|---|
| Can it render a page on the server? | **Ready** | [[Std Html]]: a view is a value, rendered to markup. Escaping is a property of the type. |
| Can a page be built from components? | **Ready** | [[Std Ui]]: a component is a state, a view function, and an update function. Components compose. |
| Can a page be interactive without a full reload? | **Ready** | [[Std Ui Live]] holds the screen, sends the difference, and takes the event back; [[Std Http Server Socket]] carries it. |
| Is hydration mismatch possible? | **Ready** | No. There is one renderer. See above. |
| Can the language run in the browser? | **Absent** | The evaluator walks a tree; there is no code generation backend. This is a compiler project and a language decision, not a library one. Nothing here approximates it. |
| Does a page work without scripting? | **Ready** | A rendered page is markup and forms. Nothing in [[Std Html]] requires a script to display or to submit. |
| Is the markup crawlable? | **Ready** | It is markup, present in the first response. |
| Can a response be streamed as it is produced? | **Ready** | A route can answer with a body written while it is sent: [[Std Http Server Flow]] `body` and `file`, framed and sent by [[Std Http Server Deliver]]. [[Std Http Server Stream]] and [[Std Html Stream]]: HTTP/1.1 chunked transport over raw sockets with early flush of `<head>` and out-of-order Suspense streaming. |
| Can a route send server-sent events? | **Ready** | A route can answer with a list of events: [[Std Http Server Flow]] `events`, with `say`, `emit` and `pause`, and a comment every 15 s. Framing is in [[Std Http Server Deliver]]. |
| Can a route hold a WebSocket? | **Ready** | A route can answer an upgrade with a conversation: [[Std Http Server Talk]] `over`, which checks the origin, and `receive`, `say`, `send` and `end`. The handshake and framing are [[Std Http Server Socket]]. |
| Can it call another service? | **Partial** | [[Std Http Client]]. Verified transport, a whole-chain deadline, bounded redirects and response size, transfer decoding, trusted-network refusal, and cross-origin credential stripping are covered locally and against public HTTP/HTTPS/JSON endpoints. Explicit cancellation and connection reuse are absent. |
| Client-side routing? | **Absent** | Follows the browser-execution row. |

## State and the viewer

| Question | Verdict | Where it stands |
|---|---|---|
| Where does a viewer's state live? | **Ready** | On the server, in the component value. It is a value, so it can be inspected and compared. |
| What does a viewer cost? | **Partial** | The state a component holds, and a connection once live connections exist. There is no bound on either yet. |
| What happens when the connection drops? | **Partial** | Rejoining sends a whole page rather than a difference, because what the viewer's screen shows after a drop is unknown. How long a session is kept for a viewer who may return is deliberately not decided here — see [[Std Ui Live]]. |
| Multiple tabs? | **Absent** | Follows the same design. |
| Does the back button work? | **Ready** for rendered pages, **Absent** for live ones. | A page is a URL. A live screen has no history model yet. |

## Scale

| Question | Verdict | Where it stands |
|---|---|---|
| Can it run more than one process behind a balancer? | **Partial** | For rendered pages, yes — a request carries everything needed. Once a viewer's state is on the server, that viewer is bound to that process, and nothing yet handles moving or sharing it. |
| Concurrent connections per process? | **Partial** | Each connection is served on its own worker, so one slow request does not block others. The number of workers is unbounded, which is itself a limit. |
| Is there backpressure? | **Ready** | [[Std Http Server Guard]]: `boundedConcurrency` middleware bounds concurrent in-flight requests and fast-sheds excess load with RFC 7231 status 503 Service Unavailable and `Retry-After: 1`. |
| Are request sizes bounded? | **Ready** | Head and body limits are enforced before anything is buffered. |
| Is there a deadline on a request? | **Ready** | [[Std Http Server Guard]]: `timeout(timeoutMs)` middleware bounds handler execution time, racing against an asynchronous deadline timer and returning RFC 7231 status 504 Gateway Timeout if exceeded. |
| Rate limiting? | **Ready** | [[Std Http Server Guard]]: `rateLimited` middleware enforces moving-window peer request limits and emits RFC 6585 429 Too Many Requests with Retry-After. |
| Caching, and a content network in front? | **Ready** | [[Std App Cache]] holds in-process answers; [[Std App IsrCache]] provides zero-copy tag-based ISR; [[Std Http Server Reply]] `conditional` and `withEtag` evaluate `If-None-Match` to emit 304 Not Modified without body retransmission. |

## Data

| Question | Verdict | Where it stands |
|---|---|---|
| A real database client? | **Ready** | [[Std Db]] and [[Std Db Session]]: PostgreSQL, authenticated, with transactions, savepoints, and pooling. |
| Are values ever placed into a statement as text? | **Ready** | No. Values cross as parameters. |
| Schema migrations? | **Ready** | [[Std Db Migrate]], through any driver: `Database.migrate` or a start-up stage on SQLite or PostgreSQL. Versioned, digested, each in its own transaction with its record, and on PostgreSQL locked inside that transaction so two processes do not both migrate and a failure leaves no lock behind. What should run is decided without a database. |
| Zero-downtime schema change? | **Absent** | Migrations exist, but nothing plans a change in expand-then-contract steps, and a migration that must run outside a transaction, such as building an index concurrently, cannot be written. Until then a change that locks a large table locks it for as long as it runs. |
| Is a failed transaction left open? | **Ready** | A scoped transaction rolls back what failed before the connection is returned. |
| Connection limits? | **Ready** | Pools bound their count. |

## Operations

| Question | Verdict | Where it stands |
|---|---|---|
| Structured logging with levels and fields? | **Ready** | [[Std Log]]. A line is a value; formatting is a function on it. |
| Does a log line carry a request identifier? | **Ready** | [[Std Http Server Guard]] carries one in and out, keeping a value that entered at a proxy so it stays the same across services. |
| Metrics? | **Ready** | [[Std App Metrics]]. Counters, gauges, and distributions as a value, each declaring its unit, with a bound on how many label combinations one metric may have — the combination that would exceed it is refused and counted rather than evicting a series. |
| Health, separated into liveness and readiness? | **Ready** | [[Std App Health]]. They are separate types: a liveness judgement is handed a reading rather than a connection, and declaring it `comptime` makes reaching a clock or a socket a compile error rather than a review note. |
| Distributed tracing? | **Ready** | [[Std App Trace]], read by [[Std Http Server Guard]] so every service in a chain agrees which piece of work a request is part of. A header that cannot be read starts a new trace rather than refusing the request. |
| Configuration from files, environment, and arguments? | **Ready** | [[Std App Config]]. Four layers, fixed order, one spelling per key. |
| Configuration per environment? | **Ready** | Profiles select a section; the machine's own settings are never profiled away. |
| Does startup order have to be guessed? | **Ready** | No. It is a list. Stop is the reverse. |
| Does a failed start leave things running? | **Ready** | No. It unwinds what came up. |
| Graceful shutdown? | **Ready** | Stages stop in reverse, the listener closes, keep-alive loop terminates, and in-flight workers are drained with a configurable deadline (`server.drainMillis`). |
| Zero-downtime deploy? | **Absent** | Needs draining and, for live screens, a story for connections that survive a restart. |

## Security

Answered in full by [[ADR-0017 What the Web Layer Refuses]]. In summary: request framing ambiguity
refused, header injection refused, protective response headers on by default, no framework
self-disclosure, provenance checked before tokens, cross-origin permission by allowlist only,
redirects and file paths validated, and failures that tell a caller nothing but that they failed.

| Question | Verdict | Where it stands |
|---|---|---|
| Cross-site scripting? | **Ready** | Not representable in [[Std Html]] — for text, for destinations, and for event handlers. Escaping alone covers only the first, which is where template engines stop. |
| Cross-site request forgery? | **Ready** | Provenance is checked before a token is: a state-changing request from another site, or from one that will not say, is refused. |
| Request smuggling? | **Ready** | A message that states its length two ways is refused. There is no precedence rule, so there is no difference between readers to exploit. A header line another reader could take differently — whitespace before its colon, a name that is not a token, a folded line, a stray line break inside a value — is refused with 400 rather than trimmed into agreement, and so is a request line that is not exactly a token method, a target without whitespace, and HTTP/1.0 or HTTP/1.1, one space apart. |
| Transport security? | **Ready** | [[Std Tls]]. Verification is not a parameter. |
| Authentication? | **Ready** | [[Std App Password]] carries the work factor it was made with, so raising it locks nobody out. [[Std App Session]] issues a new name on every change of privilege, which is the fixation defence made unforgettable rather than documented. [[Std App Totp]] provides RFC 6238 time-based one-time passwords for multi-factor authentication with Base32 codecs, clock skew tolerance, and replay prevention. [[Std App Jwt]] provides RFC 7519 JSON Web Tokens with HS256 HMAC-SHA256 signing, constant-time verification, and domain-rich claims policies. |
| Authorisation? | **Ready** | [[Std App Access]]. A requirement is given in the same call as the handler and there is no call that omits it, so a route needing nothing and a route somebody forgot stop being the same line. A program can list what every route requires. |
| Secrets handling? | **Ready** | [[Std App Secret]]: opaque container types prevent accidental logging or trace exposure; explicit redaction (`[REDACTED]`), masked suffix display, and constant-time equality comparisons. |
| Audit trail? | **Ready** | [[Std App Audit]]: structured append-only audit trail with tamper-evident cryptographic hash chaining (SHA-256), outcome classification, secrets redaction, and SIEM NDJSON export. |

## API contracts

| Question | Verdict | Where it stands |
|---|---|---|
| One failure body for every refusal? | **Ready** | [[Std App Problem]]: RFC 9457 problem details. `uniform` rewrites any plain 4xx/5xx and drops 5xx text; validation reports become 422 with per-field `errors`. |
| Can a client retry a payment safely? | **Ready** | [[Std App Idempotency]]: a repeated `Idempotency-Key` replays the stored answer, a key reused for a different body is refused, and a 5xx releases the key. Decide-and-begin is one locked step. |
| Listings that stay stable under inserts? | **Ready** | [[Std App Page]]: keyset cursors, refused (not clamped) oversize limits, `Link: rel="next"`, and a `size + 1` fetch helper for stores. |
| A machine-readable API description? | **Ready** | [[Std App OpenApi]]: OpenAPI 3.1 from values; failures published as problem bodies. `App.describing` refuses to build when the description and the router disagree, in either direction. |
| Modules reacting to each other's facts? | **Ready** | [[Std App Events]]: ordered in-process publish/subscribe, and an outbox drained after commit, retried, and buried after a limit. |
| Jobs at calendar times? | **Ready** | [[Std App Work]] `Calendar` runs a [[Std Cron]] schedule on the same clock as interval jobs. |

## How the pieces connect

Every application module joins [[Std App]] at one of three points, so a capability is either a line
in the program's composition or absent:

| Joint | Written as | Modules |
|---|---|---|
| A step around every handler | `App.wrapping(app, step)` | [[Std App Problem]] `uniform`, [[Std App Idempotency]] `guarded`, [[Std Http Server Guard]], [[Std App Access]], [[Std App Tenant]] |
| A step around a group of routes | `router.through(&[step])` | [[Std Http Server Route]] |
| Routes | `App.serving(app, router)`, `App.describing(app, document, path)` | [[Std App Health]], [[Std App OpenApi]], handlers using [[Std App Page]] and [[Std App Bind]] |
| A stage that starts and stops | `App.using(app, stage)` | [[Std App Database]], pools, [[Std App Work]] schedules draining [[Std App Events]] outboxes |
| A value handlers read | passed in the composition | [[Std App Config]], [[Std App Metrics]], [[Std App Cache]], [[Std App Flag]], [[Std App Locale]] |

Nothing is discovered by scanning or registered as a side effect: what a service does is readable
from the function that builds its `App`.

## Everything else an organisation asks

| Question | Verdict | Where it stands |
|---|---|---|
| More than one language on the page? | **Partial** | [[Std App Locale]]: negotiation by weight, catalogues with reportable gaps, and the plural forms each language actually has. Formatting numbers and dates by locale is still absent — [[Std Fmt]] shapes values without one. |
| Accessible markup? | **Partial** | Any attribute can be written, and an image requires its description at the call. Nothing checks the rest. |
| Multi-tenancy? | **Ready** | [[Std App Tenant]]: tenant registry, data isolation keying (`scopedKey`), per-tenant admission backpressure (noisy-neighbor protection), rate limiting, payload bounding, and account suspension middleware. |
| File uploads? | **Ready** | [[Std Http Multipart]], reachable from the request that carried the form. Bounded while reading, and the name a sender gave a file never becomes a path — a name safe to write is a separate call a program has to ask for. |
| Background work outside a request? | **Ready** for scheduling, **Absent** for queues. | [[Std App Work]]: jobs as values, both interval kinds, no overlapping runs, and a failure recorded rather than fatal. A durable queue is still absent. |
| Feature flags? | **Ready** | [[Std App Flag]]: value-based flags supporting targeted rollouts, deterministic sticky percentage canary releases, and entity allowlists without centralized service calls. |
| Sending mail? | **Implemented; unvalidated** | [[Std Mail Smtp]] implements implicit TLS and required STARTTLS, verified host identity, post-TLS AUTH negotiation and bounded replies. MIME transfer encoding and durable delivery queues remain separate. |
| Data protection and the right to erasure? | **Absent** | A program's own concern; nothing here helps or hinders. |
| A package ecosystem to get any of this from? | **Absent** | Designed in [[architecture/PACKAGES]] and deliberately not half-built: a resolver and archive extractor that are partly there is where a supply chain is compromised. |

## What this adds up to

A service that renders pages, talks to PostgreSQL, is configured properly, starts and stops in a
known order, and refuses the ordinary web attacks by default is buildable today and is a real thing
to be able to say.

An enterprise application in the full sense is not, and the gaps that matter most are named above
rather than glossed: authorisation, migrations, an authentication story, deadlines and backpressure,
and a way to obtain anything not in this library. Those are the queue, roughly in that order.

## Referenced by

[[architecture/STDLIB]] · [[ADR-0016 An Application Is a Value]] · [[ADR-0017 What the Web Layer Refuses]] · [[Std Ui]] · [[Std Html]]


## Binary response and gzip integration

Response.binaryBody optionally overrides the text body with exact wire bytes. Direct text response
literals must include binaryBody: None; prefer Reply constructors to avoid coupling to record fields.
Header-only transformations preserve both fields. [[Std Http Server]] writes bytes and regenerates
framing, with body suppression for HEAD and bodyless statuses. [[Std Http Client]] preserves payload
bytes independently of text decoding. [[Std Compress Gzip]] now uses zlib and active HTTP negotiation;
its compression policy excludes confidential/nontransformable responses. These changes are unvalidated.
