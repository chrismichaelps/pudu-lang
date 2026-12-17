---
type: module
path: "@root/test/Pudu/Backend/OutputCallablePrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Output Callable Programs]
---
# Backend Output Callable Programs

Export outputCallableSuccessPrograms with explicit stdout/stderr answers and
outputCallableRefusalPrograms with named runtime-failure sources. Exercise all
four builtin tags as values through containers, returns, captures, generic calls,
shadowing, rendering and equality, plus exact call-depth boundaries. Failure
cases preserve dynamic builtin/function kind names for operators and keys.

## Resolved Grill Log

Both evaluator paths are oracles; explicit byte answers prevent agreement on
an accidental rendering. Count all owned allocations for success cases. A
builtin call at the deepest source frame must succeed; a user function in the
same typed slot must still observe E7002. Failure spans come from actual checked
source, and constants derive from the shared callDepthLimit.

## Grill Log

- **Q:** Why are the output callables compared with explicit answers? **A:** Output reaches the streams in a fixed order, so the expected stdout and stderr are written out.
- **Q:** Why are runtime failures named sources? **A:** A failing output call is reported by its source name, which ties the refusal to one program.

## Referenced by

[[Native Output Callable Values]] · [[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[src/Pudu/Backend/_MOC]]

Export outputCallableFailureCleanup for an isolated counted run with both
outputs connected to pipes without readers. Loop through all four tags and
consume Err payloads repeatedly, including full-buffer writes. Normal status
must be zero; failure details are independently checked by OutputSpec.

## Shared intrinsic conformance corpus (#575)

Append [[Backend Rendering Callable Programs]] to success/failure exports.
Resolved Grill Log: existing registered callable conformance and allocation
properties execute rendering values in both focused and full runs without a
second harness or omitted cleanup checks. Historical output labels now cover
both stream and rendering builtin values.

## Collection callable values (#631)

Append [[Backend Collection Callable Programs]] to success/failure exports.
Resolved Grill Log: the existing conformance, refusal and allocation
properties run the new cases under every toolchain without a new harness.

## Stopping builtins (#633)

Append [[Backend Stopping Builtin Programs]] to success/failure exports.
Resolved Grill Log: the shared conformance, refusal and allocation properties
cover them under every toolchain.

## Default parameters (#638)

Append [[Backend Default Parameter Programs]] success/failure lists.

## Method values (#644)

Append [[Backend Method Value Programs]] success/failure lists.

## Place assignment (#649)

Append [[Backend Place Assignment Programs]] success/failure lists.

## Mutable loans (#651)

Append [[Backend Mutable Loan Programs]] success/failure lists.
