---
type: module
path: "@root/lib/Std/Http/Sse.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, sse, security]
aliases: [Std Http Sse]
---
# Std Http Sse

## Purpose

Hardened WHATWG Server-Sent Events (SSE) serializer and bounded parser, defending against CRLF/NUL response splitting and unbounded line/event DoS (CVE-2026-109924).

## Interface

- `Event`, `Limits`, `SseError`
- `defaultLimits() -> Limits`
- `formatEvent(event: &Event) -> Result[Str, SseError]` — rejects `\r`, `\n`, and `\0` in `id`/`event`, splits multi-line `data` across `\r\n`/`\r`/`\n` with `data: ` prefix per line, and rejects negative `retry`.
- `formatComment(text: Str) -> Result[Str, SseError]` — heartbeat comment safe against newline injection.
- `parseStream(source: Str, limits: &Limits) -> Result[Array[Event], SseError]` — enforces `maxLineBytes`, `maxEventBytes`, and `maxEvents`, and ignores `id:` lines containing NUL per WHATWG spec.

## Resolved Grill Log

- **Q:** Strip or reject `\r`/`\n`/`\0` in `formatEvent` metadata? **A:** Reject with `Err(InvalidField(...))` so callers never silently emit altered IDs or event names.

## Referenced by

[[src/Std/_MOC]] · [[Std Http]] · [[architecture/STDLIB]]
