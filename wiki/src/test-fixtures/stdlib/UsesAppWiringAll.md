---
type: module
path: "@root/test-fixtures/stdlib/UsesAppWiringAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, wiring, openapi]
aliases: [Uses App Wiring All]
grammar: "[[grammar/pudu]]"
---

# Uses App Wiring All

## Purpose and interface

Executable fixture for application wiring. It covers the event bus (pattern matching, subscription order, failure reporting, the outbox with draining and dead letters, and JSON round trips), the OpenAPI description (document shape, path parameters, the problem schema, the record, enum, nullable, and list schemas, security, request bodies, and servers), the problem list reported for an inconsistent document, the check of the document against the router in both directions, `App.describing` refusing routes that are undescribed or described but not served, and calendar jobs from `Std.Cron` and `Std.App.Work`. `main` combines the four group totals.

## Grill Log

- **Q:** Why does the OpenAPI check compare the router with the document in both directions? **A:** The file comment says the document is checked against the router in both directions. A served route missing from the document and a described operation that the router does not serve are both reported, so either gap refuses the build.

## Referenced by

[[00-INDEX]]
