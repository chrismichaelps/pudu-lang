---
type: module
path: "@root/test-fixtures/stdlib/UsesHttpMessageReplyAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Http Message Reply All]
---

# Uses Http Message Reply All

## Purpose and interface

Checks every export of the HTTP message and reply modules: parsing of requests and responses, header lookups, failure reporting and the reply builders. The helper returns the empty string when a message does not carry a header.

## Grill Log

- **Q:** What does a missing header return? **A:** The empty string, so a caller reading an absent header gets no value rather than an error.

## Referenced by

[[00-INDEX]]
