---
type: module
path: "@root/lib/Std/Http/Client.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, client, transport]
aliases: [Std Http Client]
---
# Std Http Client
## Purpose
Send a request somewhere and read what comes back, over a connection whose contents only the two
ends can read.
## Interface
What a request may cost: how long the whole exchange may take, how many redirects it may follow, how
large an answer it will read, and which addresses it may reach. Sending a request to a URL and
receiving the response. Fetching a URL without building a request first. Sending over a connection the pool keeps for the origin. The refusals, and what each
says.
## Governance and algorithm
**A secured scheme uses [[Std Tls]] and a plain one uses [[Std Net]]**, chosen from the URL rather
than from a setting, so a caller cannot ask for a secured address and silently get a plain
connection. Verification is not a parameter anywhere in the path.

**An address a request named is refused when it is one the network trusts.** A client that fetches
whatever it is handed is how a server is made to reach what only the server can reach — its own
loopback, the network it sits on, the address that answers with the credentials of the environment
it runs in. Refused by default, permitted by naming the host, because a service that genuinely must
reach an internal host exists and a refusal it cannot lift would be worked around outside this
module where nothing checks anything.

**Credentials do not survive a redirect to another origin.** This is the failure worth stating on its
own: a request carrying an authorization header, redirected to a host the caller never named, sends
that header to whoever operates it. The header is dropped when the origin changes, and every hop is
checked against the address rules as though it were the first — a redirect is a new request to a new
place, and treating it as a continuation is how the checks get skipped.

**How many redirects and how large an answer are bounded, and the bound is the caller's.** An
unbounded client is a way to exhaust the memory of the program that made the request rather than of
the one that answered it. A chain that would exceed the count, and a body that would exceed the
size, are refused rather than truncated: a truncated body is a body that parses to something the
sender did not send. The answer reader refuses a declared length above the body allowance before it reads any body byte, and reads a
body without a declared end only up to the allowance, refusing it beyond. Checking only after an unbounded read
would report the refusal after the peer had already selected the caller's memory use. The body bound is checked
again after HTTP framing is removed.

**A plain request closes its connection; a pooled one may not.** `send` states `Connection: close` and closes the wire
once the answer is read. `sendOver(pool, request, limits)` takes a connection the pool keeps for the origin when there
is one, and returns it to the pool after a reusable answer. A kept connection that the far end let go of answers
nothing, and a request that may be repeated (see `Http.isRepeatable`) is then sent again over a new connection. The
transport, the answer reader and the pool are [[Std Http Client Wire]], [[Std Http Client Answer]] and
[[Std Http Client Pool]].

**A request goes out as bytes.** The request is rendered with `Message.renderRequestBytes` and sent
with the byte form of the transport, and an absent `Content-Length` is filled from the byte length of
`Http.requestBytes`, so a byte body is transmitted exactly and a text body is measured in UTF-8
octets. A redirect that keeps its body keeps a byte body as well.

**HTTP transfer framing is not response content.** A chunked answer is decoded before it is handed
to the caller and before its body is compared with the caller's limit. Returning chunk sizes and
delimiters in `Response.body` is not a merely inconvenient representation: a JSON parser sees text
the server did not send as JSON, and a size check measures protocol overhead instead of the body.

**A complete framed response ends before the connection does.** Once the response head and its
declared `Content-Length` bytes, complete chunk stream, or bodyless status have arrived, receiving
stops and the client closes its side. Waiting for EOF would time out against HTTP/1.1 peers that keep their connection reusable. A response without decisive framing
continues to use closure as its boundary.

**One deadline bounds the whole request, including redirects.** The default is thirty seconds and a
caller may replace it with `within`. DNS resolution, connection, TLS handshake, sending, receiving,
and every redirected hop all spend the same monotonic budget. Giving each operation or hop a fresh
timeout would let a five-redirect request take six times what the caller stated. Zero means the
request may not wait; expiration is `TimedOut`, distinct from an unreachable address because retry
policy differs. Negative or directly constructed negative limits normalize to zero, so the HTTP
client has no unbounded mode. A timed stream operation invalidates its connection, and TLS cleanup
spends only the remaining budget before closing the socket unconditionally.

**A redirect that changes something becomes a request that changes nothing.** A permanent or
temporary redirect answered to a post is followed as a get, which is what the protocol's own
older codes mean and what every client does; the two codes that preserve the method are followed
with it preserved. Getting this wrong repeats a change.

