---
type: module
path: "@root/src/Pudu/Cli/Live.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, live, mobile, run]
aliases: [Pudu CLI Live, Live Mobile Run]
---

# Pudu CLI Live

## Purpose and interface

Owns `pudu ios run --live App.pudu` and `pudu android run --live App.pudu`. The program runs on the developer machine under the evaluator of `pudu run`. The installed application, the live screen of [[pudu-live-screen]], only draws what the program sends across the connection of [[pudu-live]]. Saving the source starts the program again, and the open application shows the new screen. Nothing is emitted as C, linked, installed or launched on a save.

```text
followLive :: (FilePath -> IO Looked) -> LiveAddress -> FilePath -> IO ()
liveBinding :: LiveAddress -> (String, String)
liveSimulatorBinding :: LiveAddress -> (String, String)
liveAndroidCommands :: LiveAddress -> [[String]]
liveApplicationPath :: FilePath -> IO FilePath
openLiveAddress :: IO LiveAddress
```

The module picks a free loopback port and a random token, renders the environment of the program, runs the launch command of the platform, and follows the sources with [[Pudu CLI Watch]]. The check it is given is the one the command uses for `run --watch`: it compiles the program as it is on disk, and returns the sources and any errors.

## Algorithm and invariants

- The port is free at the moment it is chosen and is bound to the loopback address. The token is random for each run, so an address left by an earlier run does not pass the token check of a later one.
- The environment of the program is `PUDU_LIVE` set to `port:token`, together with the watch's own names. Nothing else is added.
- The first run launches the application once. Each later save only starts the program again; the application is not relaunched and not reinstalled.
- The watch uses the same times as `run --watch`: a look at least every 50 ms, and a change settled when two looks 25 ms apart agree. It restarts the program at once when the program exits with status 75, which is the status of a closed screen.
- A save that does not compile prints its errors and leaves the running program, and the screen, as they are. The next save that compiles starts the program again.
- A program that does not check its events leaves the last screen visible. The screen keeps what it last drew until a new connection sends a commit.

Per platform, the launch is:

| Platform | Steps |
| --- | --- |
| iOS simulator | `simctl launch` of the application, with the address in the child environment of the command (`SIMCTL_CHILD_PUDU_LIVE`) |
| Android | `adb reverse` of the port, then `setprop` of `debug.pudu.live` to the address, then `am start` of the application |

The iOS simulator shares the loopback address of the developer machine, so the address reaches the screen directly. The Android device reaches the port through the reverse forward.

## Negative Logic (Prohibited Paths)

- No bytecode sent to the device. A device may not create executable memory, and running the program there would require the evaluator to be packaged with every application. Here the evaluator and its loop compiler already run on the developer machine.
- No emission, link or install on a save. A save restarts only the program, so the time from save to screen is the time of one run of the program and one commit.
- No physical iPhone target. The simulator is the only iOS target, because the address of the developer machine is reached directly only there.
- No Windows target. The live connection uses the platform's loopback socket, which the Windows functions of [[pudu-live]] refuse.
- No persistence of program state. A save starts the program from its beginning.

## Limits

- Files and network used by the program are those of the developer machine, because the program runs there.
- A change to assets, permissions, plugins or the manifest of the application is not visible on a save. The command must be run again, because those are part of the installed application.
- The program's state does not survive a save. A person who wants to keep a value must put it in the source.
- A physical iPhone and Windows are not supported.

## Dependencies and consumers

Depends on [[Pudu CLI Watch]] for the loop, on [[pudu-live]] for the connection, on [[pudu-live-screen]] for the application's side, on the evaluator of [[Pudu CLI]], and on the platform tools `simctl` and `adb` for the launch.

## Tests

`test/live-run.mjs <path-to-pudu>` runs a live run end to end against `examples/mobile/Counter.pudu`, with the script as the screen: a stranger and a wrong token are turned away, a commit and the events it answers cross, and a program whose screen closed ends with status 75. It runs in CI and in `test/gates.sh`, beside `test/watch.mjs`.

## Grill Log

- **Q:** What does a live run bind into the program's environment? **A:** A loopback address under PUDU_LIVE for the host, and a simulator copy under the simulator's child prefix.

- **Q:** Why run the program on the developer machine rather than send bytecode to the device? **A:** A device may not create executable memory, so it cannot run an evaluator unless one is packaged with the application. Packaging it would put the evaluator in every released application. Running here keeps the evaluator and its loop compiler where they already run, and the device only draws. _Rejected:_ packaging the evaluator with the application.
- **Q:** Why does the live run share the times of `--watch` rather than keep shorter ones of its own? **A:** The loop has one set of times, so the screen and the ordinary watch cannot drift apart. Starting the program takes about 110 ms, and the look and settle of about 50 ms and 25 ms are small beside it, so the start remains the largest part of the wait from save to screen.
- **Q:** Why does each run take a new port and token? **A:** A live run is one session. The screen may still hold the address of an earlier run, and a new token makes that address fail the check, so a closed session cannot reach a new one by accident.
- **Q:** Why does a program that does not check events leave the last screen? **A:** A program that never reads an event has nothing to answer, and the screen should not blank out while it runs. The last drawing stays until a commit replaces it.

## Referenced by

[[src/Pudu/_MOC]] · [[Pudu CLI Watch]] · [[Pudu CLI]] · [[pudu-live]] · [[pudu-live-screen]] · [[Pudu Foreign Live]] · [[2026-12-14-live-mobile-run]] · test/live-run
