---
type: module
path: "@root/examples/systems/SystemsSuite.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Posix]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, systems, posix]
aliases: [Systems Suite]
---

# Systems Suite

## Purpose and interface

Program that exercises the systems standard library on the host. `main` prints the OS, architecture and ABI
summaries, then runs five groups of assertions. The groups cover atomic fetch-add and compare-exchange on aligned
memory, a POSIX pipe with poll and a read back, an anonymous memory map with protection changes and dynamic
loading of `malloc`, the Darwin kqueue and monotonic clock where present, memory-mapped register access with
alignment checks and a fused multiply-add, and owned heap and mapped blocks that reject a second free or unmap and
any use after release. A failed assertion calls `panic`. Success prints `SYSTEMS_SUITE_OK`.

## Grill Log

- **Q:** Why are the register and block checks run in the same program? **A:** They are host-independent
  invariants, so one run shows the wrappers refuse bad access on whichever platform executes it.
- **Q:** Why is `ENOENT` checked after `stat` of a missing path? **A:** It confirms that the error code is kept
  after the failing call, which the wrappers depend on to report the cause.

## Referenced by

examples/README
