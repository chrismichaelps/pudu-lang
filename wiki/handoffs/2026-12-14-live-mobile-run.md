---
type: handoff
status: ACTIVE
issue: 1202
aliases: [Live Mobile Run]
---

# Live Mobile Run

Issue 1202 adds `pudu ios run --live App.pudu` and `pudu android run --live App.pudu`. The program runs on the developer machine under `pudu run`. The installed application, the live screen, keeps one installed copy and only draws what the program sends. Saving the source starts the program again, and the open application shows the new screen, with no C emitted, no link, no install and no launch.

The design pages are written and the implementation is done. It was checked on an iPhone 18 Pro simulator and an Android emulator: first run, saves, three different programs in turn, a save with a compile error keeps the last screen, and the application closed and reopened.

## Scope

- `pudu_live.c` in the command: the program's end of the connection, with the six host functions routed to it.
- `pudu_live_screen.c` in the application: the screen, which defines `pudu_program_run`.
- The foreign symbol table, which resolves the six host names only when the live address is set.
- The watch loop moved out of the command's main module, taking a plan record. `pudu run --watch` keeps its behaviour.
- The live run command, which picks the port and token, launches the application per platform, and follows the sources.

## Owned files

- `packages/pudu/v0.1/cbits/pudu_live.c`
- `packages/pudu/v0.1/cbits/pudu_live_screen.c`
- `src/Pudu/Foreign/Live.hs`
- `src/Pudu/Cli/Watch.hs`
- `src/Pudu/Cli/Live.hs`

## Known limits

- Physical iPhone and Windows are not supported.
- Assets, permissions, plugins and the manifest need the command to be run again.
- Program state does not survive a save.
- No save-to-screen measurement exists yet.

## Exact next action

review and merge the pull request

## Referenced by

[[handoffs/_MOC]] · [[pudu-live]] · [[pudu-live-screen]] · [[Pudu Foreign Live]] · [[Pudu CLI Watch]] · [[Pudu CLI Live]]
