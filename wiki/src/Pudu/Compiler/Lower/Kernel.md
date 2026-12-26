---
type: module
path: "@root/src/Pudu/Compiler/Lower/Kernel.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Kernel]
---
# Compiler Lower Kernel

Export lowerKernelPrimitive, kernelCallable and kernelPrimitive. One table
gives every monomorphic kernel builtin its parameter types, result type,
guards and answer. Arguments lower once in source order into held locals; a
Never argument ends the call before later ones run. Guards run in the
interpreter's order and stop with its code and message, and a `HelpedGuard` also prints the interpreter's help line. An answer is a plain
kernel value, `Some` of a read when a test holds, `Some` of a found index,
`Some` of a present box, or the byte length.

`kernelApplied` applies a kernel primitive in place to operands that are already
lowered. Its blame is AtCall, so a guard's refusal (for example E7005 from
`Int.abs` or `Int.pow`) reports at the method call itself. Inline method
calls use it. `kernelCallable` keeps AtCaller blame and serves a builtin used
as a function value.

The JSON and XML entries exist only when the program's `Std.Json.Json`,
`Std.Xml.Tag` and `Std.Xml.Node` layouts have exactly the shapes the runtime
builds; their variant indexes and field positions become the kernel's
integers.

## Resolved Grill Log

Direct calls and callable bodies share one builder, so they cannot drift. A
guard blames the call, or the call made through a value of the builtin.
Option results are built in Core from a test and a read, so the runtime
never names a sum's layout except where a codec builds a whole tree.
Rejected: one lowering function per builtin.

Resolved Grill Log: `urlEncodeComponent` (issue #1007) is a fixed primitive, so direct calls and callable bodies share its guard and blame.

## Binary codec (#935)

The binary entries require the checked `Std.Binary.Node` variants and
payloads. The writer uses a required box answer with E7001 when absent.
The reader uses the host outcome channel to construct `Result[Node, Str]`.
Direct calls and builtin values share those paths.

## Regex all-matches entry (#1233)

`regexFindAllSlots` is a monomorphic kernel primitive with six operands (code, class data, groups, prefix, anchored flag and subject). It answers the array of slots of every match, laid end to end, with no guard.

## Grill Log

- **Q:** Which codec entries depend on the program?
  **A:** Only the codec entries. They need the program's own Json, Xml and Binary layouts; every other kernel entry has a fixed layout.
- **Q:** How does a host kernel report failure?
  **A:** It leaves a state code behind: 0 for done, 1 for failed, 2 for nothing there. Each variant is matched at its expected index, and no other index is accepted.
- **Q:** How is a unit payload carried?
  **A:** By a Bool the kernel answers and nothing reads, so unit never needs a separate representation.
- **Q:** Why a separate AtCall entry?
  **A:** An inline method call has no caller frame to blame. AtCaller aborted without a diagnostic, so `kernelApplied` uses AtCall and reports at the call span like a direct primitive call.
- **Q:** How are `bytesJoin` and `bytesXor` lowered? **A:** Each is a primitive with the whole argument list passed to its kernel, as the other byte primitives are. (2026-12-25, refs #1365).

## Referenced by

[[Compiler Lower Primitive]] · [[Compiler Lower Intrinsic]] · [[Native Builtin Kernels]]

## Host, lanes and shape (#846)

The kernel's host primitives are split into [[Compiler Lower Kernel Host]]
(the binary64 math, clocks, process surroundings, files and handles),
[[Compiler Lower Kernel Lanes]] (the packed binary64 lanes) and
[[Compiler Lower Kernel Shape]] (the shared primitive and answer types).
`KernelHost` answers direct calls through the same validated signature
machinery as the other kernels. Resolved Grill Log: the split keeps each
module focused; no host name is claimed by another family.

Resolved Grill Log: `htmlRender` resolves the program's own `Std.Html.Html` layout; a page type with other variants is not lowered.

## httpHeaderPairs (#1021)

`httpHeaderPairs` is a fixed primitive with one `Str` parameter and the answer `Array[(Str, Str)]`, lowered through `KernelHttpHeaders`.

Resolved Grill Log: a direct call and a callable value share one guard and blame, as `urlEncodeComponent` does.
