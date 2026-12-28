---
type: module
path: "@root/lib/Std/App/TestClient/Line.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, testing, websocket]
aliases: [Std App TestClient Line]
---
# Std App TestClient Line
## Purpose
The two ends of a WebSocket conversation held in one test: the application's end on a thread of its own, and the test's end in the test.
## Interface
`opening(headers)` — the headers of a request that opens a WebSocket, with the test's own headers over them. `held(carrier, run)` — runs both ends until the test's `run` returns, and reports why the application's end failed when it did.
## Governance and algorithm
**Each end reads what the other wrote.** Two bounded channels carry the bytes, one in each direction, with room for 1024 messages each. The application's end and the test's end each read one and write the other.

**The application's end runs on its own thread.** The application answers the upgrade and runs its conversation there, while the test runs its own end in the test thread. A failure on either end is caught and reported, not left to end the test process.

**The test waits a grace after it hangs up.** When the test's end returns, its channels are closed and the application is given two seconds to finish, looked at every two milliseconds. After the grace the application's end is told the server is stopping and is joined, so a conversation that never ends cannot hold the test.

**Opening a WebSocket uses a fixed key.** The opening headers carry the upgrade fields and a fixed key, since a test is one side of the handshake and needs no secret. A test that names its own header keeps it.
## Grill Log
- **Q:** Run the application's end in the test thread? **A:** No; on a thread of its own. _Rationale:_ the two ends must run at once or each waits for the other to speak first. _Rejected:_ alternating calls.
- **Q:** Wait forever for the application to finish? **A:** No; two seconds, then the stopping signal. _Rationale:_ a conversation the test has left should not keep the test running. _Rejected:_ unbounded joins.
- **Q:** Generate a random key per conversation? **A:** No; a fixed key. _Rationale:_ the handshake key only has to be present for the upgrade to be answered, and a fixed one keeps the test deterministic. _Rejected:_ random keys.
## Referenced by
[[src/Std/_MOC]] · [[Std App TestClient]] · [[Std Http Server Talk]] · [[Std Concurrent]]
