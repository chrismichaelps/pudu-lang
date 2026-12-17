---
type: module
path: "@root/test-fixtures/stdlib/UsesStreams.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Streams]
---

# Uses Streams

## Purpose and interface

What a stream promises: a file is read a chunk at a time, a bracket closes what it opened, and what a reader sees does not depend on how the file happened to be divided. Each check answers 1 when it holds.

Imports:

- `import Std.Bytes as ByteSeq`
- `import Std.Env as Env`
- `import Std.Fs as Fs`
- `import Std.Io as Io`
- `import Std.Io {IoError, NotFound, Reader, Writer}`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Where this machine puts what a program does not intend to keep, rather than one machine's spelling of it. A directory of this run alone, so runs at the same time never meet.

## Referenced by

[[Std Bytes]] · [[Std Env]] · [[Std Fs]] · [[Std Io]] · [[Std Result]]
