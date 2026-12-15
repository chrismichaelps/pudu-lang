---
type: module
path: "@root/test/signal-drain.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, signal, runtime]
aliases: [Signal Drain Script]
---

# Signal Drain Script

## Purpose and interface

Checks that a running program finishes its work when a termination request arrives. Usage: `node test/signal-drain.mjs [path-to-pudu]`.

The script writes a small program that listens for signals, prints a ready line, and loops while the signal listener reports it is running. It then starts the program as a child process, sends the signal a supervisor sends, and reads the output:

- a program that hears the request reports that it drained and exits with success
- a program that never hears it reports a timeout and exits with a failure code
- a program that cannot install the listener reports that it was unheard

The program is written to a fresh temporary directory.

## Grill Log

- **Q:** Why must the test run an external process rather than checking inside the language? **A:** The request comes from another process. Only a real signal sent from outside tests what a running program does with the moment it is given.
- **Q:** Why does the program loop with a bounded counter? **A:** A bound makes a program that never sees the signal fail with a timeout, rather than hang the test run.

## Referenced by

[[00-INDEX]]
