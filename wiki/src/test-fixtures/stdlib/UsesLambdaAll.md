---
type: module
path: "@root/test-fixtures/stdlib/UsesLambdaAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, serverless]
aliases: [Uses Lambda All]
---

# Uses Lambda All

## Purpose and interface

Checks the lambda runtime loop against a runtime interface served by this program. The stub records which paths were requested, in what order, and what was posted back against which invocation, so a loop answering the wrong identifier is caught.

## Grill Log

- **Q:** Why serve the interface from the program? **A:** The loop can be pointed at a listener started here, and the recorded identifiers show a response was answered to the request it belonged to.

## Referenced by

[[00-INDEX]]
