---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/App/Otlp.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, app, telemetry, tracing]
aliases: [Std App Otlp]
---

# Std App Otlp

## Purpose and interface

Sends finished spans from `Std.App.Trace` to an OpenTelemetry-compatible collector as JSON over
HTTP.

- `type Exporter = { endpoint, service, headers, deadlineMillis }`; `exporter(service)` defaults
  to `http://localhost:4318/v1/traces` with a 5000 ms deadline.
- `trait Configuring` with `sendingTo`, `carrying` (adds a header) and `within`.
- `type ExportError = Unreachable(Str) | Refused(Int, Str) | NothingToSend`.
- `document(base, spans)` builds the JSON document; `render` encodes it as text.
- `send(base, spans)` posts the document and answers the number of spans sent.
- `exportable(spans)` keeps spans that are complete and recorded.
- `explain(reason)` gives a message for a person to read.

## Grill Log

- **Q:** Why is a span with no end time left out rather than sent with one?
  **A:** A guessed end time would be read as a measurement, so an unfinished span is omitted.
- **Q:** Why are times sent as text?
  **A:** Nanosecond timestamps do not survive a JSON number, since a binary float drops the low
  digits, and those digits carry the duration.
- **Q:** Why JSON rather than protobuf over gRPC?
  **A:** Both are defined by the same specification and every collector reads both. JSON can be
  read directly while a service is being wired up.

## Referenced by

[[Standard Library]]
