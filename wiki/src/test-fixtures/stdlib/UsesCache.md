---
type: module
path: "@root/test-fixtures/stdlib/UsesCache.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, app, cache]
aliases: [Uses Cache]
grammar: "[[grammar/pudu]]"
---

# Uses Cache

## Purpose and interface

Executable fixture for `Std.App.Cache`. The file header names the three-state answer as the claim under test: a lookup answers fresh, stale, or missing, and stale still carries the value so a caller can serve it while refreshing. The fixture checks capacity and lifetimes, absence remembered for less time than an answer, fresh and stale results by age, the value carried by each answer, which answers call for a refresh, remembered absences, forgetting and emptying, a bound that evicts, eviction by recent use rather than age, peeking that does not change the record, hit and miss counts with their rate, and rendering of the stats.

## Grill Log

- **Q:** Why is a stale entry a separate answer rather than a missing one? **A:** The file header says an interface answering only a value or nothing forces a caller to treat an expired entry as absent. That makes every request for a hot key recompute at the same moment. The stale answer lets the caller serve the old value once and refresh.

## Referenced by

[[00-INDEX]]
