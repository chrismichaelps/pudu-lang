---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Terminate.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, signals, runtime]
aliases: [Cli Terminate]
---

# Cli Terminate

## Purpose

Makes `SIGTERM` interrupt the calling thread the same way Ctrl-C does, so the cleanup around a running
child process executes when a supervisor asks the program to stop.

## Interface

```haskell
interruptOnTerminate :: IO ()
```

On platforms with POSIX signals, the call installs a `SIGTERM` handler that throws `UserInterrupt` to the
thread that made the call. On other platforms it does nothing.

## Algorithm

Capture the calling thread's identifier. Install a handler for `SIGTERM` that throws `UserInterrupt` to
that identifier, so the exception unwinds through the enclosing cleanup.

## Negative Logic (Prohibited Paths)

- No handler is installed on a platform without POSIX signals.
- The handler does not terminate the process directly, since that would skip the cleanup it exists to run.

## Grill Log

- **Q:** Why throw the interrupt to the caller's thread rather than exit?
  **A:** Exiting from the handler ends the process where it stands and leaves a started child running and
  holding its port. Raising the same exception Ctrl-C raises lets the cleanup stop the child first.

## Referenced by

[[Runtime]]
