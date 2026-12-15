---
type: module
path: "@root/test-fixtures/stdlib/UsesHtmlIncremental.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Html Incremental]
---

# Uses Html Incremental

## Purpose and interface

Checks incremental page output in chunks that fit a declared limit, compares the joined text with a whole render, and checks that a case the module refuses is reported as refused.

## Grill Log

- **Q:** What does the joined output have to match? **A:** The text a single whole render produces, so chunking does not change the page.

## Referenced by

[[00-INDEX]]
