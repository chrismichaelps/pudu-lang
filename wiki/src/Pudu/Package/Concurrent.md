---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Package/Concurrent.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, packages, concurrency]
aliases: [Package Concurrent]
---

# Package Concurrent

## Purpose and interface

`forConcurrently limit items work` runs each item on its own thread with at most `limit` at once (`concurrentLimit` is 8), answers the results in item order, and re-raises an item's exception in the caller only after every item finished, so no thread outlives the call.

`inOrderConcurrently limit items work present` runs `work` on each item with the same bound and
thread model, and calls `present` on each result in item order, as soon as that result and every
result before it are known. It returns `present`'s results in item order. If an item's `work` throws, that exception is raised in the caller at that item, after the
earlier items were presented. Later items are not waited for by this call, so their threads may still
be running when it raises.

`Asking` answers questions named by a key, each asked once. `newAsking work` holds the work that answers a key; `begin` starts a question in the background; `await` returns its answer, starting the question first if it was not begun; `stop` ends the questions still running. A question whose work threw raises that exception at `await`. Questions share the bound `concurrentLimit`. An `await` on a question that `stop` ended does not return.

See [[architecture/PACKAGES]].

## Grill Log

- **Q:** Unbounded threads? **A:** No, a semaphore of 8. _Rationale:_ each git fetch is a process and each copy holds open files. _Rejected:_ one thread per dependency.
- **Q:** Cancel the rest on the first failure? **A:** No, wait for all. _Rationale:_ a half-written checkout is discarded by its staging rename anyway, and waiting keeps the call free of stray threads. _Rejected:_ async cancellation.

- **Q:** Why does `inOrderConcurrently` not wait for later items on a failure? **A:** Its callers present results as they arrive, so the failure must surface at its item, after the earlier output. _Rationale:_ the work it runs is a whole program per file, and the caller stops at the failure. _Rejected:_ waiting for every item before raising, which would hide earlier output behind later work.

Resolved Grill Log: behaviour covered by `test/Pudu/PackageSpec.hs`.

## Referenced by

[[Cli Judge]] · [[src/Pudu/_MOC]]
