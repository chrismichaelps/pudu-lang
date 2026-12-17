---
type: module
path: "@root/test/Pudu/Lsp/SchedulerSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, lsp, scheduler]
aliases: [Lsp Scheduler Spec]
---

# Lsp Scheduler Spec

## Purpose and interface

Concurrency test for the language server scheduler. The reader keeps receiving messages while a request
is blocked on a gate that the test opens. The scenario checks that:

- a cancellation arriving for an active request interrupts it, and the request is answered as cancelled
- a queued request cancelled before it starts is answered as cancelled and never runs
- of several pending document changes with no request between them, only the newest is analysed
- a request queued and cancelled after the changes is answered once the reader has queued everything before it
- a later plain request runs and is answered
- the exit notification ends the session

Every wait is bounded by a five-second timeout, and blocked work is released by a gate rather than by time.
Exports `schedulerProperties`.

## Grill Log

- **Q:** Why are the blocked requests released by a gate rather than a delay? **A:** A delay measures how
  long the scheduler took, which varies by machine. Releasing on a gate makes the state at each step exact,
  so the assertions do not depend on timing.
- **Q:** Why is only the newest of several changes analysed? **A:** An editor sends a change for each
  keystroke, and analysing every intermediate text wastes work on text no one will read. The scheduler
  keeps the latest version and the test asserts that the last value is the one seen.

## Referenced by

[[00-INDEX]]
