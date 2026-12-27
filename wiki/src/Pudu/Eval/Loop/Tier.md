---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Loop/Tier.hs"
fidelity: Active
layer: 2
tags: [module, runtime, performance, vm]
aliases: [Eval Loop Tier]
---

# Eval Loop Tier

## Purpose and interface

Layer 2 of the loop tiers. It decides which register VM runs a pure loop region and how that region's
results reach the bindings. The helpers moved here out of [[Eval Loop Kernel]] so that the kernel keeps
the region proof and the boxed execution, and the tier sequence has one place.

The helpers are `whenVm`, `tryUnboxed`, `tryTagged`, `writable`, `runTagged`, `runUnboxed`, `commitFinals`,
and `stoppedAs`. The module exports `tryTagged`, `tryUnboxed`, `whenVm`, and `writable`. The other helpers
are used only inside the module.

## Tier sequence

1. `whenVm` returns `Nothing` at once when the run has the register VMs off (`envVm`).
2. `tryUnboxed` takes the machine-word region when every binding is a platform integer, then checks that
   every written name is bound in a frame that can be updated.
3. `tryTagged` takes the tagged region for the rest. It is guarded by the refusal count of
   [[Eval Loop Plan Cache]] for the tagged planner, so a loop the tagged planner has refused too often is
   skipped without reading its bindings.
4. Otherwise the caller plans the boxed kernel or runs the loop itself.

## Tagged attempt

`tryTagged` reads the bindings named in the region, then classifies them together with the extra values the
caller packs after them. Extra values are the range bounds for a range loop. When every value classifies, it
asks [[Eval Loop Plan Cache]] for the plan, keyed by the body span and the kinds, and runs it. When the
bindings do not classify, or the plan is refused, it tallies `vm fallback: <reason>` under `pudu explain` and
returns `Nothing`. The reason comes from [[Eval Vm Tagged Reason]].

## Result commit

A region writes nothing back until it halts. `runTagged` and `runUnboxed` return the final values, and
`commitFinals` writes them into the existing bindings in order. A stop from the region becomes a value or a
diagnostic through `stoppedAs`. A region that returns `Nothing` after its arena passes its cap commits
nothing, and the caller runs the loop the ordinary way.

## Algorithm and invariants

- A tier either returns a runnable action or `Nothing`. It never commits part of a region.
- `writable` checks before running, so a region that would write an unbound name is never started.
- The tagged attempt and the unboxed attempt are tried in the order above and share no state beyond the
  plan cache.
- The fallback tally is made only when a tagged attempt declines, so `pudu explain` reports the reason
  without changing the answer.

## Failures and negative logic

The module does not decide what a loop means. It does not accept a region the planners refused, and it
does not commit values after an abort. A declined tier leaves the bindings exactly as they were.

## Dependencies and consumers

Requires [[Eval Env]], [[Eval Frame]], [[Eval Loop Plan Cache]], [[Eval Loop Unboxed]], [[Eval Value]],
[[Eval Vm Tagged]], and [[Syntax Tree]]. Consumed by [[Eval Loop Kernel]].

## Tier record (#1212)

`LoopTier` names the tiers a loop entry or a function call can run on: `MachineWordVm`, `TaggedVm`,
`TaggedVmFunction`, `BoxedKernel`, and `TreeWalker`. The const table `tierLabels` gives each tier its tally text:
"loop ran: machine-word vm", "loop ran: tagged vm", "function ran: tagged vm", "loop ran: boxed kernel", and
"loop ran: evaluator".

`ranOn` records one loop entry on a tier. It costs nothing unless the run is tallied. `runTagged` records
`TaggedVm`, and `runUnboxed` records `MachineWordVm`, before the region runs. The boxed kernel records its own
tier in [[Eval Loop Kernel]], and the tree walker records `TreeWalker` in [[Eval Loop]].

## Function tier (#1212)

`tryTaggedFunction` runs a call of a closed module function that calls itself, whole, on the tagged VM. It
applies when all of these hold: the closure has no receiver (`closureSelf`) and no type witnesses, it is not
async, the call depth is below `callLimit`, the run has a plan cache (`envVmRun`), and every argument
classifies. The plan comes from [[Eval Vm Tagged Function]] through [[Eval Loop Plan Cache]], keyed by the body
span and the argument kinds. A refused body is kept as refused. Otherwise the tier returns `Nothing` and
[[Eval Call]] runs the call the ordinary way.

