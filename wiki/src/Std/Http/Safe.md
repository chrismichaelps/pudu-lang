---
type: module
path: "@root/lib/Std/Http/Safe.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, security]
aliases: [Std Http Safe]
---
# Std Http Safe
## Purpose
The judgements a server must make before it believes a request, as functions on values.
## Interface
How long a body a message says is coming, refusing a message that says it two ways. Whether a header
name and value may be written. Where a request came from, as the browser stated it. Whether a
redirect target is one the program named. A path resolved under a root it cannot leave. Whether an
address is one a server should not be asked to reach. The refusal each of these gives, and what it
says.
## Governance and algorithm
Every judgement here is a pure function, which is what lets each be checked by supplying the attack
and asserting the refusal, without a socket and without a server.

**A message states its length once or it is refused.** Both a length and a chunked encoding, or two
lengths that disagree, is not an ambiguity to resolve: it is a message built to be read differently
by two things in a chain, and adopting a precedence rule is how the two readers come to disagree.
There is no rule, so there is nothing for an attacker to exploit the difference between.

**A transfer encoding must end in chunked.** The codings of every `Transfer-Encoding` header are read
in order, and anything whose final coding is not exactly `chunked` answers `UnsupportedEncoding`. A
message encoded some other way states no end for its body; a reader that took it as empty would read
the body's bytes as the next request, which is one request smuggled inside another. A coding that
merely contains the word, such as `notchunked`, is not chunked.

**A line break in a header is refused rather than escaped.** Escaping guesses what the sender meant;
no legitimate value contains one, so refusing loses nothing and admits nothing. The breaks are one
text, `HEADER_BREAKS`, holding carriage return, line feed and the zero character. A name or value is
searched for any of them in one step, so a break at any position, of any of the three, is refused by
the same test.

**Provenance is read from what the browser stated and cannot be forged by a page.** The request's own
account of whether it came from this site is checked before any token is. A token is a second line,
not the first, because a defence the browser enforces cannot be forgotten by a page author. A request
that states nothing is treated as cross-site when the method changes something, since an old client
and a hostile one are indistinguishable and the safe reading is the same for both.

**A path is resolved by walking it, never by looking for a shape.** Segments are consumed one at a
time and an ascent past the root refuses; the escaping that defeats substring filters has already
happened by the time a segment exists, so there is nothing left for it to hide in.

**An address a request named is refused when it is one the network trusts.** Loopback, link-local,
and the private ranges are refused by default, because a server that fetches what it was told to
fetch is a way to reach what only the server can reach.

**A length too large to hold is refused, not an overflow.** Digits spelling more than an `Int` holds
in a content length are not a whole number, checked before each multiplication, so a request cannot
stop the server by naming one.
**A redirect target a browser could read as another host is refused.** A target holding a tab, a line feed or a carriage
return is not a local path, because a browser removes those characters from an address, and one separator could become
two. `redirectTarget` answers the refusal.

## Grill Log
- **Q:** Resolve a conflicting body length by preferring one field? **A:** No. _Rationale:_ a rule
  only helps when everything in the chain shares it, and the attack exists precisely because they do
  not. _Rejected:_ preferring the chunked encoding; preferring the last length.
- **Q:** Escape line breaks in a header value? **A:** No. _Rationale:_ it turns an obviously
  malicious input into a silently accepted one, and rescues no valid value. _Rejected:_ percent-
  encoding the break.
- **Q:** Treat a request that states no provenance as same-site? **A:** No. _Rationale:_ an old
  client and a hostile one look identical, and only one of the two readings is safe for both.
  _Rejected:_ trusting silence.
- **Q:** Detect an escaping path by searching for the ascent sequence? **A:** No. _Rationale:_ every
  such filter has an encoding that gets past it; walking segments has none. _Rejected:_ substring
  rejection.
- **Q:** Write the zero character raw in the source? **A:** No, as `\0`. _Rationale:_ a raw zero
  character makes the file read as binary, and searches skip it.
- **Q:** Refuse a private address unconditionally? **A:** No — by default, with a way to permit.
  _Rationale:_ a service that genuinely must reach an internal host exists, and a refusal it cannot
  lift would be worked around outside this module, where nothing checks anything. _Rejected:_ an
  absolute prohibition.
- **Q:** Treat a transfer encoding without chunked as a body of no length? **A:** No. _Rationale:_ its
  bytes stay on the connection and are read as the next request. _Accepted:_ `UnsupportedEncoding`
  unless the final coding is exactly `chunked`. _Rejected:_ a substring test for the word.

## Single-pass framing header inspection

`bodyLength` and `isChunked` inspect headers in a consolidated traversal that collects every stated
length and every transfer coding at once, avoiding repeated lowercasing passes across header names.

Resolved Grill Log: framing validation must not multiply string allocations by scanning the header list independently for every property; one traversal extracts Content-Length and Transfer-Encoding simultaneously.

## Referenced by
[[src/Std/_MOC]] · [[ADR-0017 What the Web Layer Refuses]] · [[Std Http Server Guard]] · [[Std Http Server]] · [[Std Http Message]]

