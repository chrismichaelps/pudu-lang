---
type: module
path: "@root/website/src/Test/Playground.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "website/_MOC"
grammar: "[[grammar/pudu]]"
tags: [website, test, playground]
aliases: [Playground Test]
---

# Playground Test

## Purpose and interface

Executable test suite for the playground. `main` returns the exit status of `Test.report` over a suite of
87 assertions, run with `Test.run`.

The assertions cover:

- Program acceptance: comments, CRLF line breaks, module naming, size bounds, traversal, and blank input.
- Output bounds: cuts that keep UTF-8 characters whole, and output that is not text.
- Wire format: finished, timed-out, refused, and unavailable outcomes round-trip; a non-outcome decodes to none.
- Memory and admission: a program run once is answered from memory, timeouts are not remembered, and a gate
  admits its allowance then makes the next reader wait.
- Routes: pages, example pages and indexing, form and API posts, cross-site refusals, rate limits, and the
  switched-off playground.
- Language server conversation: framed messages, trigger context, and answers read from the transcript.
- Remote runner: busy, throttled, garbage, and unreachable responses, and the runner's secret.
- Sandbox: a hello program, output and deadline bounds, and refusal when isolation is unavailable.
- Native runs: refusal when the playground does not offer them, at the service and at the sandbox, and passing one on when it does, where the passed-on run must succeed.

Sandbox runs use the script at `website/playground/sandbox.sh` with isolation set to `none`, and the
compiler named by `PUDU` or `pudu`.

## Grill Log

- **Q:** Why is isolation off in this suite? **A:** The suite runs on developer machines and CI hosts alike,
  where namespaces are often unavailable. The isolated path is exercised by the runner image instead.
- **Q:** Why must a timed-out run not be remembered? **A:** A timeout depends on load, not on the program.
  Remembering it would refuse a program that would finish on a second attempt.

## Referenced by

website/_MOC · [[Playground Runner]]
