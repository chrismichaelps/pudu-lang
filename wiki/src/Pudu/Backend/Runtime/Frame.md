---
type: module
path: "@root/src/Pudu/Backend/Runtime/Frame.hs"
fidelity: Active
aliases: [Backend Frame Runtime]
---
# Backend Frame Runtime

## Purpose and interface

Export frameTypes, frameEngine and frameCallbackEngine as embedded C11. frameTypes and frameEngine take flags selecting the parts a program needs, and frameCallbackEngine is the callback engine. Types define
pudu_cell, pudu_frame, pudu_step and pudu_function. A frame owns a flexible
array of typed cells, split into slots and argument scratch; links point to
its live parent. The descriptor holds counts, parameter slot indices, entry
pc and constant-arity body callback. The engine follows call/return steps with
bounded C stack depth. Globals own the current scalar execution's top and
logical depth; concurrency and reentrant foreign calls remain unadmitted.

## Allocation, failure and lifetime

Check count additions and sizeof multiplication against SIZE_MAX before calloc.
Allocate at least one cell. Initialize parameter cells only after all caller
arguments complete. Calls check depth > callDepthLimit before allocation and
increment. Entry depth is 1. Return copies the step payload into the live
caller, frees the callee exactly once and decrements depth. Entry returns the
copied cell after all storage is freed. Install the runtime cleanup hook before
entry allocation; every source panic and host allocation failure unwinds frames
before exit. Partial allocation does not replace the live top until initialized.
Normal completion clears the hook. Invalid internal state unwinds then aborts;
it is not a user-source error or fallback.

Host allocation failures use [[Host Failure Vocabulary]], stderr and status 1;
they do not fabricate E7002. Source depth failures keep their original call site.
This scalar allocator cannot claim owned-value drop or concurrency coverage.

## Reusing heap frame storage

Retain one returned heap frame of at most 1024 cells per active execution
thread. Cache storage only after releasing owned slots. Reuse it only when
the original capacity holds the requested frame, and zero the header and
requested cells before copying parameters. Discard storage when the last
frame leaves or unwinds, including a stacked root. The cache never contains
an active frame or carries references between calls.

## Parameter-only entry retain and zero-slot release skip (#1104)

- `retainArguments` iterates over `definition->parameter_count` rather than
  `definition->owned_count`, looking up each non-transferred parameter slot in
  the sorted `definition->owned` table. Non-parameter slots are always zeroed at
  entry, so skipping them turns O(owned_count * parameter_count) entry work
  into O(parameter_count * log(owned_count)).
- `pudu_release_slots` skips zeroed cells (`cell.box == NULL`) before calling
  `pudu_drop_cell`, avoiding indirect switch dispatch on empty slots.
- `pudu_validate_transfers` returns immediately when `transfer_count == 0`.

Resolved Grill Log:
- **Q:** Can a heap-owned `pudu_text` have a NULL first word (`cell.box == NULL`) while holding a non-NULL owner? **A:** No; `pudu_text`'s first field is `bytes`, which points into `owner->data` whenever `owner != NULL`, and all other owned carriers (`pudu_big *`, `pudu_dec *`, `pudu_box *`) are single pointers stored in that first word.

## Fixed startup storage

Resolved Grill Log: a proven non-suspending entry can use a small zeroed
cell array in the entry runner. Check the emitted descriptor against that
array before publishing the frame. Install the same cleanup and blame
hooks, count entry at depth one, and release owned slots before process
cleanup. The dispatcher owns entries that need heap frames.

## Grill Log

- **Q:** How is call depth bounded? **A:** A call checks the depth against callDepthLimit before allocating, so the engine keeps a bounded C stack however deep the program recurses.

