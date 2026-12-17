---
type: module
path: "@root/test-fixtures/stdlib/UsesHttp.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Http]
---

# Uses Http

## Purpose and interface

Checks the HTTP module against a parsed request, its content length, a negotiated media type and a built response.

## Grill Log

- **Q:** What is negotiated? **A:** A media type, chosen from a list the caller provides against the request's accept header.

## Referenced by

[[00-INDEX]]
