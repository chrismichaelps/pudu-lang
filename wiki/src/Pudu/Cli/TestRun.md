---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/TestRun.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, testing, cache]
aliases: [Pudu CLI Test Run]
---

# Pudu CLI Test Run

## Purpose and interface

`testArguments` reads the arguments of `pudu test`, and `runTests` runs what they ask for and exits with whether all of it passed. The command in [[Pudu CLI]] compiles and evaluates one suite; which suites run, where, and what is counted is decided here.

| Option | Meaning |
| --- | --- |
| `--since <revision>` | the packages a change since the revision reaches ([[Pudu CLI Workspace Tests]]) |
| `--rerun` | run every suite, whatever is remembered |
| `--jobs <count>` | how many packages run at once; up to eight when not said |

## Algorithm and invariants

A suite is remembered when it passed without a diagnostic and its run reached nothing outside ([[Eval Outside]]). It is kept as a verdict with its count ([[Compiler Verdict]]), so it stands while its text, every module it reaches, the manifests and locks above it, its directory and the compiler are the same. The settings that choose an evaluator are part of its purpose. A remembered suite is shown as `3 held, unchanged` and counted as any other. What it printed is not printed again.

A file found to be a library is remembered as one. A file named on the command line always runs. `pudu release` runs everything.

Each package of a workspace runs in a process of its own, in its own directory, several at a time. Its output is shown whole, in the order of the packages. It leaves its count in a file named by `--tally`, an option only this module passes, along with `--color`. A process that ends without leaving a count is a suite that failed. A package with nothing to run starts no process.

Measured with an unoptimised build on 60 packages of three suites each:

| Run | Time |
| --- | --- |
| one package after another | 32.0 s |
| side by side | 9.7 s |
| one package changed | 0.73 s |
| nothing changed | 0.21 s |

## Grill Log

- **Q:** Remember a failure? **A:** No. _Rationale:_ whoever runs it again wants to see why it fails. _Rejected:_ storing what it printed.
- **Q:** Run packages in threads of one process? **A:** No. _Rationale:_ the current directory and the note of what was reached are one for a process. _Rejected:_ threads that take turns, which would not run side by side.
- **Q:** Run the suites of one package side by side? **A:** No. _Rationale:_ suites that share a directory may write the same file. _Rejected:_ asking each package to declare it.
- **Q:** Let a package declare the files its tests read, so those are remembered too? **A:** Not now. _Rationale:_ a file left out of the list would give a stale pass. _Rejected:_ trusting a list nobody checks.

Resolved Grill Log: behaviour covered by `test/test_memory.py` and `test/Pudu/Cli/TestRunSpec.hs`.

## Referenced by

[[Pudu CLI]] · [[Pudu CLI Workspace Tests]] · [[Compiler Verdict]] · [[Eval Outside]]
