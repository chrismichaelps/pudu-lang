---
type: decision
status: ACCEPTED
date: 2026-12-04
tracking: "#1116"
tags: [decision, modules, packages, release]
aliases: [ADR-0033, ADR-0033-ark-on-its-own-branch, ADR-0033 Ark on its own branch]
---

# ADR-0033 — Ark on its own branch

## Context

The next release must not ship the engine namespace or expose its API. The engine needs months more work before its library, examples and tests can be held to a release bar, so keeping it on dev would make every release carry unfinished surface.

## Decision

The engine's library, examples, fixtures, tests, benches, layer scripts and wiki pages live on the long-lived `ark` branch, cut from dev at 2a75a6b66. Dev and main ship only `Std`. `test/shipped-namespaces.mjs` fails if a second namespace returns, as described in test/shipped-namespaces.

This supersedes [[ADR-0025-integrated-engine-namespace]].

## Consequences

### Positive

- The release surface is one namespace, and its API is the only one that carries lifecycle promises.
- The engine can change shape on `ark` without a release decision for each step.

### Negative

- Engine work continues on `ark`, and that branch merges dev in to stay current with shared contracts.
- Returning the engine to dev is a new decision that edits `SHIPPED` and the two policy lines.

## Alternatives considered

1. **Keep the namespace on dev behind an unstable marker.** Rejected. An unstable marker still ships the code and its refusals, and the next release would carry unfinished surface.
2. **Delete the engine.** Rejected. The work is months from done and remains the reference for the engine's design.

## Referenced by

[[decisions/_MOC]] · test/shipped-namespaces · [[ADR-0025-integrated-engine-namespace]] · [[Compiler Library]]
