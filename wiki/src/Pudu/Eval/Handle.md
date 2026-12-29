---
type: module
path: "@root/src/Pudu/Eval/Handle.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, io, streaming]
aliases: [Eval Handle]
---
# Eval Handle
## Purpose
Own one evaluation's open file handles and expose chunked reads/writes through opaque tokens.
## Interface
Opens readers/writers/appenders, reads and writes byte chunks, flushes/closes one handle, and closes
the remaining handles in that evaluation's store at teardown.
## Governance and algorithm
Tokens are never reused within a store; EOF is distinct from an empty chunk; host exceptions are
caught into `IoOutcome`; teardown flushes buffered output. Stores are never process-global, so one
evaluation cannot resolve or close another evaluation's token.

Opening waits: a named pipe opens once its other end does, and only the thread that opens it is held, as in the native runtime. A failure names the operation `openFile` on both engines.

A pipe or a device is read with the system call itself, on its descriptor, until the count is met or its writers are gone; any other file is read through its buffer. A pipe's lock is held while a read waits, so closing it from another thread answers at once and the descriptor closes when that read ends. An interrupt ends a waiting open or read. On Windows every file is read through its buffer.

## Seeking readers

`seekHandleAt` refuses a negative position with a fixed message, returns the closed-handle failure for an unknown token, refuses a handle opened for writing, and otherwise moves a reader to the absolute position.

## Grill Log
- **Q:** Store `Handle` directly in runtime values? **A:** No. _Rationale:_ evaluator values copy,
  while a stream position is one identity-bearing resource. _Rejected:_ finalizer-only cleanup.
- **Q:** Share one table between embedded programs? **A:** No. _Rationale:_ program teardown must
  close only resources acquired by that program. _Rejected:_ process-global clearing.
- **Q:** Is a position past the end of a file an error? **A:** No. The next read finds the end.
- **Q:** Open a pipe without waiting and report that no reader is there? **A:** No. The answer would depend on the order in which two threads run, and the native executable waits (#1504).
- **Q:** Read a pipe through the runtime's event manager like any other handle? **A:** No. It does not report the end of a named pipe on every platform, so a read that was already waiting when the writer closed never returned (#1504).

## Referenced by
[[src/Pudu/Eval/_MOC]] · [[Std Io]] · [[Eval Effect]]
