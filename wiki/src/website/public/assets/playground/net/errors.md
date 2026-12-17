---
type: module
path: "@root/website/public/assets/playground/net/errors.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, net]
aliases: [Playground Request Errors]
---

# Playground Request Errors

## Purpose and interface

- `FAILURE`: the four kinds of request failure: cancelled, timed out, offline, and unreadable.
- `RequestFailure`: an error carrying the kind and the HTTP status (zero when there was none). Its `cancelled` getter is true for a
  cancelled request.

## Negative Logic (Prohibited Paths)

- A cancellation is never reported to the reader as a failure; callers check `cancelled` and stay silent.

## Grill Log

- **Q:** Why separate offline from unreadable? **A:** An unreachable service and an answer that is not JSON need different messages to the
  reader, and the run feature shows each one.
- **Q:** Why does an error carry the status? **A:** A too-many-runs answer is recognised by its status, so the run feature can show that
  specific message.

## Referenced by

website/public/assets/playground/net/request · website/public/assets/playground/features/run
