---
type: module
path: "@root/website/src/Service/Playground.pudu"
fidelity: Active
tags: [website, playground, service]
aliases: [website Service Playground]
---
# Website Playground Service

Chooses the runner from configuration — `off`, `local` (the sandbox on this machine), or a runner's URL — and exposes `run` and `ask`. `remembering` keeps repeatable outcomes by the SHA-256 of action, arguments, and program; questions are never remembered. `gatesFor` builds separate admission gates for runs and questions. The playground carries `nativeOffered` from configuration: the operator's statement that its runner compiles to machine code ([[website Config]]), which is what offers the native control in the view. When native runs are not offered, `run` refuses a native run with the fixed reason `Sandbox.NATIVE_OFF_REASON` before the runner is reached. The sandbox still refuses a native run on any host that cannot isolate it.

Resolved Grill Log: the runner is a record of functions because each constructor closes over its own settings; calls go through a local binding so method dispatch cannot pick a same-named module function.

`UNANSWERED_REASON` is what a reader is told when the site itself failed during a run or a question.

## Grill Log

- **Q:** Are question answers remembered? **A:** No; only repeatable run outcomes are kept, keyed by the SHA-256 of action, arguments, and program, and questions are never remembered.
- **Q:** Must the arguments be part of the remembered key? **A:** Yes; a program run with different arguments can print different output, so the same source under other arguments must not be answered from memory.
- **Q:** Why is the runner a record of functions? **A:** Each constructor closes over its own settings, and calls go through a local binding so method dispatch cannot pick a same-named module function.

## Referenced by

[[website Site]]
