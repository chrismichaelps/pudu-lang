---
type: module
path: "@root/lib/Std/Types/Web.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.78
depth_status: DEEP
tags: [module, std, types, template, web]
aliases: [Std Types Web]
---

# Std Types Web

## Purpose

Compile-time web, HTML element attribute composition, HTTP route request/response envelopes, pagination, query/form serialization, and handler signature introspection templates.

## Interface

Exports `WithHtmlAttributes`, `WithHtmlChildren`, `WithDestination`, `WithStyleDecls`, `WithStyleSheet`, `WithSelector`, `WithHeaders`, `RouteRequest`, `RouteResponse`, `PagedResponse`, `CursorResponse`, `HandlerRequest`, `HandlerResponse`, `EndpointInput`, `SerializedRecord`, `PublicPayload`.

## Governance

- Pure compile-time: expands to flat nominal records and types before resolution and C11 emission.
- Typo-proof and collision-safe: secret removal and attribute composition inherit `E1070`/`E1071` guarantees.
- Annotated with `@since("0.1.5")`.

## Grill Log

- **Q:** Why separate `Std.Types.Web` from `Std.Types.Ui`? **A:** Desktop, mobile, and terminal UI apps share `Std.Types.Ui` (props, forms, events, async view state) without needing HTML attribute or HTTP route types from `Std.Types.Web`.

## Referenced by

[[Std Types]] · [[Std Types Ui]] · [[ADR-0034-templates-and-extends]]
