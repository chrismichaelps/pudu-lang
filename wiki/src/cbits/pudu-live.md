---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_live.c"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Tooling]]"
tags: [module, cli, live, mobile, socket]
aliases: [pudu-live, Pudu Live Connection]
---

# pudu-live

## Purpose and interface

The program's end of the live mobile run. The module is compiled into the `pudu` command and linked into the program that `pudu run --live` starts on the developer machine. It carries the six host functions of a mobile program across a local connection to the live screen of [[pudu-live-screen]]. Nothing else in the program crosses that connection.

| Host function | Served by |
| --- | --- |
| `pudu_ui_apply` | `pudu_live_apply`, one commit |
| `pudu_ui_wait` | `pudu_live_wait`, one event |
| `pudu_ui_event_detail` | the detail word of the last wait |
| `pudu_ui_event_word_count` | the word count of the last wait |
| `pudu_ui_event_word` | one word of the last wait |
| `pudu_ui_event_text` | the text of the last wait |

The address is read from the `PUDU_LIVE` environment variable, which holds `port:token`. The environment variable is set by [[Pudu CLI Live]] and is absent in every other run, so the functions refuse when it is absent.

## Behavior

- The first call listens on the port of `PUDU_LIVE`, on the loopback address only. It accepts connections until one presents the 32-byte token. The whole token must arrive within one second of the connection being accepted. One deadline, read from the monotonic clock, covers every read of the token, and before each read the connection is polled for the time that remains. A connection that sends nothing, sends a wrong token, or sends the token too slowly (for example one byte at a time) is closed without a reply, and the next connection is accepted. Once a connection has presented the token, further connections are refused.
- The handshake is bounded by `PUDU_LIVE_PATIENCE_MS`, which is 1000 in the module's enum. The static helper `pudu_live_token(int screen, char *into)` reads the token from the connection and returns 1 only when the full token arrived before the deadline. The socket receive timeout is not used for the handshake.
- `pudu_live_apply` sends the instruction bytes of one commit. The commit is a 4-byte little-endian length followed by the bytes. It returns after the bytes are written to the connection.
- `pudu_live_wait` reads one event. An event is, in order, all values little-endian:
  1. an 8-byte value, the event tag: its low 4-byte word, then its high 4-byte word;
  2. three 4-byte words: the detail, the word count and the text length;
  3. the words, the word count giving how many follow, each a 4-byte word;
  4. the text, of the text length, with no prefix of its own.
- The detail, the words and the text of an event stay valid until the next call to `pudu_live_wait`. The accessors read those buffers and do not copy them.
- When the screen closes the connection, or the connection fails for good, `pudu_live_wait` answers the stopped event, so the program ends as it does on a device.
- After the stopped event the process exits with status 75. A program that calls `pudu_live_wait` again after that is ended at once with status 75, before any other work.
- On Windows every function refuses with a message on standard error and does not open a socket.

## Invariants

- The listening socket is bound to the loopback address and to no other address.
- A connection that has not presented the token receives no instruction and sends no event.
- Each commit reaches the screen whole. A length prefix is never sent without its bytes.
- The event buffers belong to the module. A value returned by an accessor is read before the next wait.
- Exit status 75 is used only for the stopped event, never for a failure of the program's own work.

## Negative Logic

- No acknowledgement of a commit. The connection keeps the order of bytes, and a reply for each commit would hold the program at the speed of the screen.
- No reconnection by the program. The screen connects, and the program listens; a program never dials out.
- No second listener. A program that calls the first function again reuses the connection it already has; the listener is closed once a screen has connected.
- No encryption. The connection carries only the loopback address and the token, and the module does not take any other network address.
- No use of the environment after the first call. The address is read once, so a later change does not move the listener.

## Dependencies and consumers

Depends on the sockets of the platform, on the environment, and on the process exit. The screen side is [[pudu-live-screen]]. The address is set by [[Pudu CLI Live]] and the watch loop that restarts the program is [[Pudu CLI Watch]]. The six host function names are resolved by [[Pudu Foreign Live]] when the program calls them through the library `c`.

## Resolved Grill Log

- **Q:** Why a token? **A:** Any process on the developer machine can reach a loopback port, and the port number is visible to them. The token limits the connection to the screen that the run started. A connection that does not present it is closed before any byte of an instruction is read. _Rejected:_ a fixed port with no check.
- **Q:** Why does the program listen and the screen connect? **A:** The screen outlives many starts of the program. Each save starts the program again, and the screen is the one that keeps trying until a listener answers. If the program dialled out, every start would need the screen to know a new address. _Rejected:_ the program connecting to a port the screen opens.
- **Q:** Why is there no acknowledgement for a commit? **A:** The connection keeps the order of the bytes and holds its own buffer. An acknowledgement per commit would make a program that sends quickly wait on the screen. The buffer bounds how far ahead the program can run. _Rejected:_ a reply per commit.
- **Q:** Is a per-read receive timeout enough to bound the handshake? **A:** No. It restarts with every byte, so a local process trickling bytes held the single accept loop indefinitely and kept the real screen out. Decision: a single deadline for the whole token, polled per read. (2026-12-14, #1210)
- **Q:** Why does one wait deliver the whole event? **A:** The program reads one event in one call, so the accessors need no second round trip to the screen. The buffers last until the next wait, so the accessors read memory the module already holds.
- **Q:** Why exit with status 75 rather than a success status? **A:** A closed screen is not a failure of the program, and a successful exit would read as the program finishing its work. Status 75 names a temporary failure, so the watch loop of [[Pudu CLI Watch]] restarts the program when the next screen opens.

## Referenced by

[[src/cbits/_MOC]] · [[pudu-live-screen]] · [[Pudu Foreign Live]] · [[Pudu CLI Live]] · [[Pudu CLI Watch]] · [[2026-12-14-live-mobile-run]] · [[test/live-run]]
