---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Child.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, process, child]
aliases: [Eval Child]
---

# Eval Child

## Purpose

Holds programs that have been started and are still running, so a script can read their output while
they run, feed their input, wait on them with a bound, or stop them.

## Interface

```haskell
data ChildStore
newChildStore :: IO ChildStore
closeChildStore :: ChildStore -> IO ()
startChild :: ChildStore -> FilePath -> [Text] -> IO (IoOutcome Int)
startChildWith :: ChildStore -> FilePath -> [Text] -> [(Text, Text)] -> Bool -> FilePath -> IO (IoOutcome Int)
readChildChunk, readChildErrorChunk :: ChildStore -> Int -> Int -> IO (IoOutcome (Maybe ByteString))
writeChildChunk :: ChildStore -> Int -> ByteString -> IO (IoOutcome ())
closeChildInput :: ChildStore -> Int -> IO (IoOutcome ())
waitChild :: ChildStore -> Int -> IO (IoOutcome Int)
waitChildWithin :: ChildStore -> Int -> Int -> IO (IoOutcome (Maybe Int))
stopChild :: ChildStore -> Int -> IO (IoOutcome Int)
```

A started program is named by an integer token. Its three streams are always pipes.

## Algorithm

Starting creates the process with piped standard streams in binary mode and records it in a table under
a fresh token. Reads take a bounded chunk, and an empty chunk means the stream has ended. Bounded waits
poll the exit code every 10 ms until the limit. Stopping terminates the process and waits for it to exit.
Closing the store stops every process it still holds.

## Negative Logic (Prohibited Paths)

- No token outlives the store that issued it; `closeChildStore` empties the table.
- No read of zero bytes is performed.
- An empty chunk is never treated as a pause; only an ended stream answers `Nothing`.

## Grill Log

- **Q:** Why is a started program held by token rather than returned as a value?
  **A:** A running process cannot be copied safely, and two copies each believing they own its output
  would each read half of it.
- **Q:** Why does closing the store stop children without waiting for them?
  **A:** A child nobody reads from would hold the compiler waiting, so the store asks each one to stop
  and moves on.

## Referenced by

[[Runtime]]
