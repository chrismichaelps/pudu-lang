---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Signal.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, signal, shutdown]
aliases: [Std Signal]
---

# Std Signal

## Purpose and interface

Records a request from outside the program to stop, so the program can finish its current unit of
work before exiting.

- `listen() -> Bool`: starts listening; answers false on a platform with no such signals. Repeat calls
  do nothing after the first.
- `requested() -> Bool`: whether a stop has been asked for. Once true, it stays true.
- `running() -> Bool`: the negation of `requested`.
- `start() -> Bool`: listens, and answers true only when listening is possible and no stop is pending.

The two heard signals are the supervisor's termination request and the interrupt a terminal sends.
The request is only recorded here. The program decides what to do at the next check.

## Grill Log

- **Q:** Why does the module record a stop request rather than acting on it inside a handler?
  **A:** A handler would act at a moment nothing chose, in the middle of any statement. Checking the
  flag between units of work lets the program stop cleanly.
- **Q:** Why does `start` read the flag after listening?
  **A:** A request that arrives between listening and the first check sets the same flag, so it is
  not missed.

## Referenced by

[[Standard Library]]
