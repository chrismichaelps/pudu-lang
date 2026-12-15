---
type: module
path: "@root/website/playground/examples/17-http.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example HTTP]
---

# Playground Example HTTP

## Purpose and interface

Defines two handlers, `hello` reading an optional `name` query parameter and `user` reading the
`id` path parameter, and a router built with `Route.routing`. The `ask` function builds a request
value and passes it to `Route.dispatch`, so the routes are exercised without a socket. The example
notes that the playground has no network, so it never serves.

## Grill Log

- **Q:** Why does `ask` construct the request directly? **A:** The playground cannot open a
  listening socket, so dispatching a built request shows the same routing a server performs.
- **Q:** Why is a missing `id` answered with 400 rather than a default? **A:** The `user` handler
  reads the parameter with `Route.param`, which is an option; the `None` arm states the failure.

## Referenced by

website/playground/examples/16-html · website/playground/examples/18-concurrency
