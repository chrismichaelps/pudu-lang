---
type: module
path: "@root/test-fixtures/lanes/UsesLanes.pudu"
fidelity: Active
aliases: [Lanes Fixture]
tags: [module, test, lanes]
---
# Lanes Fixture

Golden values for every [[Std Lanes]] operation: construction refusals, get/set/slice bounds,
set leaving its input unchanged, elementwise arithmetic with signed zeros, mismatch refusals,
NaN-skipping extremes, gather/scatter ordering and refusals, the affine kernel and the
partial-value refusal of `fromBytes`; select with NaN masks, threshold masks, positions,
accumulating scatter-add and its refusals, interleaving and its mismatch refusal, PCM16 clamping,
rounding and NaN silence, and integer conversion with its refusals. Prints `lanes: ok`.

## Grill Log

- **Q:** Why golden values rather than tolerance checks? **A:** Each operation is pinned to exact expected values, including signed zeros and NaN behavior, so a change in lane semantics shows as a changed value.
- **Q:** Why a single success line? **A:** The gate reads `lanes: ok` as the signal. Each refusal is asserted on its own, so the line is reached only when every check holds.

## Referenced by

[[Lanes Gate]]
