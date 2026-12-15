---
type: module
path: "@root/test/live-run.mjs"
fidelity: Active
subsystem: "[[Tooling]]"
tags: [test, cli, live, mobile, socket, handshake]
aliases: [Live Run Gate]
---

# Live Run Gate

## Purpose and interface

Plays the screen of a live run for `examples/mobile/Counter.pudu`. The script starts the program under `pudu run` with `PUDU_LIVE` set to `port:token` on a free loopback port, then connects as the screen and checks the connection of [[pudu-live]] end to end. It is the gate for [[Pudu CLI Live]]. Usage: `node test/live-run.mjs <path-to-pudu>`. Without the executable argument it runs `pudu` from the path. On success it prints one line naming the three checks, and it exits with status 0 only when every assertion holds.

The token is a fixed 32-byte value in the script. The program reads its address from the environment, so the script needs no other input.

## Algorithm and invariants

The cases run in this order, each on the same listener:

1. An HTTP request is sent as the first bytes of a connection. The program closes that connection without a reply, and the script waits for the close.
2. A wrong token of the same length is sent. The program closes that connection without a reply.
3. The right token is sent one byte every 400 ms, so the last byte arrives more than a second after the connection was accepted. The program closes that connection without a reply. The whole token had one second, and this connection used more.
4. The right token is sent at once. The first commit shows `Count: 0`. Three taps are each written as one event, and each answer is a commit showing the next count, `Count: 1`, `Count: 2`, and `Count: 3`.
5. The screen closes its connection. The program ends with status 75, and the script checks that status.

Each commit is a 4-byte little-endian length followed by its bytes. The script reads whole commits only, so a partial commit never counts as an answer.

The watchdog kills the program after 60 seconds, so a program that never listens or never exits fails the run rather than hanging it.

## Failure behavior

A failed assertion throws out of the run and the program is killed in the cleanup. The standard error of the program is kept and printed with the failure, so a refusal from the program is visible. A program that does not listen within 60 seconds fails with `the program never listened`.

## Grill Log

- **Q:** Why is the slow-token case in the run? **A:** The earlier cases never exercised the whole-token deadline. A wrong token and a stranger both fail at once, so a handshake that restarted its timer with each byte would still pass them. The slow case sends the right token with a gap of 400 ms between bytes, which is only refused when the deadline covers the whole token. (2026-12-14, #1210)
- **Q:** Why does the screen answer taps in the run rather than only checking the first commit? **A:** The first commit proves the handshake, but not that events cross back. Three taps, each answered with the next count, prove both directions of the connection and the order of the commits. (2026-12-14, #1210)

## Referenced by

[[src/_MOC]] · [[pudu-live]] · [[Pudu CLI Live]]
