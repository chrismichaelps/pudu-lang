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

The watch loop behind `pudu run --watch`, moved out of the command's main module so that the live mobile run of [[Pudu CLI Live]] uses the same loop. The loop takes a plan, looks at the source stamps, and starts the program as a separate process each time the sources change. The loop is the only owner of the restart.

```text
data WatchPlan = WatchPlan
  { watchAlso :: [FilePath]
  , watchPath :: FilePath
  , watchCarried :: [String]
  , watchBindings :: [(String, String)]
  , watchLook :: Int
  , watchSettle :: Int
  , watchAgain :: Maybe ExitCode
  }
watchProgram :: WatchPlan -> IO ()
```

The field names are those of the module. `watchLook` and `watchSettle` are in microseconds. `watchAgain` is the optional exit status that starts the program again without a change in any source.

## Behavior

- For `pudu run --watch` the plan has the source paths of the program, no extra paths beyond them, the program and its arguments as given, the environment `PUDU_WATCH` and `PUDU_WATCH_CHANGED`, 250 ms between looks, 100 ms of settling, and no restart status.
- The loop polls the source stamps every `watchLookEvery` milliseconds. It takes the extra paths of the plan into the stamps as well.
- When a stamp changes, the loop waits `watchSettle` milliseconds with no further change, so that a save written in several steps starts one run. Then it starts the program again as a separate process with the plan's arguments and environment.
- `PUDU_WATCH` and `PUDU_WATCH_CHANGED` are set on every run, as the watch command sets them today. The plan's extra environment bindings are added to those two.
- When the program exits with `watchRestartOn`, the loop starts it again at once, without waiting for a change. Any other exit leaves the loop waiting for the next change.

## Invariants

- The program is run as a separate process. The loop never runs the program in its own process.
- At most one program runs at a time. A restart stops the running program first.
- The timings of a plan are the ones it carries. The loop holds no timing of its own.
- With no restart status in the plan, the loop never starts a program without a change.

## Negative Logic

- No shared state between runs. A run sees the sources as they are when it starts, and nothing the loop holds carries over.
- No restart on exit by default. For `--watch`, a program that exits leaves the loop waiting, as it does today.
- No timing that is not in the plan. The loop reads the plan's numbers and does not default them.

## Dependencies and consumers

Depends on the file system stamps of the sources and on the process runner of [[Pudu CLI]]. Consumers are the `run --watch` route of [[Pudu CLI]] and the live run of [[Pudu CLI Live]], which sets its own paths, environment and times.

## Grill Log

- **Q:** When does a saved program restart? **A:** Only after the sources have stayed still for the settle time, which is measured in microseconds.

- **Q:** Why a plan record and not the loop's arguments? **A:** The live run needs the same loop with shorter times, an extra path and the address in the environment. A record keeps the loop to one definition, and the two callers differ only in the values they fill in. _Rejected:_ a second loop for the live run, which would drift from the watch behaviour.
- **Q:** Why does the live run restart on status 75? **A:** Status 75 is the exit of a program whose screen closed. The screen is gone, so the program cannot run again until it is open. The next start therefore waits for the screen to open again. Restarting on that status makes the loop start the program at once when the screen is back, with no source change needed. The plan carries the status, so `--watch` has none and its behaviour is unchanged.
- **Q:** Why does the loop wait for the settle time before it restarts? **A:** An editor may write a file in several steps, and each step changes the stamp. Starting on the first step would run a program on a partial file, so the loop waits until the stamps stop changing for the settle time.
- **Q:** Why does the loop run the program as a separate process? **A:** A program that fails or exits should not take the loop with it, and a fresh process starts from the program's initial state, which is what a save means.

## Referenced by

[[src/Pudu/_MOC]] · [[Pudu CLI Live]] · [[Pudu CLI]] · [[2026-12-14-live-mobile-run]]
