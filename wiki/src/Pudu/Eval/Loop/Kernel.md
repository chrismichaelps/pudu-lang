---
type: module
path: "@root/src/Pudu/Eval/Loop/Kernel.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Loop Kernel]
---

# Eval Loop Kernel

## Purpose and interface

`pureLoop` attempts a kernel for a pure while-expression subgraph.
It first offers eligible pure integer loops (including local `let` bindings,
`if`/`else` expressions, and bounded inlineable pure `Int` calls) directly to
[[Eval Loop Unboxed]] for zero-allocation C11 register-VM execution, falling
back seamlessly to the boxed kernel when unsupported syntax or non-`Int`
initial values appear. Captured, proven MultiMap forwarding closures, the two
primitive builtin tags, and closed pure module functions are admitted calls in
the boxed kernel; no call is required. Return Nothing for unsupported syntax;
otherwise an Evaluator Value executes the kernel. This is a shared intrinsic
optimization in both evaluation modes, not a mode override or use of the
general compiled-body cache.

## Algorithm and invariants

Plan literals, bare names, identity borrow, unary/binary scalar operations,
assignment to bare bindings, blocks with expression statements only, and if.
Index expressions evaluate their receiver before their index and delegate to the
shared readIndex boundary. An index read blames the index subexpression's span, as the
evaluator does. They cannot call user code or observe deferred writes.
Operators delegate to existing applyUnary/combine/expectBool helpers; logical
operators preserve short-circuiting. MultiMap calls require the existing proof
and exactly three arguments. A bare module function may instead pass the closed
body proof below. Effects, lending, declarations, transfers and nested loops
remain excluded. Record construction/member reads are admitted only inside
closed bodies, whose names can only be parameters.
Module callees are resolved once
only when their first segment is unshadowed; assignments cannot target any callee
prefix. Snapshot referenced bindings into temporary runtime slots. Reads/writes
use these local slots, preserving left-to-right evaluation; immutable MultiMap
values and original snapshots remain ordinary values. On successful exit write
only assigned bindings back into their original frames. An abort exposes no state.
Keep the original while condition span for Bool refusal and the existing constant
step-limit boundary. Native wrapper calls retain closure tally and call-depth
entry/exit with their original call and inner primitive spans.

## Failures and negative logic

Unsupported or unresolved regions use the existing loop evaluator. No source
name, benchmark size, key distribution or loop trip count enables the kernel.
No public collection mutation, skipped occurrences, changed workload, or source
rewriting. Effects/callbacks/transfers cannot observe deferred local writes because
these constructs are outside the kernel's admitted region.

## Dependencies and consumers

Requires [[Eval Env]], [[Eval Frame]], [[Eval Match]], [[Eval MultiMap]],
[[Eval Operator]], [[Eval Place]], [[Eval Value]], [[Syntax Tree]], [[Syntax Name]],
[[Eval Loop Unboxed]] and GHC runtime arrays.
Consumed only by [[Eval Loop]].

## Grill Log

- **Q:** Require a MultiMap call in a fully pure scalar subgraph? **A:** No.
  _Rationale:_ the complete-region proof already excludes every observing effect,
  callback, declaration and transfer. Requiring an unrelated primitive leaves
  scalar loops repeating the same safe name/dispatch work. Every primitive call
  still requires the captured primitive proof; closed functions require the
  separate complete-body proof below. _Rejected:_ admitting
  arbitrary functions, benchmark recognition, or partial planning/execution.
- **Q:** Match the supplied benchmark's exact loop? **A:** No; admit the stated
  expression grammar independently of loop size, condition, integers or names.
- **Q:** Change arithmetic or constant-folding policy? **A:** No; use shared
  operators and the original iteration refusal with the same threshold.
- **Q:** Let unsupported behavior run partway through a kernel? **A:** No; validate
  the complete region before any execution and fall back as a whole.
- **Q:** Mutation of collection values? **A:** No; only lexical variable slots are
  written, as in the existing compiled frame. Collection updates stay persistent.

## Tuple parts and array items (#1408, #1409)

A member read in a loop goes through `readMemberValue`, so the loop engine follows the member name the evaluator follows: a member carrying a trait is that trait's method, and a plain built-in name is the built-in (#1409).

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[src/_MOC]] · [[Eval Loop]] · [[Eval MultiMap]] · [[Eval Loop Unboxed]]

