---
type: module
path: "@root/test-fixtures/stdlib/UsesForeignText.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign Text]
---

# Uses Foreign Text

## Purpose and interface

Receives text from a foreign library. The address crosses the boundary and the bytes are copied at the boundary, so the text the program holds does not depend on what the library later does with its original buffer.

## Grill Log

- **Q:** Why copy the text at the boundary? **A:** The bytes belong to whoever returned them, which may be a static table, a reused buffer or memory the caller must free.

## Referenced by

[[00-INDEX]]
