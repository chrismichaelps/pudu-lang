---
type: module
path: "@root/test-fixtures/stdlib/UsesEnterpriseSsr.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Enterprise Ssr]
---

# Uses Enterprise Ssr

## Purpose and interface

Checks a server-rendered page stack built from feature flags, audit records, a cache of rendered pages, secrets, tenancy, one-time codes and media priorities. Each piece is exercised through its own module import, and the checks cover how they combine.

## Grill Log

- **Q:** Which bound is used for the clock check? **A:** A longer code in a longer window that no clock drift is allowed in, set through a bound naming the configuring trait and nothing else.

## Referenced by

[[00-INDEX]]
