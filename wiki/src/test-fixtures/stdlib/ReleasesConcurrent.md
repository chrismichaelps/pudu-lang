---
type: module
path: "@root/test-fixtures/stdlib/ReleasesConcurrent.pudu"
fidelity: Active
aliases: [Concurrent Release Fixture]
tags: [module, test, concurrency]
---
# Concurrent Release Fixture

Runs a number of rounds given as its last argument; the argument before it selects the path.
`ok` maps four items with `mapBounded` on four workers and checks the order-preserving result;
`fail` maps items whose transform panics on one, requiring a `Failed` result every round;
`parallel` runs four actions through `parallel`. Prints `rounds <n>` when done. Live memory must
not grow with the round count on any path.

## Grill Log

- **Q:** Why must live memory stay flat as the round count grows? **A:** A worker or channel that kept per-round state would grow with the round count. The gate checks that it does not.
- **Q:** Why run three paths? **A:** Success, a panicking transform and parallel actions each release their resources differently, so each path is exercised.

## Referenced by

[[Concurrent Release Gate]] · [[Std Concurrent]]
