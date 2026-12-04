---
type: module
path: "@root/test/ark-motion.mjs"
fidelity: Active
aliases: [Ark Motion Gate]
tags: [module, ark, physics, test]
---
# Ark Motion Gate

Run [[Ark Motion Fixture]] with the supplied compiler and checkout library; exact output,
formatter stability, positioned E3001 for wrong budget type, and actual source archive inclusion
of Motion.pudu are required. Remove temporary files on exit. CI and local gates execute it. An optional third argument supplies a library containing the
finite-box query from #719. Copy only its Cast/Distance modules into a temporary library with the
current Math/Motion and Std; run an authored non-point capsule adapter checking face/rounded-edge sliding, two finite walls,
post-contact response/time, clear travel outside the finite bounds and propagated initial overlap. No dependency branch is merged. `bench/pudu.toml` sets `[unstable] features = ["ark", "mobile"]` because this gate lints `bench/MotionBench.pudu` with its modules; the manifest adds no search roots.

## Resolved Grill Log

- **Q:** Accept any rejection? **A:** No; require the type error at its authored line.
- **Q:** Gate timing? **A:** No; benchmark evidence is separate from deterministic correctness.

## Referenced by

[[Ark Motion Fixture]] · [[Repository Gates]] · [[Ark Motion Delivery]]
