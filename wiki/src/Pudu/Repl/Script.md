---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Script.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.35
depth_status: SHALLOW
coupling: 2.0
interface_stability: 0.85
tags: [module, shallow]
aliases: [Repl Script]
---

# Repl Script

## Purpose

Hold the lines that the loop reads before it reads the terminal, so that a file, a macro and the keyboard are read by the same loop.

## Interface

### Signatures

```haskell
data Pending  -- constructors PendingLine and PendingEnd are not exported
enqueue :: IORef [Pending] -> [Text] -> IO Bool
deepestScript :: Int   -- 64
abandon :: IORef [Pending] -> IO ()
nextLine :: IORef [Pending] -> Text -> InputT IO (Maybe Text)
nextContinuation :: IORef [Pending] -> Text -> InputT IO (Maybe Text)
```

### Governance

- A queue is used rather than a second loop. One loop reads every entry, so continuation, blocks, undo and session replacement behave the same in a file as at the keyboard.
- `enqueue` puts the new lines and an end mark in front of what is already waiting, so a script that runs another script reads the inner lines first.
- At most `deepestScript` (64) texts may be reading one another. Each text waiting in the queue owns one end mark, so the end marks in the queue count the texts in progress.
- A text past that depth is not taken: `enqueue` answers `False`, the whole queue is dropped, and the reader is told the scripts stopped. A script that reads itself would otherwise never end, and dropping what waits keeps the stop from resuming later at the prompt.
- An end mark inside an unfinished entry ends that entry as an empty line does. A script therefore cannot leave a block open and capture the keyboard.
- Used by `:script`, `:cmd`, macros, `:` (repeat) and the startup file.

### Linkage

- **Requires:** [[Repl Context]].
- **Consumed by:** [[Repl Dispatch]], [[Repl Startup]], [[Pudu REPL]].

## Algorithm

`nextLine` takes the first queued line when there is one. An end mark is returned as an empty line to the loop. When the queue is empty, `nextLine` reads the terminal. `enqueue` prepends the given lines followed by one end mark, unless the queue already holds `deepestScript` end marks. In that case it empties the queue and answers `False`; otherwise it answers `True`.

## Negative Logic (Prohibited Paths)

- No separate read loop and no evaluation in this module.
- A script never reads a line from the terminal while its own lines are still queued.

## Edge Cases

- An interrupt empties the queue, so a script stops at the prompt rather than continuing after the reader pressed Ctrl-C.
- An empty script enqueues only the end mark, which costs one empty entry and nothing else.
- A text that reads itself stops at the sixty-fifth nesting: the sixty-fifth `enqueue` answers `False` and no line of that text is read.
- A refused text drops lines that were queued before it was read, including lines of the outer scripts. The reader sees the stop message once.

## Depth

DEPTH 0.35 (SHALLOW by intent). A queue and a reader; the loop does the work.

## Grill Log

- **Q:** Why does the queue refuse a text at a depth rather than track file names to detect a cycle? **A:** A depth limit bounds every case, including a cycle made by text from `:cmd` or a macro, which has no file name to remember. _Rationale:_ a text that reads itself would otherwise grow the queue without end. _Rejected:_ remembering file names; text produced by `:cmd` or a macro has none.
- **Q:** Why a queue rather than a second loop? **A:** One loop reads every entry, so continuation, blocks, undo and session replacement behave the same in a file and at the keyboard. _Rationale:_ a second loop would duplicate the entry rules and let them drift apart. _Rejected:_ a nested loop per script; a script that evaluates its lines without the prompt's rules.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
