---
type: module
path: "@root/test-fixtures/stdlib/UsesTextBuilderSourceAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Text Builder Source All]
---

# Uses Text Builder Source All

## Purpose and interface

Read a run of bytes back as text, answering the empty string if it is not valid text — every run this fixture builds is, so an empty answer where one was not expected is a failure rather than a decoding accident.

Imports:

- `import Std.Bytes as Bytes`
- `import Std.Option as Option`
- `import Std.Result as Result`
- `import Std.Text.Builder as Builder`
- `import Std.Text.Source as Source`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** One piece at a time, counted as pieces rather than as characters.

## Referenced by

[[Std Bytes]] · [[Std Option]] · [[Std Result]] · [[Std Text Builder]] · Std Text Source
