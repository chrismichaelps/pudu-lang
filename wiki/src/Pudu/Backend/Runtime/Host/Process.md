---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Host/Process.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Host Process]
---
# Native Host Process

Export the family's runtime parts and their prerequisites.

The clocks, the program's arguments and environment, the machine's directories and separators, leaving, sleeping and the system's random bytes.

`executablePath` (`host_executable_path`) answers the file the process was started from, with links followed. When the system does not say where the program is, it refuses.

## Grill Log

- **Q:** Does a program keep its arguments when it never reads them? **A:** No. A program keeps its arguments only when it reads them, so unread arguments add nothing to the output.

A program keeps its arguments only when it reads them. Each refusal is worded as the interpreter words it.

## Referenced by

[[Native Host Runtime]] · [[Native Host Services]]
