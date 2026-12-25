---
date: 2026-12-24
topic: call-traces-and-reload
from_role: Architect
to_role: Builder
status: READY
scope: "Pudu/Eval/Concurrent.hs, threadReport"
tags: [handoff, runtime, diagnostics, reload]
---

# Handoff — Call traces and reload

## Done

| Issue | PR | Slices | Effect |
|---|---|---|---|
| #1336 | #1338 | 1 | Interpreter call traces for `run`, `test` and `explain`; `Std.Concurrent.attemptTraced`; the server's failed-handler log records the place of the failure |
| #1335 | #1339 | 1 to 3 | The watcher keeps the listening sockets, checks before stopping, restarts only for sources in use; the page shows errors |

## Remaining for #1336

- Place of a failure inside a started thread that is joined.
- Native traces.
- A debugger command.
- Editor protocol.
- Line information in native builds.

## Remaining for #1335

- State kept between starts.
- Replacing styles in place in the standard client.
- Serving a directory of static pages with reload.
- Reusing the watcher's compile in the started process. Measured on 2,000 modules: the first start went from 4.5 s to 5.9 s, and the watcher's memory from 189 MB to 331 MB.

## Exact next action

Make `joinThread` keep a failure's place beside its message, in `threadReport` and the thread slot of `Pudu/Eval/Concurrent.hs`, and expose it as `Std.Concurrent.joinTraced`.
