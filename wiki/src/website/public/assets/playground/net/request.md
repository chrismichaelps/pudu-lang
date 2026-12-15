---
type: module
path: "@root/website/public/assets/playground/net/request.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, playground, net]
aliases: [Playground Requests]
---

# Playground Requests

## Purpose and interface

- `postJson(url, body, { timeoutMs, cancel })`: posts a JSON body and reads the JSON answer whatever its status.
- `getText(url, { timeoutMs, cancel })`: fetches a page of the site as text.
- `retryAfterSeconds(headers, fallback)`: the retry-after header in seconds, or the fallback.

## Algorithm

Each request has one controller. The timeout and the caller's cancellation both abort it, and the failure kind records which one
happened. The deadline covers the whole answer, including its body. A non-JSON body is an unreadable failure carrying the status.
A page read that is not successful is an unreadable failure.

## Negative Logic (Prohibited Paths)

- Credentials are sent only to the same origin; both request kinds set the same-origin policy.
- A failure without a timeout or cancellation is reported as offline, never as a success with an empty body.

## Grill Log

- **Q:** Why does the deadline include reading the body? **A:** A server that sends headers and then stalls would otherwise hold a request
  open forever, and the reader would see no result.
- **Q:** Why does a refusal arrive as JSON rather than an error status? **A:** The playground answers its own refusals in the same shape as
  its results, so one reader handles both.

## Referenced by

website/public/assets/playground/net/errors · website/public/assets/playground/features/examples
