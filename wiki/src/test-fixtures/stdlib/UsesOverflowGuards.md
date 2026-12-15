---
type: module
path: "@root/test-fixtures/stdlib/UsesOverflowGuards.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Overflow Guards]
---

# Uses Overflow Guards

## Purpose and interface

Digits spelling more than an `Int` holds, arriving wherever a program reads text it did not write: a version, a command line, a pattern, a parser's input, a chunked body, a client hint, and a content length. Each is refused or held at a bound where it is read rather than stopping the program.

Imports:

- `import Std.Args as Args`
- `import Std.Http.Message as Message`
- `import Std.Http.Safe as Safe`
- `import Std.Http.Server.Resilience as Resilience`
- `import Std.Regex as Regex`
- `import Std.Semver as Semver`
- `import Std.Text.Parse as Parse`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Digits spelling more than an `Int` holds, arriving wherever a program reads text it did not write: a version, a command line, a pattern, a parser's input, a chunked body, a client hint, and a content length. Each is refused or held at a bound where it is read rather than stopping the program.

## Referenced by

[[Std Args]] · [[Std Http Message]] · [[Std Http Safe]] · [[Std Http Server Resilience]] · [[Std Regex]] · [[Std Semver]] · [[Std Text Parse]]