## Tier record (#1212)

`execute` records its tier before it runs: `MachineWordVm` when the machine-word region applies to every
binding, and `BoxedKernel` otherwise. The record is taken before the run, so a region that ends in a
diagnostic is still counted under the tier it ran on. See [[Eval Loop Tier]].

## Static dispatch allocation

[[Eval Loop Step]] replaces boxed Yield/Stop outcomes inside the complete region
with a strict unboxed success/refusal channel. Keep the existing whole-region
admission, operator delegation, spans, call tally, scratch ordering/cleanup and
final lexical commit. Only the outer region converts to an ordinary IO result.
Resolved Grill Log: measured loop dispatch allocates gigabytes across scalar and
collection workloads. Test the representation independently of new syntax or
call admission and accept it only with unchanged-workload allocation evidence.

Resolved Grill Log: indexing is a pure shared primitive, so its mere presence must
not reject an otherwise proven whole region. Include receiver/index reads in the
layout. Retain receiver-before-index writes, short-circuiting, the exact error
span and complete fallback for any unsupported child. Validate actual admission,
not only final values that the ordinary walker could also produce.

Prepare statement sequencing and three-argument forwarding once per eligible
region. Identity borrow/dereference nodes reuse their operand code. Bool results
are read directly, with shared expectBool reserved for refusal; integer operators
are selected once with shared checked-result and generic fallback semantics.
Resolved Grill Log: remove transient IO-action/argument-list spines, preserving
left-to-right execution, short-circuiting and every source span.

## Shared compile-time boundaries

[[Compile Time Limits]] supplies the existing depth/iteration constants to both
evaluation and derive residualization. Runtime loop policy and thresholds remain
unchanged. Resolved Grill Log: one phase-neutral declaration prevents nested
compiler expansion and ordinary constant evaluation from drifting apart.

## Dependency layers

```mermaid
flowchart LR
    syntax[While syntax] --> proof[Complete region proof]
    proof --> locals[Loop binding slots]
    proof --> closed[Closed parameter layout]
    closed --> scratch[Temporary call slots]
    locals --> shared[Shared operators and access]
    scratch --> shared
    shared --> commit[Original frame writes]
```

While syntax → complete expression plan → temporary lexical slots → shared
scalar/primitive semantics → original-frame commit. Unsupported syntax returns
to the ordinary tree/compiled loop as a whole. The native-call presence bit is
removed from Plan because eligibility no longer depends on it. No value shape,
call proof, diagnostic, step policy or persistent collection representation changes.

Resolved Grill Log: the dependency cut removes repeated syntax/name work only
after all observable boundaries are excluded. Validate success, short-circuit,
condition writes, overflow, bounded constant refusal and effect/transfer fallback.

## Closed function proof and scratch lifetime

Records profiling identifies closure entry and parameter-frame setup as repeated
work beneath loop syntax. Planning a bare, unshadowed module callee admits only
a captured synchronous function with no receiver, defaults or exclusive
parameters, unique parameter names and exactly the supplied arity. Every body
name must resolve in its parameter-only layout. The complete body permits the
existing scalar grammar, expression-only blocks/if, immutable record construction
and member reads. Calls, assignments, declarations, lambdas, transfers and all
other syntax reject the entire loop plan. Free values and recursion therefore
cannot cross the proof boundary. The original MultiMap proof remains separate.

One scratch region follows the loop's binding slots; its size is the maximum
admitted call arity. Evaluate every argument left to right to ordinary immutable
values before installing any parameters. An argument may itself contain an
admitted call: it finishes and releases scratch before the enclosing call writes
its complete argument list. Closed bodies cannot call or create captures, so
scratch cannot escape or be overwritten during the body. Clear each parameter
slot on success and refusal to avoid retaining a previous argument across turns.
Record tags/field order and shorthand use the same erased representation as the
ordinary evaluator; access and arithmetic use shared diagnostic helpers/spans.

Retain the closure-call tally after argument evaluation and the original depth
refusal at the call span. A body with no calls need not materialize a deeper Env:
no admitted operation reads depth. Member dispatch uses the run's shared method
and variant tables, which withCaptured does not replace. Parameter references
use scratch, and free references are rejected, so changing capture frames is
unnecessary. A bare module callee is immutable; writes to its prefix reject the
whole plan. Local/receiver/qualified non-primitive calls retain ordinary dispatch.

