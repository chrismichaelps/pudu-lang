---
type: module
path: "@root/bench/request.mjs"
fidelity: Active
domain: "[[Benchmark Guide]]"
subsystem: "[[Benchmark Guide]]"
tags: [module, benchmark, http, service]
aliases: [Request Cost Benchmark]
---

# Request Cost Benchmark

## Purpose

Measure what one request costs end to end, over a real socket, against a service written in Pudu.
The compiler's own speed is measured by the scaling script; this script measures a request arriving
at the service and an answer going back.

## Interface

Usage: `node bench/request.mjs <path-to-pudu> [--requests 300] [--at-once 16] [--keep-alive] [--json]`

The script starts `bench/service/Service.pudu` with the compiler's `run` command, reads the port
the service announces, and issues requests to three routes:

| Route | Measures |
|---|---|
| `/plain` | A fixed reply: socket, request parsing, routing and reply |
| `/json` | A small document built and encoded |
| `/page/pudu` | A template rendered as HTML |

Requests are sent one after another on separate connections (the `Connection: close` shape) and
reported as a median, with the slowest tenth alongside. The `--keep-alive` option measures a run of
requests down one connection as well. The `--at-once` option sets concurrency for the throughput
pass, which is reported separately from the single-request latency.

## Negative Logic (Prohibited Paths)

- No pipelining, so a slow parse is not hidden behind another request's wait.
- No concurrent requests in the latency pass, so a slow handler is not hidden behind another's wait.

## Grill Log

- **Q:** Why three routes? **A:** The cost divides between the socket and parsing, the encoding of a
  document, and template rendering; one figure would not say which to improve.
- **Q:** Why report the median? **A:** A single pause while other work runs moves a mean but not a
  median.
- **Q:** Why measure latency and throughput separately? **A:** A server that hands each connection
  to a worker does not deliver throughput as the inverse of latency.

## Referenced by

[[Benchmark Guide]]
