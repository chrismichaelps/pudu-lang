---
type: module
path: "@root/test-fixtures/stdlib/UsesGuard.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Guard]
---

# Uses Guard

## Purpose and interface

Checks what the web layer refuses. Each refusal is exercised with an attack, and where a refusal could catch ordinary traffic a companion check confirms the legitimate version still passes.

## Header cases

The header-writability and token checks of `Std.Http.Safe` and `Std.Http.Message` are exercised with:

- A line break at the start, middle, and end of a header name and of a header value, for each of the three breaks (carriage return, line feed, and the zero character).
- A space and a multi-byte character, both allowed in a value.
- An empty name and an empty value, both allowed.
- Every token character accepted in a request method.
- Each separator refused in a name (space, colon, and the other non-token punctuation).

## Grill Log

- **Q:** Why pair each refusal with a legitimate request? **A:** A defence that also refuses real requests has not been tested, so each refusal has a case that must pass.

## Referenced by

[[00-INDEX]]
