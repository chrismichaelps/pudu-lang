---
type: module
path: "@root/examples/fullstack/Main.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Http]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, fullstack, routing]
aliases: [Fullstack Main]
---

# Fullstack Main

## Purpose and interface

Entry module for the task-board example. `main` opens an in-memory SQLite database, runs the schema migration,
seeds four tasks, and listens on `127.0.0.1` at the port given as the first argument (default 8080). The
`routes` function maps each URL to a handler in `Web.Tasks` or `Api.Tasks`. Unmatched paths fall through to a
404. The module holds no logic of its own: it names which URL reaches which handler and nothing else.

## Grill Log

- **Q:** Why use an in-memory database for the example? **A:** `sqlite::memory:` needs no file, so each
  run starts from the seeded state and nothing is left on disk.
- **Q:** Why does the server stop after 100000 requests? **A:** `Server.run` is given a request budget,
  so the example process exits on its own after a bounded amount of traffic.

## Referenced by

examples/README · [[Api Tasks]] · [[Web Tasks]] · [[Service Commands]]