Resolved Grill Log:
- **Q:** Treat an effect-free signature as sufficient? **A:** No; prove the
  complete body syntax and every name against its parameter layout.
- **Q:** Install parameters while arguments are still running? **A:** No; nested
  argument calls share scratch, so finish all arguments first.
- **Q:** Keep scratch values until loop exit? **A:** No; clear them after every
  body result to preserve argument lifetime without retaining large values.
- **Q:** Generalize to recursion, callbacks or captured free values? **A:** No;
  these need independent context/depth/observation proofs and stay on fallback.
- **Q:** Bypass errors or call counting? **A:** No; retain the same call boundary,
  operator/access helpers and source spans, and compare an ordinary-call oracle.

The first normal paired run measures Records at 547 ms tree versus 1,688 ms
before, but generic argument-list results add about 40 ms to MultiMap. Prepare
zero/one/two/three-argument sequencing once and invoke its consumer directly;
larger arities retain the general ordered list path. Record field construction
uses the same consumer boundary. Resolved Grill Log: eliminate intermediate
argument-result wrappers, preserving complete evaluation before parameter writes.

## Machine-word region execution

After the complete-region proof and the writability check pass, the same
planned region is offered to [[Eval Loop Unboxed]]. It is used only when the
condition and body plan entirely into the platform-signed integer grammar and
every snapshot binding is a platform `Int`; then slots are unboxed 64-bit
elements and the boxed kernel's per-scalar `Value` traffic disappears.
Otherwise the existing boxed execution runs, so admission, diagnostics,
commit order, the constant step-limit boundary and abort behavior are
unchanged. Resolved Grill Log: measured ticky attribution puts all Loop cost
and 38% of MultiMap cost in this file's boxed scalar path; the representation
cut is confined to regions whose full semantics are already proven, and a
runtime initialization mismatch demotes to the boxed path after the same
checks. Rejected: recognizing benchmark names or sizes, relaxing the proof, or
producing any different diagnostic.

Measured on GHC 9.10.3/aarch64: the scalar Loop workload falls from 560 ms to
245 ms wall (tree) and 555 ms to 246 ms (compiled) while total allocation falls
from 2,334 MB to 2 MB; scaling is linear to three million iterations and every
other workload, fixture output and suite check is unchanged. The residual is
about 78 ns per iteration of interpreter closure dispatch, so millisecond
parity with native code still requires native emission; no promotion is
claimed from this cut.

## Unit-valued conditionals (#490)

A planned `if` without `else` evaluates its taken block completely, then
discards only its successful value and yields `UnitValue`. The untaken path
already yields unit. Existing Step failure propagation, expression ordering,
whole-region admission, scratch cleanup and lexical writes remain unchanged;
conditionals with `else` keep their selected value.

Resolved Grill Log: prepare the discard when selecting the taken Code, then
use normal Step sequencing. A failure must remain a failure, and the block's
last expression must execute even when its value is discarded. The unboxed
planner remains a separate admission boundary.
## Declared field order (#519)

A closed-region record literal reorders its fields from the Env it runs in,
like the other evaluators.
## Canonical record owners (#761)

Closed record-producing kernels retain the complete projected canonical owner path, matching both general evaluators.

Resolved Grill Log: separate semantic roles even at identical generated spans. No runtime span lookup, provider overwrite or shortened owner. See [[Canonical Runtime Owner Delivery]].

## Named sum publication (#761)

Prepare [[Eval Record Construction]] construction once for eligible closed bodies; retain whole-region proof, parameter scratch lifetime and ordered field evaluation.

Resolved Grill Log: carry checked owner and field order through syntax; preserve authored effects, diagnostics and cache identity. See [[Named Sum Publication]].

## Records after the dev merge (#798)

The kernel's record builder orders the constructed value with
`inDeclaredRecord` against the table read from the environment.

## VM runners and fallback (#1212)

The tagged runners ([[Eval Vm Tagged]]) and the unboxed runner may return `Nothing` for "run the loop the
ordinary way". A runner returns it when the region's arena would pass 1 GiB. The kernel then declines the
region as a whole, and [[Eval Loop]] runs its own loop. No partial result is committed, because a region
writes nothing back until it halts.

