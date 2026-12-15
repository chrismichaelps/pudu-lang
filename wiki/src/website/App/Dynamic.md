---
type: module
path: "@root/website/src/App/Dynamic.pudu"
fidelity: Active
tags: [website, application, serverless]
aliases: [website App Dynamic]
---
# Website App Dynamic

The serverless function's application: [[website Edge]], its mediator, kinds, and logger. Its handlers
answer search with the dynamic results view and every package query from the snapshot with GitHub laid
over it, reporting `Live` or `Snapshot` freshness so [[website Web Dynamic]] states the edge cache
policy. A package listing page past the last is `NotYetListed`, which the router serves with the short
missing-package cache.

Resolved Grill Log: the same kinds as [[website App Static]] with different handlers, so one message
vocabulary serves both hosts while each keeps its own data sources.

## Grill Log

- **Q:** Should the dynamic host register its own handlers or reuse the static host's kinds? **A:** It reuses the same kinds with its own handlers, so one message vocabulary serves both hosts while each keeps its own data sources (snapshot with GitHub laid over it).
- **Q:** How is a missing package reported? **A:** A page past the last listing page is NotYetListed so the router can serve it with the short missing-package cache.

## Referenced by

[[website Site]]
