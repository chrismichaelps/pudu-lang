---
type: module
path: "@root/test-fixtures/stdlib/UsesUrlAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, url, encoding]
aliases: [Uses Url All]
---

# Uses Url All

## Purpose and interface

Executable fixture covering every export of [[Std Url]]. Its exported `main` returns the number of held
assertions.

Each assertion parses or builds a URL and checks the decoded parts and the rendered text. The fixture
covers reading a complete URL with scheme, host, port, path, query, and fragment, and reading absent
parts as absent. It refuses input with no scheme, no host, a non-numeric or out-of-range port, a scheme
that starts with a digit or contains a space, and it reports a bad port with its text. Query helpers
read, add, and remove keys, where removing a key removes every value it had. Path helpers split segments
and drop empty pieces. Port helpers return the written port or the scheme default. Component helpers
escape and decode UTF-8 text, read a plus as a space in a query but as a plus in a path or fragment, and
leave a malformed escape as written. Query helpers render and parse pairs, with a leading question mark
accepted. Userinfo is skipped when reading the host, and an IPv6 host keeps its brackets.

## Grill Log

- **Q:** Why are the parts checked both decoded and as a re-encoded rendering? **A:** A reader that keeps
  `%20` as three characters and a writer that keeps a space as a space each look right alone, yet
  produce a URL that nothing can fetch. The pair has to round trip.
- **Q:** Should an escape that is not two hex digits be decoded or refused? **A:** It is left as written.
  A caller that displays the result then shows what arrived rather than a guess.

## Referenced by

[[Std Url]]
