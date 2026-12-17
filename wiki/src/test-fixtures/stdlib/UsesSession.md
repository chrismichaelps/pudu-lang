---
type: module
path: "@root/test-fixtures/stdlib/UsesSession.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Session]
---

# Uses Session

## Purpose and interface

What a session promises.

The claim that matters is that signing in always answers a session with a new name, because that is the whole of the oldest attack against sessions and there is no call here that does otherwise.

Imports:

- `import Std.App.Session {LeftUnused, Live, LivedLongEnough, NoEntropy}`
- `import Std.App.Session as Session`
- `import Std.Http as Http`
- `import Std.Option as Option`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A visitor has a session before saying who they are, and it belongs to nobody.

## Referenced by

[[Std App Session]] · [[Std Http]] · [[Std Option]] · [[Std Result]]
