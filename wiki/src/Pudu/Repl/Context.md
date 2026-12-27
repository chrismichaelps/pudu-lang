---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Context.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: SHALLOW
coupling: 2.0
interface_stability: 0.85
tags: [module, shallow]
aliases: [Repl Context]
---

# Repl Context

## Purpose

Hold the state every prompt command reads and writes, so that one record travels through the loop and into each command.

## Interface

### Signatures

The record's fields are the session state. The entry point's options, the visible names for completion, settings, the current session, the undo stack, the evaluation context, the last result not yet named `it`, the queue of lines waiting to be read, the macros, and the last command each occupy one field.

```haskell
data ReplContext = ReplContext
  { contextOptions :: !ReplOptions
  , contextVisible :: !(IORef CompletionSource)
  , contextSettings :: !(IORef ReplSettings)
  , contextCurrent :: !(IORef Session)
  , contextUndo :: !(IORef [Session])
  , contextHeld :: !(IORef (Maybe Held))
  , contextPending :: !(IORef [Pending])
  , contextMacros :: !(IORef (Map Text Text))
  , contextRepeat :: !(IORef (Maybe Text))
  , contextRuntime :: !EvaluationContext
  }
adoptSession :: ReplContext -> Session -> InputT IO ()
refreshNames :: IORef CompletionSource -> Session -> IO ()
say :: Text -> InputT IO ()
```

### Governance

- The context holds the options the entry point chose, the settings the reader turned on, and the session. Settings are a separate field from the options because they change during the session.
- The queue of waiting lines is held here, not in the loop. Loading a file restarts the evaluation context while a script is still being read, and the queue outlives that restart.
- `say` prints one line. Commands report through it so that output order is the order of the calls.

### Linkage

- **Consumed by:** [[Repl Dispatch]], [[Repl Script]], [[Repl Startup]], [[Repl Shell]], [[Repl Listing]], [[Repl Held]].
- **Consumed by:** [[Pudu REPL]].

## Algorithm

Build the context once at startup from the entry point's options and the startup files, then pass it to every command. Each command reads the fields it needs and returns the context for the next entry.

## Negative Logic (Prohibited Paths)

- No command decides its behaviour from a field it does not own. The context is a carrier, not a source of policy.
- The context does not hold terminal handles. Reading and writing the terminal stays in [[Pudu REPL]] and [[Repl Script]].

## Edge Cases

- A load that fails keeps the previous evaluation context, so the context still names a working scope.
- A reset replaces the session but keeps the settings, the macros and the queue.

## Depth

DEPTH 0.3 (SHALLOW by intent). It is a record and one output helper; behaviour belongs to the commands that read it.

## Grill Log

- **Q:** Why is the queue of waiting lines in the context? **A:** Loading a file restarts the evaluation context while a script is still being read, and the queue outlives that restart. _Rationale:_ a queue stored with the evaluation context would be lost at the restart and the rest of the script would be skipped. _Rejected:_ a queue owned by the loop; a queue owned by the evaluation context.
- **Q:** Why does `say` print one line rather than a block? **A:** Every command answers in lines, and a single output path keeps ordering and the interrupt behaviour in one place. _Rationale:_ one call site per line makes the output order the call order. _Rejected:_ commands writing to the terminal directly.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
