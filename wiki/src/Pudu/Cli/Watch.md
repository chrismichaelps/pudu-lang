---
type: module
path: "@root/src/Pudu/Cli/Watch.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, watch, run]
aliases: [Pudu CLI Watch, Watch Loop]
---

# Pudu CLI Watch

## Purpose and interface

The watch loop behind `pudu run --watch`, moved out of the command's main module so that the live mobile run of [[Pudu CLI Live]] uses the same loop. The loop takes a plan, looks at the sources and the `--also` paths, compiles the program on every change, and starts the program as a separate process when the change reaches it. The loop is the only owner of a restart.

```text
data WatchPlan = WatchPlan
  { watchAlso :: [FilePath]
  , watchPath :: FilePath
  , watchCarried :: [String]
  , watchBindings :: [(String, String)]
  , watchCheck :: FilePath -> IO Looked
  , watchAgain :: Maybe ExitCode
  }
data Looked = Looked
  { lookedReads :: Map Text ByteString
  , lookedProblem :: Maybe (Text, Text)
  }
ordinaryWatch :: (FilePath -> IO Looked) -> [FilePath] -> FilePath -> [String] -> WatchPlan
watchOptions :: [FilePath] -> [String] -> Either String ([FilePath], FilePath, [String])
watchProgram :: WatchPlan -> IO ()
```

`watchCheck` is supplied by the command. It compiles the program as it is on disk and returns every source the program is made of, with the digest of its text, and the reasons it cannot run, one for a terminal and one as plain text. For `pudu run --watch` it is the check of [[Pudu CLI]]. `watchAgain` is the optional exit status that starts the program again with no change in any source. The timings are not in the plan: the loop has one set, given below.

## Behavior

- Before the first start, and on every change, the program is compiled. Its errors are printed on the terminal and written as plain text to the file that `PUDU_WATCH_PROBLEM` names, which is replaced each time and is empty when there are no errors.
- A program that does not compile is never started. Until it compiles the loop waits for the next change.
- The first start is `PUDU_WATCH=1`. The program runs as this same executable, with `run`, the program's path and its arguments.
- The environment of a start has `PUDU_WATCH` (the start, from 1), `PUDU_WATCH_CHANGED` (the names that changed since the start before, one per line), `PUDU_WATCH_PROBLEM` (the file of the errors), `PUDU_WATCH_LISTENERS` (the socket of [[Eval Listener]]), and the plan's own bindings. The inherited environment is kept for every other name.
- The loop watches the sources under the project root and every file under each `--also` path, as [[Pudu CLI Watch Stamps]] reads them. A change is seen once the files have stayed still for the settle time.
- A change that does not compile prints the errors and leaves the running program as it is. Its names are kept for the next start.
- A change to a source whose text the program was compiled from starts it again. So does a change to `pudu.toml`, or to any file under an `--also` path. A change to any other source prints "nothing the program uses" and starts nothing. A source whose text is the same as before, such as one only touched, counts as unchanged.
- While the program is running, the names of the changes that did not start it are collected, and the next start is told all of them.
- A program that has stopped on its own is started again by any change to a watched file once the program compiles, used or not.
- When the program exits with `watchAgain`, the loop starts it again at once, without a change. The live run uses status 75, the status of a closed screen.
- Timing is one set in the loop. A look is at least 50 ms after the last, and after a look with no change the next waits twenty times as long as the look took, so looking takes about a twentieth of the time. A change is settled when two looks 25 ms apart agree. A listening socket the program has not asked for in the time [[Eval Listener]] gives it is released.
- The loop keeps from a check only its result, the texts' digests and the errors. It collects memory after each check, so the waiting process does not hold the compiled program.

## Invariants

- The program is run as a separate process. The loop never runs the program in its own process.
- At most one program runs at a time. A restart stops the running program first, and waits for it to end.
- A program is started only from sources that compiled, and its environment names the sources it was compiled from.
- A listening socket the program asks for is opened once for the whole watch, and survives a restart.
- The loop does not start anything when the watched path, the program, or an `--also` path is missing; it exits with the reason.

## Negative Logic

- No start on a check that fails. A failure keeps the running program and reports the errors.
- No restart for a change to a source the program does not use, while the program runs.
- No restart on exit by default. Without `watchAgain`, a program that exits leaves the loop waiting for the next change.
- No timing from the plan. The loop reads its own constants and does not take them from the caller.
- No shared state between starts. A start sees the sources as they are when it starts, and the loop carries only the names and the digests.

## Dependencies and consumers

Depends on [[Pudu CLI Watch Stamps]] for the look, on [[Eval Listener]] for the sockets, on [[Pudu CLI Terminate]] for stopping when the supervisor asks, and on the process runner. Consumers are the `run --watch` route of [[Pudu CLI]], which supplies the check, and the live run of [[Pudu CLI Live]], which sets its own environment and status.

## Grill Log

- **Q:** When does a saved program restart? **A:** Only after the sources have stayed still for the settle time, and only when the text of a source the program uses has changed, or a manifest or an `--also` file has changed.
- **Q:** Why compile before stopping the running program? **A:** A save written with a mistake would otherwise stop a working service and leave it stopped until the mistake is fixed. Checking first keeps the program answering, and the page that it serves is told why the edit is not shown. _Rejected:_ stopping and reporting the error at the next start.
- **Q:** Why compare the text a program was compiled from rather than the times of its files? **A:** A touch or an editor's temporary write changes a time without changing the program. Comparing the text restarts a service only for a change it would compile differently.
- **Q:** Why are unused sources watched at all? **A:** A module that is about to be imported is invisible to the import graph until the edit that adds the import, and by then it may already have been saved. A change to an unused source is reported as unused and starts nothing. _Rejected:_ watching only the sources the program imports.
- **Q:** Why does the loop run the program as a separate process? **A:** A program that fails or exits should not take the loop with it, and a fresh process starts from the program's initial state, which is what a save means.
- **Q:** Why does the loop wait for the settle time before it restarts? **A:** An editor may write a file in several steps, and each step changes the stamp. Starting on the first step would run a program on a partial file.
- **Q:** Why does the live run restart on status 75? **A:** Status 75 is the exit of a program whose screen closed. The screen is gone, so the program cannot run again until it is open. The next start therefore waits for the screen to open again. Restarting on that status makes the loop start the program at once when the screen is back, with no source change needed. The plan carries the status, so `--watch` has none and its behaviour is unchanged.
- **Q:** Why is the look paced by its own cost? **A:** A project with many files would otherwise spend much of the watch's time reading stamps while the program runs. Pacing keeps the look to about a twentieth of the time, however many files there are.

## Referenced by

[[src/Pudu/_MOC]] · [[Pudu CLI Live]] · [[Pudu CLI]] · [[Pudu CLI Watch Stamps]] · [[Eval Listener]] · [[2026-12-14-live-mobile-run]]
