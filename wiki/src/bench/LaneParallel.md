---
type: module
path: "@root/bench/LaneParallel.pudu"
fidelity: Active
aliases: [Lane Parallel Benchmark]
tags: [module, performance, concurrency]
---
# Lane Parallel Benchmark

Runs four independent lane workloads (a 400,000-element ramp through forty square-root passes,
then a sum) and four integer loops through `Concurrent.mapBounded` with one worker and with four.
Prints milliseconds for each, and panics unless both worker counts give identical results. Each
kernel writes a fresh 3.2 MB buffer, so the run is dominated by large-object allocation.

## Grill Log

- **Q:** Why include an integer loop that allocates no lanes? **A:** It isolates interpreted dispatch from large-object allocation, so the one-worker and four-worker timings can be read separately for each cost.
- **Q:** Why compare results across worker counts before reporting time? **A:** A parallel run that disagrees with the serial run is a defect, not a speedup, so the benchmark panics on any difference instead of printing a time.

## Referenced by

[[Lane Collection Gate]] · [[pudu-cabal]]
