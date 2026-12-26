---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Loop/PlanCache.hs"
fidelity: Active
layer: 1
tags: [module, runtime, performance, vm]
aliases: [Eval Loop Plan Cache]
---

# Eval Loop Plan Cache

## Purpose and interface

Layer 1 of the loop tiers. It keeps two kinds of answer for the length of one program run: the tagged VM
plan for a loop body, and each planner's refusal of a loop body. A loop entered many times inside one run,
for example from a recursive function, pays the planner once per distinct entry shape instead of once per
entry.

The module exports `Planner`, `cachedPlan`, `refusedAlready`, and `unlessRefused`. [[Eval Loop Tier]] and
[[Eval Loop Kernel]] call it.

## Run identity

The cache is a single store. Each entry carries the `Unique` of the run that wrote it. [[Eval Env]] holds
that identity in `envVmRun`, which [[Evaluator]] sets once per program run. When a different run asks, the
held plans are discarded and the store starts again for the new run. When `envVmRun` is `Nothing`, nothing
is read or written, and every call plans as it would without the cache.

## Tagged plans

`cachedPlan` keys a plan by three things:

- the loop body span,
- the kinds of the names the loop reads, followed by the kinds of the extra values,
- whether the call depth has reached the inlining limit, because that changes the plan.

A plan found under the key is reused only after [[Eval Vm Tagged]] `taggedPlanHolds` confirms that every
callee the plan inlined still resolves to a closure with the same body span. A failed check replans and
replaces the entry. A cached refusal (a plan that was not produced) is returned directly, without a check.

## Refusals

`unlessRefused` counts refusals per planner, loop body span, and the same depth flag. Once a planner has
refused a loop as often as its limit allows in the run, it is skipped without running. The limits live in
a const table:

| Planner | Refusals before it stops trying |
|---|---|
| Unboxed | 1 |
| Boxed | 1 |
| Tagged | 4 |

`refusedAlready` answers whether a planner has refused a body as often as its limit allows in the run,
for the same depth flag. It answers false when there is no run identity. `unlessRefused` is built on it:
when it answers true, `unlessRefused` returns `Nothing` without running the planner, and otherwise it
runs the planner and counts a refusal. A caller that needs the answer before it does other work asks
`refusedAlready` first.

A planner's answer is counted only when it is a refusal. A successful plan is never skipped by this count.

## Algorithm and invariants

1. With no run identity, call the planner directly.
2. Read the store. If the held run is this run and the tagged key is present, reuse a plan after the
   inlined-callee check, or a cached refusal.
3. Otherwise plan, record a successful answer or a refusal under the key, and return the answer.
4. A refusal skipped by its limit returns `Nothing` without consulting the planner.

Every entry is written atomically. A cache hit never changes the answer the planner would give for the same
body, kinds, and callee bindings, so the cache only removes repeated planning work.

## Failures and negative logic

The cache does not decide whether a loop may run in a register VM. It only remembers what the planners
already decided in this run. A stale plan is rejected by the callee check, not trusted. A refusal kept too
long costs speed for the rest of the run, never a different answer. No store survives a run, and no entry
is shared between runs.

## Dependencies and consumers

Requires [[Eval Env]] (`envVmRun`, `envDepth`, `callLimit`), [[Eval Vm Tagged]] (`TaggedKind`,
`TaggedRegion`, `taggedPlanHolds`), and the source span type of the loop body. Consumed by [[Eval Loop Tier]] and [[Eval Loop Kernel]].

## Resolved Grill Log

Resolved 2026-12-15, refs #1212.

- **Q:** Why keep the plans per run and not in one global store? **A:** A plan depends on the program's
  closures. Two runs can bind the same loop body span to different functions, so a store that outlived the
  run could hand one program a plan built for another. Keying the store by the run identity makes the
  cache a pure function of the run.
- **Q:** Why revalidate the inlined callees when the key already matches? **A:** A generic function called
  with a different closure reuses the same loop span and the same kinds. The key cannot see the callee,
  so the plan records each inlined name with its body span and the check confirms those names still resolve
  to the same closure body.
- **Q:** Why a refusal limit, and why 4 for the tagged planner? **A:** A loop entered thousands of times from
  recursion paid the planner on every entry, even though the refusal never changed. A single refusal is
  enough for the unboxed and boxed planners, which depend only on the body. The tagged planner also depends
  on the kinds it is entered with, so it gets four tries before it stops, which lets a loop that refuses
  for one shape still run for another.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Loop Kernel]] · [[Eval Loop Tier]]
