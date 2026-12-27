---
type: script
path: "@root/test/playground-isolation.py"
fidelity: Active
tags: [website, playground, security, gate]
aliases: [Playground Isolation Gate]
---
# Playground Isolation Gate

## Purpose

Runs native programs through the playground sandbox under bubblewrap and checks the bounds that the sandbox states: a program builds and answers, writes reach only the work directory's memory, and a program that grows without limit is stopped. The gate is the script `test/playground-isolation.py`, run with `--pudu PATH`, where `PATH` is the compiler under test. The sandbox is [[website playground sandbox]], called with `--isolation bwrap`, `--memory-mb 256`, `--cpu-seconds 60` and `--action run-native`. Each run has a wall-clock limit of 180 seconds.

## Behaviour

Each case writes one program into a temporary work directory, runs it, and reads the exit status, standard output, standard error, and the names left in the work directory.

| Case | Program | Checked |
| --- | --- | --- |
| A native program builds and answers | Prints `answered` and returns 0 | Exit 0 and the text is printed. The work directory holds only the source afterwards. |
| A program writes only into memory | Writes one file beside the source, into the read-only source copy, and into the read-only system | The write beside the source succeeds (`work written`). The source copy and the system both refuse (`source refused`, `library refused`). Afterwards the work directory holds only the source. |
| A program that grows without bound is stopped | Pushes one element at a time onto one array, up to 200 million times | The exit status is neither 0 nor 125, the program never prints `grew to`, and standard error has no compiler error. |

The first case also checks that a program receives a reader's words unchanged, including a word that looks like a runtime option: the word `-M1g` is passed on and printed as given.

The script prints one `ok` or `FAIL` line for each check. It exits with a failure status naming the number of failed checks, and otherwise prints that all checks passed.

## Invariants

- The gate fails when the sandbox refuses isolation. A host that cannot create namespaces makes the sandbox exit 125, and every case that depends on isolation then reports `FAIL`.
- A check never passes on a missing result. An empty standard output does not satisfy `answered`, and the work directory check compares the whole listing, so an extra file fails it.
- Each case uses its own temporary directory, which is removed when the case ends.

## Negative Logic

- No skip for a host without namespaces. A skipped gate would leave the bounds unchecked on that host.
- No check of the runtime's own confinement. The gate checks only the bounds the sandbox states for a native run.
- No timing assertion. The wall-clock limit only stops a hung run.

## Dependencies and consumers

Depends on [[website playground sandbox]], which runs the program, on bubblewrap, and on the standard library under `packages/pudu/v0.1/lib`. Run by the continuous verification workflow in the website and package gates job, as the last step after the step that checks the sandbox refuses bubblewrap when it is absent. See [[Pudu Continuous Verification]].

## Grill Log

- **Q:** Why does the gate fail rather than skip on a host that cannot create namespaces? **A:** Resolved 2026-12-24. A skipped gate reports success while the bounds go unchecked. The host that runs this gate is the one that must prove the bounds, so a host that cannot create namespaces is a failed check that names the cause.
- **Q:** Why does the workflow install bubblewrap only after the refusal check? **A:** Resolved 2026-12-24. The refusal check runs on a host without bubblewrap, and it is the one that proves the sandbox refuses when the tool is missing. Installing the tool first would remove that case. The step that installs it also lifts the runner's restriction on unprivileged namespaces, which the runner forbids by default, so this gate runs only after both are in place.

## Referenced by

[[src/test/_MOC]] · [[website playground sandbox]] · [[Pudu Continuous Verification]]
