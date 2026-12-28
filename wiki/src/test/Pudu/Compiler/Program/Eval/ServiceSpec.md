---
type: module
path: "@root/test/Pudu/Compiler/Program/Eval/ServiceSpec.hs"
fidelity: Active
tags: [module, test, eval]
aliases: [Service Spec]
---
# Service Spec

## Purpose and interface

`testServiceEvaluation` runs the service fixtures and requires exact rendered answers from each, with one counterexample per check.

## Coverage

`UsesSharedStore` expects 148: sessions, caches and limits agree between instances of a service. `UsesOidc` expects 70: a sign-in with a provider is checked end to end and keys are renewed. `UsesTyped` expects 33: settings and requests are read as types, with every problem named. `UsesJobs` expects 54: jobs survive a restart, are tried again and are buried at the end. `UsesTestClient` expects 44: an application answers its test client as it answers a connection.

## Grill Log

- **Q:** Which fixtures does the service check now run? **A:** The five fixtures listed under Coverage, each with its expected value.
