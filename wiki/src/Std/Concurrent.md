---
type: module
path: "@root/lib/Std/Concurrent.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, concurrency]
aliases: [Std Concurrent]
---
# Std Concurrent

`forget` releases a completed task registration. It refuses active tasks and invalidates subsequent
joins. Repeatable joins retain their contract before forgetting. Resolved Grill Log: forgetting is
explicit and never detaches live work.
## Purpose
Expose runtime threads as joinable task handles for blocking host work.
## Interface
Exports start, replayable join, completed-task forgetting, join-all, parallel execution, contained
actions and duration-based sleep results.
## Governance and algorithm
Every started task has a runtime token and an observable join result; worker failure becomes
`ConcurrentError`. This host-thread surface does not redefine Pudu async task-tree semantics.
## Grill Log
- **Q:** Treat these handles as detached fire-and-forget work? **A:** No. _Rationale:_ unjoined work
  leaks lifetime and failure. _Rejected:_ silent thread exceptions; claiming scheduler fairness.
## Referenced by
[[src/Std/_MOC]] · [[Eval Concurrent]] · [[architecture/SEMANTICS]] · [[Std Concurrent Future]] · [[Std Concurrent Cancel]] · [[Std Concurrent Pool]] · [[Std Concurrent Coordinate]] · [[Std Concurrent Retry]] · [[Std Concurrent Scope]] · [[Uses Concurrent]] · [[Uses Concurrent Futures]] · [[Uses Concurrent Coordination]]

## Bounded batch execution

parallelBounded(actions, workers) starts at most min(workers, actions.length) threads; a shared
atomic counter assigns each action index once. forEachBounded applies the same scheduler to
values through action closures. Invalid worker counts return Other before starting work; empty
batches succeed for a valid count. Each started worker is joined, including after a later start
failure. Join errors follow worker-start order. Failed actions can abort their worker; remaining
workers continue claiming work, and join reports the failure. Completion is not claimed after
any start/join failure. There is no cancellation, deadline or guaranteed action completion order.
All actions execute at most once per call; these functions do not retry failures.

`parallel`, `parallelBounded`, `forEachBounded`, `mapBounded` and `mapResultBounded` release
everything they create before answering, on success and on every failure path: each started
thread is joined in start order and then forgotten, the claim counter's mutex and cell and the
claim-failure cell are disposed, and every result slot is read and then disposed. Calling them
every frame or request therefore keeps live memory flat; before this, each `mapBounded` call over
four items left about 118 KB in the runtime's stores.

Resolved Grill Log: release inside the helpers rather than asking callers to, because the cells,
counter and thread records are never visible to the caller. Futures, pools and coordination
primitives are different: the caller holds them and they outlive the call.

Resolved Grill Log: use a counter rather than a blocking producer queue so failed workers cannot
strand a producer on queue admission. Input closures still occupy O(n) storage; concurrency and
retained task handles are O(min(n,workers)). Workers stop through typed counter failures rather
than silently repeating an index. No tests, builds or reviews run.

## Bounded parallel mapping

mapBounded(items, workers, transform) applies a transform with at most min(workers, items.length)
concurrent threads, populating preallocated indexed synchronization cells to guarantee results are
collected in exact input order regardless of task completion timing. Unwritten slots or worker
panics surface as typed ConcurrentError. mapResultBounded evaluates fallible transforms, returning
the first application error in input order while retaining host ConcurrentError observation.

Resolved Grill Log:
- **Q:** How are results ordered without sorting or synchronization contention? **A:** Each item is
  assigned an isolated slot cell before thread scheduling. Workers write strictly to their own slot
  index; results are gathered sequentially from slot 0 to N-1 after joinAll.
- **Q:** How are fallible transforms handled? **A:** Both pure and fallible mapping are supported:
  mapBounded collects arbitrary typed values U, while mapResultBounded unpacks Result[U, E] to
  preserve the first typed failure in input order.

## Containment

`contain(action)` runs an action on a thread of its own and joins it, so a crash inside the action is
answered as `Failed` instead of ending the caller. Every waiting construct in the concurrency modules
puts caller code behind this boundary, so a crash can neither leave a future unsettled nor keep a
lock or a permit. The private task registration is forgotten after joining, on success and failure.
Resolved Grill Log: containment owns its task and retains the join result before releasing it.

## Contained attempts with a place (#1336, since 0.1.6)

`attemptTraced(action)` runs an action as `attempt` does and answers `Result[(), Failure]`. `Failure`
is a record of `reason`, the `ConcurrentError` that `attempt` answers, and `place`, a text. The place
names where the failure happened and the calls it passed through, as lines for a log. It is empty
when the run does not know them, as in a native program. `attempt` itself is unchanged.

## Cancellation and deadlines

Threads cannot be interrupted: the runtime has no primitive that stops a running or blocked thread.
Cancellation is cooperative, through [[Std Concurrent Cancel]] tokens that work checks between steps
and waits through; [[Std Concurrent Future]] builds races and deadlines on them, and
[[Std Concurrent Pool]], [[Std Concurrent Coordinate]], and [[Std Concurrent Retry]] complete the
concurrency layer.

Resolved Grill Log:
- **Q:** Describe preemptive `cancel`, `scope`, and `withDeadline` here? **A:** No. _Rationale:_ an
  earlier revision of this page recorded them, but no implementation ever existed; the page states
  what the runtime and library do. _Rejected:_ documenting unimplemented contracts.
- **Q:** Why a thread per contained action? **A:** A crash is only visible to whoever joins the
  thread it happened on. _Rejected:_ running caller code on the thread that must report its outcome.
- **Q:** Why a second builtin, `attemptTracedAction`, and why is the place text rather than a span?
  **A:** Programs compare and print the message that `attempt` answers, so changing its payload would
  break them. `attemptTracedAction` answers the message with the place beside it, and `attemptTraced`
  maps that pair into a `Failure`. The place is text because the program only reports it. A span would
  need the sources, which only the runner holds, so the runner resolves the position and hands the
  program a finished line. _Rationale:_ the existing answer stays as it is, and the program never
  needs the sources. _Rejected:_ changing `attempt` to answer a record; a span carried into the program.
