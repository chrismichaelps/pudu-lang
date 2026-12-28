---
type: module
path: "@root/website/src/Main.pudu"
fidelity: Active
tags: [website, entrypoint]
aliases: [website Main]
---
# Website Main

The local server's entry point. `main` loads configuration with `Config.load`. A configuration that
cannot build a logger is reported as one line on standard error (`unconfigured`) and returns `1`.
Otherwise the logs are built from the log settings, `Site.load` runs, and `StaticApp.assemble` builds the
application from the loaded site. A load or assembly failure is written through the request logger as a
fatal "site could not start" line and returns `1`.

`serve` binds the listener with `Server.start` and logs the bound address. When the playground is
enabled it also logs the runner in use. The router is built from `Web.routes` with a request limit of
`65536` bytes and a body limit of `settings.playground.sourceBytes * 4 + 65536`. It is wrapped with the
asset middleware, which names the site's assets with `app.site.assetVersion`, and the access-log
middleware of [[website Web Access]].

When `LiveReload.fromEnvironment` finds a watch, the server logs the start it is serving and adds
[[website Web LiveReload]] middleware. Without a watch the routed server is served unchanged. The
server runs with `settings.connections`. When it stops, the listener is stopped and the request logger
is closed, and the result is `0` on a clean stop or `1` on an error.

`fail` and `unconfigured` are the only places a startup problem is printed, so every problem reaches the
operator through one [[website Error]] line.

Resolved Grill Log: fail before binding when catalogue or configuration is invalid; always stop a
listener that started.

## Application and logging

Assembles [[website App Static]] once, serves its routes with [[website Web Access]] as middleware,
and writes its startup events through [[website App Logging]]. Settings too wrong to build a logger
from are still written plainly to standard error.

## Grill Log

- **Q:** When does the local server refuse to start? **A:** Before binding, when the catalogue or configuration is invalid.
- **Q:** Is a started listener always stopped? **A:** Yes; listener cleanup is owned here so a listener that started is always stopped.

## Referenced by

[[website Site]]
