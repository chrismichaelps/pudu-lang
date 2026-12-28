---
type: module
path: "@root/src/Pudu/Backend/Emit/Kernel.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Emit Kernel]
---
# Backend Emit Kernel

Export frameKernel. Each kernel name maps to one runtime function and the
part that defines it. The call passes the operand cells in order, then the
kernel's integers. `KernelPresent` is a null test on the held box. The
flat-table kernels also pass the tree operations of the control store and
the slot store, named from the table's value type.

## Grill Log

- **Q:** Can a kernel be emitted without its runtime function? **A:** No. The kernel table is total over the kernel names, so every kernel maps to a runtime function and its part.

The table is total over CoreKernelName, so a new kernel cannot be emitted
without a runtime function. Operand and result carriers are those the frame
already holds; nothing is converted here.

Resolved Grill Log: `pudu_url_encode` (issue #1007) is emitted for `KernelUrlEncode` in the total kernel table, so the builtin cannot be emitted without its runtime function.
- **Q:** Which symbols do the join and xor kernels emit? **A:** `pudu_bytes_join` and `pudu_bytes_xor`, the names the runtime part defines. (2026-12-25, refs #1365).

## Binary codec (#935)

The binary reader takes type-specific tree operations and a map constructor
for `Map[Str, Node]`. Variant indexes arrive from lowering. The writer reads
the checked boxes through their existing C cell carriers.

## Regex all-matches kernel (#1233)

`KernelRegexFindAllSlots` emits `pudu_regex_find_all_slots`, which the shared regex part defines beside `regex_search`. The part depends on `regex_search`, so the all-matches and one-match kernels share one search implementation.

## Referenced by

[[Backend Frame Values]] · [[Native Builtin Kernels]]

## Host kernels (#846)

`KernelHost host` emits `pudu_host_<host>`, `KernelHostState` emits
`pudu_host_state` and `KernelHostMessage` emits `pudu_host_message`. A kernel
that releases a held operand (`cell_open`, `cell_swap`, `channel_push`,
`thread_spawn`, `scope_adopt`, `scope_stash`) also names the drop helper of
that operand's type; one that answers held data (`cell_get`, `channel_pull`,
`channel_pull_within`, `scope_stashed`) names the drop helper of its value.
Resolved Grill Log: the box is released as its own type through the standard
drop helper, so the host never guesses a carrier.

Resolved Grill Log: `KernelHtmlRender` calls `pudu_html_render` from [[Native HTML Kernel]].

## Header and render arguments (#1021)

`frameKernel` passes the drop helper of the page's own type to `pudu_html_render`, after its constants. For `KernelHttpHeaders` it passes the pair maker of the result's element type to `pudu_http_header_pairs`, so the kernel builds each pair with the program's own constructor.

Resolved Grill Log: the kernel never constructs a pair layout itself; the maker is always the one emitted for the program's tuple type.

## Parallel programs (#1292)

`ungatedHosts` lists the host calls that touch only their operands (math, integer and float helpers, lanes, raster, clocks, whole-file reads and queries). A parallel program emits these without taking the gate lock; every other host call in it takes the lock. See [[Native Share Counts]].