## Fallback reason in `pudu explain`

When a region falls back, the kernel tallies `vm fallback: <reason>` while `pudu explain` is counting. The
reason is either a named binding whose value does not classify, or the first construct outside the region
grammar found by the syntactic scan in [[Eval Vm Tagged Reason]]. Outside `pudu explain` the tally and the
scan are not run.

## Register VM gating

Every register VM is skipped when the environment's `envVm` field is off. That field is set from `PUDU_VM`
(see [[Eval Env]]). The kernel's runners, the unboxed runner and the tagged runners, each return `Nothing` to
fall back. A `Nothing` declines the region as a whole, and [[Eval Loop]] runs the loop the ordinary way.

When a tagged plan is refused, the kernel tallies `vm fallback: <reason>` under `pudu explain`. The reason
comes from [[Eval Vm Tagged Reason]].

## Planners, refusal limits and tiers (#1212)

Every planner is wrapped in the refusal limit of [[Eval Loop Plan Cache]], so a loop body the planner has
refused too often in one run is skipped without planning again. The tagged tier sequence (whole-value
checks, the tagged attempt, then the boxed kernel) lives in [[Eval Loop Tier]]; this module keeps the region
proof and the boxed execution it falls back to.

A range loop passes its bounds to the tagged planner as two extra registers, named `#low` and `#high`, after
the names the loop reads. A plan therefore serves any bounds of the same kinds, instead of one plan per
pair of bounds.

## Read sets

`readsOf` and `readsOfBlock` are not defined in this module. The kernel imports them from
[[Eval Vm Tagged Reason]], through the [[Eval Vm Tagged]] facade, which re-exports them. They cover tuples,
arrays, records, `if let` with its else branch, `match`, and `return`. The definitions are described in
[[Eval Vm Tagged Reason]].

Pattern binders of `match` and `if let` are excluded from the read set, so a name bound by a pattern is not
mistaken for an outer name that the region must snapshot.

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

- **Q:** Why report fallback reasons from a separate scan instead of from each emitter? **A:** The scan keeps
  the emitters' `Maybe` contract and costs nothing outside `pudu explain`. See [[Eval Vm Tagged Reason]].
- **Q:** Why count pattern binders as non-reads? **A:** A binder is introduced by the pattern, so an outer
  snapshot of the same name would be unused and could hide a real outer read.
- **Q:** Why pass range bounds as registers instead of constants in the plan? **A:** A constant bound would
  make the plan depend on the bound, so every new pair of bounds planned again and the cache would hold one
  plan per pair. As registers the bounds are read at run time, and one plan serves any bounds of the same
  kinds. See [[Eval Vm Tagged]].
- **Q:** Where do the tier helpers live now? **A:** In [[Eval Loop Tier]], to keep this module under the source
  size limit and to give the tier order one place. See also [[Eval Loop Plan Cache]] for the per-run plan
  store. Resolved 2026-12-15, refs #1212.

## While let (#1212)

`pureWhileLet` runs a `while let` as the `loop` it means. It builds the desugared block with `whileLetBody`
from [[Eval Vm Tagged Loops]] and passes it to `pureInfiniteLoop`, so the unboxed and tagged tiers apply in
the same order as for `loop`. [[Eval Loop]] calls it only for an unlabelled `while let` when no drop is active.

## Lowered call trace (#1336)

`called name span stopped` turns a stop that leaves a function planned into its caller into a call record, so a body lowered in place still names the function it came from in the trace. The loop step that runs the planned body passes its stop through `called`.

## Carried sums (#1351)

- The kernel accepts a loop over a declared sum when every variant is carried, so the loop runs on the tagged register engine and its tag tests are branches on the slot.

## Names read once (#1363)

- [[Eval Loop Kernel]] takes the names a loop reads from the list the enclosing function was compiled with, and does not work them out at each entry. See [[Eval Loop]].
- The kernel offers a region to the tagged engine with the same inputs as before. The kept inputs of [[Eval Vm Tagged Inputs]] are used only for an input the region never writes.

Resolved 2026-12-25, refs #1363.

- **Q:** Why does the kernel not scan the body at each entry? **A:** The body is the same at each entry, so the scan returns the same names. Once per function removes the scan from the path that runs on every entry of a hot loop.
