---
type: module
path: "@root/lib/Std/Trace.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, observability, trace]
aliases: [Std Trace]
---
# Std Trace

## Purpose

W3C Trace Context Level 1 (`traceparent`) generation, parsing, formatting, and child span creation.

## Interface

- `Context`, `TraceError`
- `parseTraceparent(header: Str) -> Result[Context, TraceError]` — rejects version `ff`, non-lowercase hex, all-zero `traceId`/`spanId`, and control/CRLF injection.
- `formatTraceparent(ctx: &Context) -> Str`
- `newTrace(sampled: Bool) -> Result[Context, TraceError]` — CSPRNG trace & span IDs via `Random.secureBytes`.
- `childSpan(parent: &Context) -> Result[Context, TraceError]`

## Resolved Grill Log

- **Q:** Accept uppercase hex in `traceparent`? **A:** No — W3C Trace Context §3.2 requires lowercase hex only.

## Referenced by

[[src/Std/_MOC]] · [[Std Log]] · [[architecture/STDLIB]]
