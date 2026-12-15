---
type: module
path: "@root/test-fixtures/language/AsyncLambda.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, async]
aliases: [Async Lambda]
---

# Async Lambda

## Purpose and interface

Executable fixture for the short spelling of an asynchronous function literal, `async |n| n + 1`. Its
`main` is `async` and awaits `increment(41)`, so the program returns 42 only if the short spelling
yields a cold task that the call site awaits.

## Grill Log

- **Q:** Does the short async spelling mean the same as the long `async fn` literal? **A:** Yes. The
  file's doc comment states both spellings share cold-task and await semantics, and the fixture
  exercises the short form alone.

## Referenced by

[[architecture/SEMANTICS]]
