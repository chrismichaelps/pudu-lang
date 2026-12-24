---
type: module
path: "@root/website/playground/sandbox.sh"
fidelity: Active
tags: [website, playground, security]
aliases: [website playground sandbox]
---
# Playground Sandbox

Runs one program, formatting, or language-server session. Every run is `pudu run --confined`. Isolation `bwrap` adds namespaces, a read-only system, and a private `/tmp`; `confined` (a serverless function) and `none` (a developer machine) give an emptied environment and resource limits with the runtime's confinement. Exit 125 means isolation was refused.

A native run is refused by the service and again by the runner unless `PUDU_PLAYGROUND_NATIVE` is on (`Sandbox.Settings.nativeOffered`; refusal text `Sandbox.NATIVE_OFF_REASON`). A native run copies the read-only source into an in-memory work directory of 64 MiB; `/tmp` has the same bound, so nothing it writes reaches the host. The built program runs under an address-space bound equal to the memory setting, since the interpreter's heap option does not apply to it. That bound is per process: a program that starts other processes is bounded in total only by the process limit and by the container's own memory limit.

The bounds above are checked by the [[Playground Isolation Gate]], which runs native programs through this script under bubblewrap and fails when isolation is refused.

Resolved Grill Log: the runtime's confinement is kept even under bubblewrap, so a sandbox misconfiguration never widens what a program may do.

## Grill Log

- **Q:** Can bubblewrap isolation widen what a program may do? **A:** No; the runtime's own confinement is kept even under bubblewrap, so a misconfigured sandbox cannot widen it.
- **Q:** Which isolation modes exist? **A:** bwrap, confined for a serverless function, and none for a developer machine.
- **Q:** Bound the total memory of a native run here? **A:** No; a total needs a control group, which an unprivileged container cannot create. The deployment's container limit is that bound.

## Referenced by

[[website Site]]
