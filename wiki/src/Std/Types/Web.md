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

Compile-time web, HTML element attribute composition, stylesheet composition, HTTP request/response/cookie patches, `Std.Http.Server.Route` handler/middleware/router templates, `Std.Http.Server` limits and config projections, `Std.Http.Server.Guard` CORS policy patches, `Std.Http.Sse` event patches, pagination, query/form serialization, and handler/middleware signature introspection templates.

## Interface

Exports `WithHtmlAttributes`, `WithHtmlChildren`, `WithDestination`, `WithStyleDecls`, `WithStyleSheet`, `WithSelector`, `WithHeaders`, `HttpRequestPatch`, `HttpResponsePatch`, `TextResponse`, `BinaryResponse`, `CookiePatch`, `RouteRequest`, `RouteResponse`, `RouteHandler`, `AsyncRouteHandler`, `RouteMiddleware`, `RouteEntry`, `RouterTable`, `WithRouteContext`, `WithAuthContext`, `RouteRequestPatch`, `PagedResponse`, `CursorResponse`, `HandlerRequest`, `HandlerResponse`, `MiddlewareRequest`, `MiddlewareNext`, `ServerLimits`, `ServerLimitsPatch`, `ServerConfigPatch`, `ReadonlyServer`, `RunningStatus`, `SharingPatch`, `SseEventPatch`, `RouteParamsOf`, `TypedRoute`, `QueryParamsOf`, `EndpointInput`, `SerializedRecord`, `PublicPayload`.

## Governance

- Pure compile-time: expands to flat nominal records and types before resolution and C11 emission.
- Typo-proof and collision-safe: secret removal, server limit projection, and attribute composition inherit `E1070`/`E1071` guarantees.
- Grounded directly in Pudu's `Std.Html`, `Std.Web.Style`, `Std.Http`, `Std.Http.Server`, `Std.Http.Server.Route`, `Std.Http.Server.Guard`, and `Std.Http.Sse` types.
- Annotated with `@since("0.1.5")`.
- Imports: Std.Html, Std.Http, Std.Http.Server, Std.Http.Server.Guard, Std.Http.Server.Route, Std.Http.Sse, and Std.Web.Style. Each template reaches its names through these imports, and a caller needs no import under a fixed alias ([[Template Hygiene]]).
- `RouteEntry`, `RouterTable`, and `TextResponse` are their own types. They do not claim to match the Route or Http types of the same family.
- `TypedRoute` names its `params` record: declare `type Ids = RouteParamsOf[Pattern]` so that the declaration names the nested shape ([[Expand Template]]).
- `WithHtmlAttributes` describes the attribute pairs an `Html.Element` node carries.

## Grill Log

- **Q:** Why separate `Std.Types.Web` from `Std.Types.Ui`? **A:** Desktop, mobile, and terminal UI apps share `Std.Types.Ui` (props, forms, events, async view state) without needing HTML attribute or HTTP server/route types from `Std.Types.Web`.
- **Q:** How do `ServerLimits[Server.Server]`, `WithRouteContext[Session, Route.Request]`, and `HandlerRequest[Route.Handler]` inspect imported `Std.Http.*` types across module boundaries? **A:** The module's own imports bring each type into scope under its alias, and the import pass makes the template's names resolve in this module. [[Template Hygiene]] rewrites those names at export, so the importer needs no alias for them.
- **Q:** How does `RouteParamsOf` name a parameter followed by literal text, as in `/files/:name.json`? **A:** By the identifier after `:`, here `name`; the rest of the segment stays literal. Refs #1169.

## Referenced by

[[Std Types]] · [[Std Types Ui]] · [[ADR-0034-templates-and-extends]]
