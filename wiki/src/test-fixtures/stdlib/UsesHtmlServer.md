---
type: module
path: "@root/test-fixtures/stdlib/UsesHtmlServer.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Html Server]
---

# Uses Html Server

## Purpose and interface

Checks server-side page rendering in which a plan is prepared once and filled many times. The fixed parts are rendered when the plan is prepared and a request pays only for the holes. Checks that a filled plan says what the same markup written in one piece would say, a hole left unfilled, a page longer than the caller accepts, and text that must not become markup.

## Grill Log

- **Q:** Why prepare a plan rather than render each request? **A:** The fixed parts of a page are rendered once, so each request pays only for its holes.

## Referenced by

[[00-INDEX]]