- **Q:** Use automatic storage proportional to source size/depth? **A:** No; each payload is heap-owned and callbacks have constant arity.
- **Q:** Free the child before reading its return? **A:** The step already owns a value copy; transfer to the live parent before freeing the child.
- **Q:** Lose prior frames when calloc fails? **A:** No; the existing top remains published for the cleanup hook.
- **Q:** Match arbitrary OS kills? **A:** No; catchable/reported host exhaustion has the shared process contract.
- **Q:** Keep stack frames in the active chain? **A:** Yes: unwinding must release their owned values and blame must see the innermost frame. _Rejected:_ unlinked fast frames with different failure behavior.
- **Q:** Why a separate slot release when `pudu_free_frame` already checks `stacked`? **A:** Once leaving is inlined into the C function that owns the stack frame, an optimizing compiler sees a `free` of a local object on a path it cannot prove dead and warns (GCC's free-nonheap-object), which strict builds reject. _Rejected:_ relying on the flag check alone.
- **Q:** Can returning storage skip normal cleanup or change recursion depth?
  **A:** Release owned slots before caching, leave live frames in the same
  chain, and clear cached storage at the execution boundary. A cache miss
  follows the ordinary allocation and failure path.

## Dependencies and consumers

[[Backend Runtime]] · [[Backend Frame Bodies]] · [[Native Execution Frames]]

## Item buffers (#556)

Resolved Grill Log: the cell union gains `pudu_items *items` wherever boxes
exist.

## Trees (#561)

The cell union gains `pudu_tree_node *tree` when a program has boxes.

## Stacked frames (#904)

A frame carries a `stacked` flag. `pudu_release_slots` releases a frame's owned slots.
`pudu_free_frame` releases the slots and then frees a heap frame; unwinding uses it for every
frame in the chain and skips `free` for a stacked one, so unwinding works across stack and heap
frames alike. `pudu_stack_enter(frame, cells, function, arguments)` lays out a stack frame exactly
as `pudu_new_frame` lays out a heap frame (slots, argument scratch, entry label, parent,
parameter copies, owned retains) and makes it active. `pudu_stack_leave(frame)` restores the
parent and calls only `pudu_release_slots`, so the allocator is unreachable from a stack frame's
own exit.
`pudu_stack_enter` also clears the destination, the destination flag and the call site, so the
header needs no zeroing. A frame that retains no owned arguments marks the
argument offset used, so a strict C build sees no warning for the path that
does not read it.

## Resolved Grill Log for #876 — Native callback lowering

Keep callback tokens in a dedicated pointer-width cell member. Moving or
capturing the key leaves registration ownership with the run.

## Shared count changes

Retain calls `pudu_share` on the box count ([[Native Share Counts]]). The lines between `#if !defined(PUDU_PARALLEL)` and `#endif` are compiled only when `PUDU_PARALLEL` is not defined.

## Referenced by

[[src/_MOC]] · [[Native Frame Pressure Repair]]

## Wide frame bridge (#506)

Export frameTypes :: Bool -> [Text]. Add pudu_wide_int wide to pudu_cell only when the flag is true; narrow-only cells retain their exact layout. Keep frameEngine allocation, copies, cleanup and iterative dispatch unchanged. Resolved Grill Log: whole-cell copies preserve both wide words and sign, with no new ownership or C recursion. [[Native Wide Frame Bridge]].

## Floating cell member (#512)

`pudu_cell` gains `uint64_t floating`. The union is still the larger of its
members, so the narrow-layout check stays meaningful only for programs
without wide integers; floats keep the narrow cell at eight bytes.

## Text-aware frames (#515)

`frameTypes` adds `pudu_text text` to the cell only for programs with text.
`pudu_function` gains `texts`, `text_count` and `text_result`. A new frame
retains the text it receives; freeing a frame, on return or unwind, releases
its text slots; a returned text replaces (and releases) the destination's old
value, or is released when the call has no destination.

## Char cell member (#518)

`pudu_cell` gains `uint32_t character`, always present. It is narrower than
`pudu_int`, so no layout grows.

## Owned cells (#521)

`frameTypes` takes a third flag for boxes: it forward-declares `pudu_box`,
adds `pudu_box *box` to the cell, and writes the box struct, `pudu_box_new`
and `pudu_box_retain`. `pudu_owned` pairs a slot with its kind, and
`pudu_function` carries `owned_count`, `owned` and `result_kind`. The engine
retains entering arguments, releases owned slots when a frame ends, and drops
a replaced destination or a discarded result through `pudu_drop_cell`.

Resolved Grill Log: the fallible box allocator lets the JSON reader clean
up partial values. The reporting wrapper preserves all other allocation
callers' failure behavior.

## Explicit call ownership transfer (#1028)

`pudu_transfer_arg` pairs an argument position with its source slot in the
active caller. `pudu_step` carries a pointer and count for that call edge; no
global bit mask limits the number or kind of movable arguments. Entry validates
the complete transfer list, target parameters, and source slots before moving
anything. A heap frame is allocated and initialized first; an accepted frame
retains borrowed owned parameters and adopts transferred ones, then clears the
source cells. A direct stack frame applies the same order. Depth refusal,
malformed descriptors, and allocation failure leave source cells available to
the caller's unwind path. Closure dispatch applies its skipped environment
offset when matching transfers.

External entry points use an empty transfer list. Drop glue uses an external
move descriptor and keeps the original frame cell live until its glue frame is
successfully created. During a stop raised from drop glue, the active glue
frame and suspended source-frame chain are both raw-released exactly once; the
cleanup guard prevents recursive user drop calls.

Resolved Grill Log: **Q:** Why not clear `$taken` in the generated caller
before returning a call step? **A:** The call can still fail its depth check or
frame allocation. Entry owns the commit point, so failures leave the caller's
value visible to unwinding. _Rejected:_ a global transfer mask (32 positions,
boxed carriers only) and early clearing, both of which lose ownership on valid
failure paths.

## Callback argument width (#1028 audit)

`pudu_run_callback` builds the callee's argument array: the closure
environment first when the target has one, then the values the host passed.
Thirty-two cells live on the C stack; a wider call allocates the array on the
heap and releases it as soon as the callee's frame holds the arguments. The
runtime refuses no argument count. The bridge's own width is a declaration
limit, refused where the declaration is checked, not in the runtime.

Resolved Grill Log: **Q:** Should the runtime keep a fixed argument array and
refuse beyond it? **A:** No. A runtime refusal would abort a program the
checker admitted, and the array's width is not the bridge's width. The stack
array is a fast path, not a limit, and the heap array is released before the
callee runs, so a failure inside the callback cannot leak it. _Rejected:_ a
count-based refusal, a fixed 33-cell array, and a frame-owned argument array
that would change the frame layout for every program.

## Named callable dispatch (#568)

Resolved Grill Log: Add closure_call to pudu_step and environment to pudu_function. For a closure call only, skip scratch cell zero when the target has no environment. Check target and argument bounds before the offset; retain once-counted depth, invocation site, ownership and unwind paths.

## First-class output builtins (#569)

Resolved Grill Log: Add counted to function descriptors. Only counted target calls check/increment depth; only counted returning frames decrement. Validate target bounds before metadata access. All frames still retain/release arguments, results and unwind storage.

## Caller sites (#631)

pudu_frame carries `const pudu_site *call_site`. The dispatcher stores the
step's call_site on each frame a value call creates; direct calls and the
entry leave it NULL.
Resolved Grill Log: a per-frame field survives nested value calls made while
the callee's own arguments were evaluated; a global would not. Runtime
revision 17. See [[Native Collection Callables]].

## Blame hook (#644)

pudu_blamed_site answers the active frame's call_site when its function
blames its caller; pudu_run_frames installs it as pudu_blame_hook and clears
it on return. Runtime revision 19.

## BigInt (#800)

`frameTypes` takes whether BigInt cells are used and adds `pudu_big *big` to the cell union.

## Decimal (#802)

`frameTypes` adds `pudu_dec *decimal` when Decimal cells are used.

## Indexed stores (#840)

The blamed-site comment covers builtins as well as methods taken as values. Resolved Grill Log: behavior follows the function table's flag; the runtime text only describes it.

## Foreign handle teardown (#853)

The top-level frame runner calls the installed process cleanup hook after its
last frame returns, before handing the result to entry reporting. Worker
closure return leaves the run-wide claims available.

## Threads and active runs (#846)

When a program starts a thread, `pudu_active_frame` and `pudu_frame_depth` are
`_Thread_local`. `pudu_run_frames` installs cleanup and blame, calls the new
`pudu_run_active` loop, then clears both hooks. `pudu_run_closure` validates a
lifted closure's function index, enters it with the closure as its argument,
and starts its depth from the depth the thread inherited. Resolved Grill Log:
one dispatcher serves the main run and a started thread; thread state cannot be
shared because two runs may execute at once.

Resolved Grill Log: the call edge carries an explicit transfer list, and frame
entry validates it and commits it after the frame is secured, so a refused or
failed entry leaves the caller's slots whole; a transferred parameter is
adopted without a retain. [[NATIVE-OWNERSHIP]]
## Dropping on a stop (#1028)

`pudu_function` carries `drop_count` and `drops`. `pudu_drop_frames` walks
the active frames innermost first, each frame's table newest first, skips an
empty slot, clears the slot, and runs the glue as a frame of its own with
an external move descriptor naming the one reference the glue owns.
`pudu_drop_and_unwind` drops and then unwinds, and it is the cleanup hook only
when the program has drops. A stop raised by a drop finds the cleanup already
running, so the remaining drops are skipped and that stop is the one reported.

Resolved Grill Log: the glue runs as a frame of its own, so a drop that
stops or returns behaves like any other call.
