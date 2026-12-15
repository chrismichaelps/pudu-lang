---
type: module
path: "@root/test-fixtures/stdlib/UsesHtmlBuild.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Html Build]
---

# Uses Html Build

## Purpose and interface

Checks every export of the page-building module by what each tag renders. Each tag is rendered on its own and compared with the markup it should produce, so a tag naming the wrong element is caught.

## Grill Log

- **Q:** How is a wrong tag caught? **A:** Each tag is rendered alone and compared with its expected markup, so a tag producing a different element fails.

## Referenced by

[[00-INDEX]]
