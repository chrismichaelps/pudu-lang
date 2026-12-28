---
type: module
path: "@root/test/watch-service.mjs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, watch, service, runtime]
aliases: [Watch Service Script]
---

# Watch Service Script

## Purpose and interface

Checks that a service run by `pudu run --watch` keeps its port and its answers while its sources change.
Its argument is the path to the compiler executable. It is a step of the CI workflow, after
[[Watch Script]].

The script creates a temporary project with a service that uses [[Std App Reload]] and a source it
imports, starts the watch, and edits the files. It prints the measured times and the count of answered
requests as one line of JSON when every check holds.

## Checks

- The service answers, and its page answers a revision request with the problem empty.
- A source saved with a mistake leaves the service answering the previous text. The revision answer
  carries the compiler's error at the mistake's line, and the terminal shows the same error.
- Undoing the mistake clears the problem and starts nothing new.
- A source the program does not import is reported as not used, and the service is not started again.
- Requests sent across a change to the imported source are answered, and none is refused while the
  service starts again. This check applies where the system passes a listening socket between starts.
- A second service, which takes twelve seconds to listen, runs beside the first. A request sent while it
  starts again is answered by the new start, and it listens on the same port. The answer is checked
  where the system passes a listening socket between starts.
- The port is closed once the watcher stops.

## Grill Log

- **Q:** Why does the service keep its port across starts? **A:** A request sent between two starts
  must wait for the next start rather than be refused. The check counts refusals during a change to
  show that it does.
- **Q:** Why is an unused source edited as part of this check? **A:** It shows that a change the
  program does not use neither restarts it nor stops it answering.
- **Q:** Why is the no-refusal check skipped on a system without descriptor passing? **A:** There the
  program opens its own socket at each start, so a request between two starts is refused by design.

## Referenced by

[[src/test/_MOC]] · [[Pudu CLI Watch]] · [[Eval Listener]]