## External evidence

The deterministic fixture owns protocol decisions and runs against loopback. A separate public-web
fixture sends both secured and plain requests to the IANA-reserved example domain, checks the status
and a stable page marker, then fetches one stable JSONPlaceholder resource and checks its documented
fields. It runs only from the scheduled or manually dispatched integration gate. This proves that
DNS, the machine trust store, TLS, real sockets, request rendering, transfer decoding, and response
parsing interoperate with servers outside this repository. It is not in the ordinary suite: an
internet outage or third-party outage is not a compiler regression, and making either one block
every pull request would teach people to ignore a red gate.

The external gate complements rather than replaces loopback. Public servers cannot safely be made
to emit every malformed framing, redirect, credential, and size-limit case this module must refuse;
the controlled fixture can, and remains the release-blocking behavioral evidence.

## Grill Log

- **Q:** Decide completion by re-reading everything received? **A:** No; the head is parsed once when its blank line arrives, and each later piece costs a length comparison, or for a chunked body a look at its last bytes and one decode when they end a chunk stream. _Rationale:_ joining and re-parsing after every piece made a 1.3 MB body take 20 s. _Rejected:_ `responseComplete` per piece.
- **Q:** Keep the authorization header across a redirect, since the caller set it deliberately?
  **A:** No. _Rationale:_ the caller set it for the host they named, not for whichever host that one
  points at. _Rejected:_ carrying credentials through a redirect; carrying them within a site.
- **Q:** Truncate a body that exceeds the limit rather than refusing it? **A:** No. _Rationale:_ a
  truncated body parses to something the sender did not send, and the caller has no way to know.
  _Rejected:_ silent truncation.
- **Q:** Read the whole response and check the limit afterwards? **A:** No. _Rationale:_ that reports
  `TooLarge` only after the peer has already exhausted the memory the bound exists to protect.
  _Rejected:_ an unbounded transport read followed by a bounded parse.
- **Q:** Check the address only on the first request? **A:** No. _Rationale:_ a redirect to an
  internal address is exactly how the first check is bypassed. Every hop is a new request.
  _Rejected:_ checking the origin only.
- **Q:** Let a caller turn verification off for a self-signed certificate? **A:** No. _Rationale:_
  the same reasoning as [[Std Tls]]: a caller who could would eventually, to make something work,
  and the result looks secure. A machine that has been told about an internal authority is believed.
  _Rejected:_ an insecure mode.
- **Q:** Reuse connections between requests? **A:** Only through `sendOver`, which keeps connections per origin.
  _Rationale:_ a connection is shared only by requests to the origin it was opened for, and a plain `send` never
  shares one, so no request inherits another origin's connection. _Rejected:_ an implicit pool shared by every call.
- **Q:** Wait for EOF after a complete length-framed or chunked response? **A:** No. _Rationale:_ EOF
  is a transport event, while HTTP framing already states where the message ends. _Rejected:_ timing
  out against a peer that keeps the connection open.
- **Q:** Put a public endpoint in the ordinary suite? **A:** No. _Rationale:_ it proves external
  interoperability but makes an unrelated network or provider outage look like a code defect.
  _Rejected:_ no public-web evidence; a public fetch on every pull request.
- **Q:** Give connect, send, receive, and every redirect their own timeout? **A:** No. _Rationale:_
  sequential timeouts multiply the duration the caller thought they bounded. _Rejected:_ one fresh
  timeout per operation; an unbounded default.
## Referenced by
[[src/Std/_MOC]] · [[Std Http]] · [[Std Http Message]] · [[Std Http Server Lambda]] · [[Std Tls]] · [[Std Net]] · [[Std Http Safe]] · [[Std Http Client Answer]] · [[Std Http Client Pool]] · [[Std Http Client Wire]] · [[Std Http Service]] · [[ADR-0017 What the Web Layer Refuses]]


## Binary response reading

Read headers as UTF-8 separately from payload bytes. Decode chunk framing in bytes with explicit failure; preserve exact payload as binaryBody and expose body text only when valid UTF-8. No automatic content decompression; callers use Gzip.decompressWithin with their own limit.
Resolved Grill Log: compressed data must never be decoded as UTF-8 before content decoding.