A run tallies `function ran: tagged vm`. [[Eval Call]] tries this tier after the machine-word call engine
and before the evaluator.

## Resolved Grill Log

Resolved 2026-12-15, refs #1212.

- **Q:** Why split the tier helpers out of the kernel? **A:** The kernel was growing toward the source-size
  limit, and the tier sequence was spread across it. One module holds the order in which the register VMs
  are tried, so a change to that order is made in one place. The kernel keeps the complete-region proof and
  the boxed execution.
- **Q:** Why keep the tagged attempt's refusal check in this module instead of in the plan cache? **A:** The
  check needs the bindings it has just read, and the tally it writes belongs to the tier that declined. The
  plan cache holds only what the planners decided.
- **Q:** Why record the tier of every loop entry? **A:** A loop that leaves the VM without a fallback reason,
  such as the boxed kernel or a `while let`, was invisible to `pudu explain` and to the tests. A
  `vm fallback:` reason is written only when a tagged attempt declines, so a loop that never tried the VM left
  no trace. The tier tally shows where each entry ran, and the residency spec reads it.
- **Q:** Why keep a refused body's answer in the plan cache rather than planning it on each call? **A:** A
  function called from the evaluator many times would otherwise be planned at every entry. The cache keeps the
  refusal per body span and argument kinds, so a body that never calls itself is planned once and then left to
  the evaluator. Resolved 2026-12-15, refs #1212.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Loop Kernel]] · [[Eval Loop Plan Cache]]

## Carried sums (#1351)

- A loop over a carried sum is attempted on the tagged engine. A sum that is not carried keeps the loop on the evaluator, and `pudu explain` reports the binding that is not carried.

## Declaring scope (#1353)

- `tryTaggedFunction` asks for the plan in the scope where the closure was declared, not in the caller's scope.
- A kept plan is reused only when each recorded nested name still means the same body in its own scope. See [[Eval Vm Tagged Call]].

## Whole-array callbacks (#1357)

- [[Eval Loop Callback]] is layer 3. It builds the loop of `map`, `filter`, and `reduce` as syntax and gives it to `tryTagged`. The tier sequence is unchanged, and a `Nothing` from this tier leaves the call to the evaluator.
- A called body's constants are checked by the plan cache like its inlined callees. See [[Eval Vm Tagged Call]].

## Owner names (#1358)

- `tryTaggedAs` drops a capitalized name that holds nothing from the bindings it reads. Such a name is the module or
  type a path starts with, so it carries no value for the region. The names and values stay aligned. See
  [[Eval Vm Tagged Qualified]].

## Kept inputs (#1363)

- The tier order is unchanged. The tagged attempt receives the names the loop reads from the compiled function, and the arrays it was entered with may be answered from [[Eval Vm Tagged Inputs]].
- The evaluator's path reads its arrays as before. Kept items exist only in the tagged engine's packing.

Resolved 2026-12-25, refs #1363.

- **Q:** Why keep the kept items in the tagged engine only? **A:** The evaluator reads its arrays itself, and a kept copy would be one more value to keep in step with it. Keeping the copies where the engine packs them keeps the two paths apart.

## Returns from the function (#1406)

`runTagged` returns the final values together with the answer of a return. The values are committed first, so the names
the loop wrote are stored, and then, when the region returned, the result is an unwind with the answer. An unwind through
the evaluator's `ReturnUnwind` leaves the function with that value. A stop from the region is unchanged. See
[[Eval Vm Tagged]] and [[Eval Vm Tagged Run]].

## Refusal asked before the arguments (#1424)

`tryTaggedFunction` asks whether the engine refused the body (`refusedAlready`) before it reads the kinds of the arguments.
Reading a long argument's kind walks it, so a body the engine already refused is left alone first, and the walk is not
paid for a refused body. The plan is then made under `unlessRefused`.

Resolved 2026-12-26, refs #1424.

- **Q:** Why ask the refusal first? **A:** A refused body is never lowered, so reading the kinds of its arguments would be
  work with no result.

Resolved 2026-12-26, refs #1425.

- **Q:** Why does an argument with no kind not count as a refusal of the body? **A:** A missing kind says only that this
  call's arguments do not classify. It says nothing about the body, so counting it would refuse the body for later calls
  whose arguments do classify. Such a call returns `Nothing` without a refusal, and a later call with classifying
  arguments is still planned.
