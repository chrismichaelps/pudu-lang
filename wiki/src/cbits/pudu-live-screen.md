---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_live_screen.c"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Tooling]]"
tags: [module, host, live, mobile]
aliases: [pudu-live-screen, Pudu Live Screen]
---

# pudu-live-screen

## Purpose and interface

The live screen: the one installed application of a live mobile run. It defines `pudu_program_run`, the entry that the application build packages in place of a compiled program. Every host capability, permission, plugin and asset in the application is the application's own; the screen adds no host of its own and draws only what the connected program sends. The connection side is [[pudu-live]].

```text
int pudu_program_run(int argc, char **argv)
```

The entry returns 0 when the host reports a stop and 1 when the reader thread cannot start; otherwise it does not return while the application is open. Its host functions, `pudu_ui_apply` and `pudu_ui_wait` with the accessors, are the ones of the device host in [[pudu-ios-host]] and [[pudu-android-host]].

## Behavior

- A reader thread connects to the address the screen has (see Address below), sends the token, and then reads commits. Each commit is a 4-byte little-endian length and its instruction bytes. The reader applies each commit in arrival order.
- On Apple platforms the reader hands each commit to a block on the main run loop, and the block applies it there; the reader waits until the block has run. On Android `pudu_ui_apply` already posts to the main thread, so the reader calls it directly.
- The program thread calls `pudu_ui_wait` for events of the device host. Each event is sent to the connected program as the event encoding of [[pudu-live]]. An event with no connected program is dropped.
- The connection becomes the target of events just before the first commit of the current connection is applied, because the host may answer that commit. An event raised before that point is dropped, not held.
- A commit longer than 64 MiB (67108864 bytes) is not shown. The reader checks the length before it reads the body, prints `PUDU_LIVE a commit is larger than 64 MiB; it was not shown` on standard output, and closes the connection. It then connects again after the usual pause, and the program's next write or read on that connection fails, so the program ends with status 75.
- The first commit of a connection is prefixed with the RESET instruction. RESET clears the screen, and the commit that follows builds the new screen, so the old screen stays visible until the new one is ready and the two changes land in one commit.
- When the connection ends, the reader waits a short pause and connects again. The pause is the same for every end, so a program that is not running leaves the screen retrying at a steady rate.
- The address is taken from the `PUDU_LIVE` environment variable on a simulator. The screen writes the value it was given into a file in the application's temporary directory, so a later start from the application's icon, which carries no environment, reads the same address. On Android the address is the `debug.pudu.live` system property, and the port is reached through the reverse forward set up by [[Pudu CLI Live]].

## Invariants

- On Apple platforms every UI change happens on the main run loop, never on the reader thread.
- One connection carries one token. A reconnect presents the token again.
- Events are sent in the order the program produced them, and only to the connection that is current when they are sent.
- The RESET prefix appears once per connection, on its first commit.

## Negative Logic

- No second host. The screen is a program source, so a released application carries none of its code: the build that ships to a store packages a compiled program, not this file.
- No events on a connection before its first commit. A tap on the old screen would otherwise reach the new program, which never drew the control that was tapped.
- No queue of events for a missing program. The screen is not the owner of program state, and a stored event would reach a program that did not ask for it.
- No reconnect before the pause. A program that stops and starts quickly does not see the screen dial it in a tight loop.
- No direct UI work on the reader thread on Apple platforms.

## Dependencies and consumers

Depends on [[pudu-live]] for the wire format, on the device host of [[pudu-ios-host]] and [[pudu-android-host]] for `pudu_ui_apply`, `pudu_ui_wait` and the accessors, on [[pudu-ios-window-scene]] for the single window scene, and on the application build of [[Backend Toolchain App]], which packages this file in place of the compiled program. [[Pudu CLI Live]] sets the address.

## Resolved Grill Log

- **Q:** Why is the screen a program source and not a mode of the host? **A:** The host is the same code in a released application and in a live one. A mode inside it would ship with every release, and every release would carry a socket reader it never uses. Packaging the screen in place of the program keeps the host unchanged and keeps a released application free of the live code. _Rejected:_ a runtime flag in the host.
- **Q:** Why do events wait for the first commit of the connection? **A:** The person may tap the old screen while the program is restarting. The old controls belong to the old program. If those events reached the new program, they would act on a control the new program did not draw. Dropping them until the first commit makes the new screen the only one that receives taps. _Rejected:_ holding the events until the commit, because a held tap would still reach the new program.
- **Q:** Why is the RESET prefix sent with the first commit and not as its own message? **A:** One commit is one change on screen. A separate reset would show an empty screen between the two messages, and the old screen would be lost before the new one was ready.
- **Q:** Why does the screen keep the address in the temporary directory? **A:** An application started from its icon has no environment, so the address must be stored by the run that installed it. The temporary directory is the place the platform keeps data that may be removed, so a removed address only means the next start from the icon waits for the next live run.
- **Q:** What keeps other software on the developer machine from reading the token or drawing on the application? **A:** Nothing on the screen side proves who listens. The screen connects to the port in the address and sends the token to whatever accepts the connection, so software already running on the same machine or emulator that takes the port could read the token and draw on or send events to the development application. The link is loopback only, and the program turns away a connection that does not present the token. On Apple platforms the address is stored in plain text in the temporary directory; on Android it is the `debug.pudu.live` system property, which other applications on that device can read. Accepted because the live screen is a development build only, never part of a packaged application, and the program's data stays on the developer's machine.
- **Q:** Why a fixed pause before reconnecting? **A:** A restarted program takes a moment to listen again, and a connection attempt that fails at once would repeat in a tight loop while the program is down. A fixed pause gives the program time to listen and keeps the attempts at a steady rate.

## Referenced by

[[src/cbits/_MOC]] · [[pudu-live]] · [[pudu-ios-host]] · [[pudu-android-host]] · [[Pudu CLI Live]] · [[2026-12-14-live-mobile-run]]
