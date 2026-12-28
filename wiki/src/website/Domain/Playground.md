---
type: module
path: "@root/website/src/Domain/Playground.pudu"
fidelity: Active
tags: [website, playground, domain]
aliases: [website Domain Playground]
---
# Website Playground Domain

The playground's vocabulary: an `Action` (run, format, or native), an accepted `Submission`, the `Limits` a run may cost, the `Outcome` a run ends with, and the `Question`/`Answer` pair an editor exchanges with the language server. `accept` normalises line breaks, bounds the size, and reads the module name through the module grammar so nothing but a module path can reach the file system. `headline` says how a run ended; `failureOf` tells a program that did not compile from one the evaluator stopped by the leading digit of the first diagnostic code (`E7…` is the evaluator's).

A `Native` action asks for the program compiled to machine code rather than interpreted. It is spelled `native` on the form and the wire beside `run` and `format`, and it is a request the sandbox may refuse: a native binary performs real system calls, so it is offered only where the playground isolates programs with bubblewrap ([[website Service Playground Sandbox]]). The action carries no other meaning — acceptance, limits, and outcomes are the interpreter's.

A submission also carries `arguments`, the line of program arguments the reader typed. `acceptWith` trims that line, refuses one longer than `ARGUMENT_CHARACTERS` (1000) or holding a null character, and otherwise attaches it; `accept` leaves it empty. `argumentsOf` splits a line into words at spaces, and a pair of double quotes keeps the spaces inside it; a quote left open runs to the end of the line.

Resolved Grill Log: a program's own status is reported only when no diagnostic explains it; a question about a program that does not yet declare its module is still answered, written as `Main`.

## Grill Log

- **Q:** Can a submitted module name reach the file system unchecked? **A:** No; accept reads the module name through the module grammar so only a module path can reach a file.
- **Q:** Why are program arguments a bounded line rather than a list? **A:** The reader types one line, so the domain holds it as typed and bounds it at ARGUMENT_CHARACTERS (1000); the split into words happens where the sandbox receives them, through argumentsOf.
- **Q:** How is a failed run told apart from a program that did not compile? **A:** failureOf reads the leading digit of the first diagnostic code, where E7 marks an evaluator stop.
- **Q/A (#1129):** native is an action rather than a flag on `run` because the wire, the form, the admission gate, and the cache key all key on the action already — a flag would have to be threaded through four places that already agree on this one.

## Referenced by

[[website Site]]
