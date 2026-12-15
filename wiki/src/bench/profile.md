---
type: module
path: "@root/bench/profile.sh"
fidelity: Active
domain: "[[Compiler Benchmark]]"
subsystem: "[[Benchmark Guide]]"
tags: [module, benchmark, compiler, profiling]
aliases: [Profile Script]
---

# Profile Script

## Purpose

Report where the compiler spends its time, by cost centre, before any intermediate form is read.
A profile names the functions to inspect; the intermediate form dump then explains why one of
them is slow.

## Interface

Usage:

- `bench/profile.sh check <file.pudu>` profiles a check.
- `bench/profile.sh run <file.pudu>` profiles a run.
- A third argument selects the cost-centre detail. The default is `toplevel-functions`. The value
  `all-functions` attributes cost to every function and names the caller of each.

The result is written to `pudu.prof` in the working directory, and the heaviest entries are printed.

## Algorithm

The script builds a profiling executable in its own build directory, `dist-prof` for the default
detail and `dist-prof-<detail>` otherwise. Profiling needs its own build of every dependency, so the
first run takes a while. The executable is located with the same build flags used to build it.
The program runs with the runtime's profiling flag; its own exit status is not treated as a
failure.

## Negative Logic (Prohibited Paths)

- No sharing of the ordinary build directory. A profiling build is a different build.
- No failure on a non-zero exit from the profiled program. The program's answer is not the
  profile's concern.

## Grill Log

- **Q:** Why profile before dumping intermediate forms? **A:** A dump of the whole compiler runs to
  megabytes; the profile narrows it to a few functions first.
- **Q:** Why does the default detail attribute cost only to top-level functions? **A:** It keeps the
  profiling build and the run fast enough for routine use; the full detail is opt-in because it
  costs more to build and to run.

## Referenced by

[[Compiler Benchmark]] · [[Intermediate Form Dump Script]]
