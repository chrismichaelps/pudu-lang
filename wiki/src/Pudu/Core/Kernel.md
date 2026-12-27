---
type: module
path: "@root/src/Pudu/Core/Kernel.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Core Kernel Operations]
---
# Core Kernel Operations

Export CoreKernelName: the closed set of runtime kernels a `CoreKernel`
expression may name. A kernel reads operands that are already held and
answers one value of the expression's type. Names are grouped by family:
presence of a held box, buffers, columns, digests and keyed digests,
checksums, sealing, signature checks, audio bytes, the JSON, XML, CSV and binary
codecs, and the flat table. Layout positions a kernel needs (variant
indexes, field positions, a width or a mode) travel beside the name as
integers, not inside it.

## Resolved Grill Log

One closed name per runtime function keeps lowering and emission exhaustive
without target text in Core. Rejected: a free-form function name in Core,
and one expression shape per family.

Resolved Grill Log: the `KernelUrlEncode` name is one closed kernel, so lowering and emission stay exhaustive for `urlEncodeComponent` (issue #1007).

## Grill Log

- **Q:** Why does a test kernel exist separately from value kernels?
  **A:** A test kernel answers whether the read beside it may run, so a guard is itself a kernel. The read is only emitted when the test holds.
- **Q:** How do the Json and Html kernels name their variants?
  **A:** By the integer indexes of the variants, in declaration order, as the kernel's comment states. Reordering those variants in the source would change the kernel's meaning, so both sides must follow the same order.
- **Q:** Why are the regex match test and the capture-slot kernel separate kernels?
  **A:** A test needs only to know whether a match exists, while the capture form also reports the slots. Keeping them apart lets the test path skip slot bookkeeping.
- **Q:** Why does the all-matches kernel exist beside the capture-slot kernel?
  **A:** `KernelRegexFindAllSlots` answers the slots of every non-overlapping match in one array, so a find-all does not re-read the subject once per match.
- **Q:** Are `KernelBytesJoin` and `KernelBytesXor` separate from the buffer kernels? **A:** They are named kernels of their own, with the same first-class and direct-call forms as the rest. (2026-12-25, refs #1365).

## Referenced by

[[Core IR]] · [[Core Frame IR]] · [[Compiler Lower Kernel]] · [[Backend Emit Kernel]] · [[Native Builtin Kernels]]

## Host kernels (#846)

`KernelHost host` names the host runtime part `pudu_host_<host>`.
`KernelHostState` reads what the last host call on this thread left (done,
failed, nothing there or ended), and `KernelHostMessage` reads its one-shot
failure text. Resolved Grill Log: one name per runtime function keeps emission
total; the host's state is asked separately from its answer so no answer
carrier grows a status field.

Resolved Grill Log: `KernelHtmlRender` takes the `Std.Html.Html` variants' indexes: Element, Text, Fragment, Trusted.

## Header pair kernel (#1021)

`KernelHttpHeaders` names the header-pair kernel: one text operand, answering an array of text pairs. The pair type comes from the expression, not from the name.

Resolved Grill Log: one closed name per runtime function, as for the other kernels, so emission stays exhaustive.
