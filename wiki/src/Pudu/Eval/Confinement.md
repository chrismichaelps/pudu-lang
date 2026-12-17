---
type: module
path: "@root/src/Pudu/Eval/Confinement.hs"
fidelity: Active
tags: [module, runtime, security]
aliases: [Eval Confinement]
---
# Eval Confinement

`channelPullWithin` is admitted alongside channel receive. Resolved Grill Log: a finite wait
requires no capability beyond the already admitted evaluation-owned channel.

Cell/mutex disposal and completed-thread forgetting are admitted because they only release resources
owned by the evaluation. Resolved Grill Log: confinement must permit cleanup of admitted creation.

`pudu run --confined` sets a process-wide switch before evaluation. `guardConfined` stops effect dispatch and every foreign call with `E7027` unless `keptWhenConfined` lists the effect: standard streams, a given line, arguments, exit, clocks and time zones, path separators, compression, randomness, stop signals, threads, channels, locks, and cells.

Resolved Grill Log: the kept effects are an allow-list, so an effect added to the runtime is refused in a confined run until it is deliberately listed; nothing a program runs can clear the switch.

mutexAcquireWithin is admitted beside ordinary acquisition. Resolved Grill Log (#476): a bounded wait grants no additional capability.
`clockNanos` is admitted under confinement, like `clock`: reading a clock reaches nothing outside.


## Joined scope retirement (#480)

Admit mutexClose alongside evaluation-owned lock creation and disposal. Resolved Grill Log: closing grants no new external capability and cannot escape effect admission.

## Grill Log

- **Q:** Can a running program turn confinement off?
  **A:** No. The switch is set once for the process before the program starts, and nothing resets it, so no code the program runs can lift it.
- **Q:** How is a newly added runtime effect treated under confinement?
  **A:** It is refused until it is listed by name. Confinement keeps an allow-list rather than a deny-list, so a new effect is blocked by default.

## Referenced by

[[src/Pudu/Eval/_MOC]]
