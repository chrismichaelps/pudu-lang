---
type: module
path: "@root/test-fixtures/stdlib/UsesHtmlSafeStream.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, web]
aliases: [Uses Html Safe Stream]
---

# Uses Html Safe Stream

## Purpose and interface

Checks the streamed page path: the text of each rendered page is read back through the destination and compared with the expected markup.

## Grill Log

- **Q:** How is the stream checked? **A:** The destination's text is compared with the expected markup rather than with the output of another render.

## Referenced by

[[00-INDEX]]
