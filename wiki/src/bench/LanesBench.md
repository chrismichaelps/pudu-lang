---
type: module
path: "@root/bench/LanesBench.pudu"
fidelity: Active
aliases: [Lanes Benchmark]
tags: [module, performance, lanes]
---
# Lanes Benchmark

Integrates 100,000 positions for ten frames twice: an Array loop with indexed updates, and one
`Lanes.axpy` per frame. It panics unless both produce identical values, then prints each elapsed
time in milliseconds. [[Lanes Gate]] reports the ratio with `--bench`.

## Grill Log

- **Q:** Why keep the Array loop next to the lane kernel? **A:** Both paths integrate the same positions, and the program compares their final values, so the reported ratio is only between implementations that agree.
- **Q:** Are the two paths given the same workload size? **A:** Yes. `COUNT` and `FRAMES` are shared constants, so both paths integrate identical positions for identical frames.

## Referenced by

[[Lanes Gate]] · [[Lane Delivery]]
