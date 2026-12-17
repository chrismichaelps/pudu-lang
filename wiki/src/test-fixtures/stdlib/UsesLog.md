---
type: module
path: "@root/test-fixtures/stdlib/UsesLog.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, diagnostics]
aliases: [Uses Log]
---

# Uses Log

## Purpose and interface

Checks the logger through rendered and stamped output, so each configuration is a value comparison rather than captured output. Covers thresholds, empty names leaving no separator, fields kept in written order, per-line fields not staying on the logger, values that would end their own pair, and failures returned unchanged.

## Grill Log

- **Q:** Why must an empty name leave no separator? **A:** A separator with nothing before it would show in every line.

## Referenced by

[[00-INDEX]]
