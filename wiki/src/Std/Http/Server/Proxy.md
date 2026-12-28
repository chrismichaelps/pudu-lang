---
type: module
path: "@root/lib/Std/Http/Server/Proxy.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, server, proxy, security]
aliases: [Std Http Server Proxy]
---
# Std Http Server Proxy
## Purpose
Give each request the address, scheme and host of its real client when a proxy stands in front of the server, and
believe the forwarding headers only when they come from a proxy the program named.
## Interface
`HeaderKind` is `Separate` (the `X-Forwarded-For`, `X-Forwarded-Proto` and `X-Forwarded-Host` headers) or `Combined` (the
`Forwarded` header). `trusting(proxies, kind)` builds the middleware, from addresses or networks such as `10.0.0.0/8` or
`::1`, and answers an error for one that does not parse. `schemeOf` and `hostOf` read the settled scheme and host.
## Governance and algorithm
A forwarding header is a list of hops, each naming the address the hop saw. Any client can write such a header, so the
middleware trusts a hop only when the connection it arrived on is from a trusted network.

**Forwarding headers are removed before anything reads them.** Every forwarding header a request carries is taken out, and
only the headers a trusted proxy supplied are put back. Nothing behind the middleware can read a forwarding header a
client made up.

**The client is the nearest hop that is not a trusted proxy.** The hops are read from last to first. The walk continues
past each hop that is a trusted proxy, and stops at the first one that is not, which is the client as the nearest trusted
proxy saw it. When every hop is trusted, the farthest hop is the client.

**Hops that name no usable address end the walk.** A hop whose address does not parse stops the walk, so what lies beyond
it, which no trusted proxy saw, is not believed.

**Addresses are compared in their plain form.** An IPv4-mapped IPv6 address is reduced to its IPv4 form before it is compared
with a trusted network, and a port on a hop address is removed.

**A short list applies to every hop.** In the separate form, a scheme or host list shorter than the address list is read as
though its last entry were written for each hop, which is how a proxy that replaces a header writes it.

**Scheme and host are passed on only when stated.** A trusted hop's scheme is kept only when it is `http` or `https`. The host is
kept when it is not empty. `hostOf` prefers the forwarded host and falls back to the `Host` header, and `schemeOf` says `http`
when none was stated.

## Grill Log
- **Q:** Believe the forwarding headers from any connection? **A:** No. A header is read only when the connection comes from a
  trusted network, and is removed otherwise.
- **Q:** Take the first address in the list as the client? **A:** No. The walk starts at the nearest hop and stops at the first
  one that no trusted proxy wrote.
- **Q:** Continue the walk past a hop with an unreadable address? **A:** No. The walk stops, and only the hops before it are
  believed.
- **Q:** Compare an IPv4-mapped address as IPv6? **A:** No. It is reduced to IPv4 before the comparison.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Route]] · [[Std Http Server Guard]] · [[Std Ip]] · [[Std Http Safe]]
