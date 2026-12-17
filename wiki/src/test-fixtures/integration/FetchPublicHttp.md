---
type: module
path: "@root/test-fixtures/integration/FetchPublicHttp.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, integration, http, tls]
aliases: [Fetch Public Http]
grammar: "[[grammar/pudu]]"
---

# Fetch Public Http

## Purpose and interface

Integration check that runs the client path against public servers outside this repository. `main`
runs four verifications in order: an HTTPS fetch of the reserved example domain, an HTTP fetch of the
same domain, a JSON fetch from a public placeholder API with three field checks, and a TLS
send and receive timeout sequence that expects the connection to close. Each failing stage returns
its own exit code, from `10` through `43`, so a scheduled run identifies the failing stage.

## Grill Log

- **Q:** Why use a reserved documentation domain as the main target? **A:** The module comment states
  the domain is reserved by IANA, so the check does not depend on an application API or on data that
  changes during normal operation.

## Referenced by

[[Testing]]
