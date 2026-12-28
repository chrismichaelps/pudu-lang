---
type: module
path: "@root/website/src/App/Playground.pudu"
fidelity: Active
tags: [website, application, playground]
aliases: [website App Playground]
---
# Website App Playground

The playground's commands, registered on both mediators. `RunProgram` and `AskQuestion` each pass
through an admission behavior that asks the reader's gate how long they must wait; a reader over
their allowance is answered at once with the refusal the playground always gave, and nothing runs. A
playground that runs nothing counts nothing. The handlers call [[website Service Playground]]
unchanged; a run passes the command's `arguments` line through with its source and action. A post-processor writes one information event per run with its action, result, and
elapsed time; the reader's address is never logged.

Resolved Grill Log: admission is a behavior because it decides whether the handler runs at all.
_Rejected:_ admission inside the route (each router kept its own copy); logging the reader (an
address is personal data the site does not keep).

## Grill Log

- **Q:** Why is admission a behavior rather than a check inside the route? **A:** A behavior decides whether the handler runs at all, and one admission path serves both routers.
- **Q:** Is the reader's address logged with each run? **A:** No; the audit event carries the action, result, and elapsed time only.

## Referenced by

[[website Site]]
