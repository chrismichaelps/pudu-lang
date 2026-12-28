---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Listener.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
tags: [module, runtime, network, watch]
aliases: [Eval Listener, Listening Sockets Kept]
---

# Eval Listener

## Purpose and interface

Listening sockets for a program that a watcher starts again and again. The watcher of [[Pudu CLI Watch]]
opens each listening socket the program asks for and keeps it open between starts. The program asks
for the socket through its environment and receives a descriptor for it. Where the system cannot pass
a descriptor between processes, the program opens its own socket as it did before.

```text
lenderVariable :: String
withLender :: FilePath -> (Lender -> IO a) -> IO a
nextBorrower :: Lender -> IO ()
releaseUnclaimed :: Lender -> IO ()
releaseAll :: Lender -> IO ()
borrowListener :: FilePath -> Text -> Int -> Int -> Int -> IO (Maybe (Either Text Socket))
openListener :: Text -> Int -> Int -> IO (Either Text Socket)
ownSocket :: IO Socket -> IO Socket
addressFor :: Bool -> String -> Int -> IO (Either Text AddrInfo)
```

The watcher sets `PUDU_WATCH_LISTENERS` to the path of a local socket in its temporary directory. A
program that finds the variable set asks that path. A program that finds it unset, or cannot reach
it, opens its own socket.

## Algorithm and invariants

- The lender listens on the local socket while the watch runs. Each connection carries four lines:
  the host, the port, the backlog and an index. The answer is either a granted mark followed by the
  descriptor, or a refused mark followed by the reason as text.
- A socket is kept under the host, the port and the index. A request for a kept socket listens again
  on it with the backlog asked and returns the same descriptor, so the address keeps its place in the
  system's queue of waiting connections.
- The index is zero for a non-zero port. For port zero it counts the requests the same program has
  already made for that host, so each request is a separate socket that the system numbers apart.
- A socket kept from an earlier start on a non-zero port under another host is closed before a new
  one is opened, since it can stop the new one from binding.
- The lender counts starts. Each start claims the sockets it asks for. A socket that the current
  start has not asked for in the time it has is closed by the watcher. That time is ten seconds more
  than twice the longest any start has taken to ask for its first socket, so it grows with the program:
  a start compiles the program before it listens.
- When the program stops by itself, every kept socket is closed, so a request sent afterwards is
  refused.
- The program remembers the sockets it has listened on, by host and port. A second request for a
  non-zero port it is still listening on is not sent to the lender, and it fails as it would without
  a lender.
- Every socket the evaluator opens goes through `ownSocket`, which marks the descriptor close on exec,
  so the processes the program starts do not inherit it. This covers listeners, outgoing
  connections, UDP and Unix sockets, TLS connections, the sockets the watcher keeps, and the socket the
  program borrows from the watcher.
- A program that asks after its time is over gets a socket opened anew. It holds no inherited copy of
  the address, so the watcher's closing of its own copy frees the address for it.
- An accepted connection is marked by the accept call itself, so serving a request makes no extra
  system call.
- Every socket is opened with the reuse-address option before it is bound, so a port that has just
  closed can be bound again.

## Negative Logic (Prohibited Paths)

- No inherited descriptor. The address a program listens on is known only when the program listens:
  the port may be chosen by the system, and the host is resolved by the program. A watcher opening the
  socket before the start would have to know both in advance.
- No keeping of a socket after the program has stopped by itself. A closed socket refuses a request at
  once, whereas a kept one would hold the request until a program that is not coming back answers it.
- No parsing of the host text here. The address is asked of the resolver, as before.
- No lender on systems without descriptor passing. The lender is a no-op there, and every program opens
  its own socket.

## Limits

- A kept socket is handed to a start only when that start asks for the same host, port and index.
- Requests that arrive after a program stops by itself are refused, not held. Requests that arrive
  while a program is starting again wait in the queue of the kept socket.

## Dependencies and consumers

Depends on the socket and resolver libraries of the host and on the interrupt handling of [[Eval Io]].
Consumers are [[Eval Socket]], which asks for a listening socket, and [[Pudu CLI Watch]], which owns the
lender for the length of a watch.

## Tests

`test/watch-service.mjs` runs a service under the watcher, asks it through a change that does not
compile, and checks that no request is refused while it starts again and that the port is closed once
the watcher stops.

## Resolved Grill Log

Dated 2026-12-24.

- **Q:** Why does the watcher own the listening socket rather than the program? **A:** A program that
  closes its socket at each stop refuses every request sent between two starts, and a request is
  refused rather than waiting. A socket the watcher keeps open is the same socket for the next start,
  so a request sent in between waits in its queue for that start. _Rejected:_ closing and reopening the
  port at each start.
- **Q:** Why does the program ask for the socket rather than inherit it? **A:** The address a program
  listens on is known only when the program listens. The port may be zero, which the system chooses,
  and the host name is resolved by the program. Inheritance would need the address before the program
  had computed it. _Rejected:_ the watcher opening the address the program's source names.
- **Q:** Why is the socket released when a program stops by itself? **A:** A request must be refused,
  not wait forever, when no program is coming back to answer it. A kept socket with no program behind
  it would hold such a request indefinitely. A released socket refuses at once. A program stopped by a
  change keeps its sockets, because a start is about to follow.
- **Q:** Why does a system without descriptor passing open its own socket? **A:** Passing a descriptor
  is what makes the handover possible. Without it, the watcher cannot give the socket to the program,
  so the program keeps the earlier behaviour: each start listens on its own. Those starts refuse
  requests between them, which is the behaviour before the watch kept sockets.

- **Q:** Why is every socket kept from started processes, and not only the borrowed one? **A:** A
  started process that inherits any socket holds its address or its connection for as long as it runs,
  whatever the program closes. A closed listener would then keep its port taken, and a closed connection
  would stay open for the other side. Marking every socket at creation keeps the rule uniform, so no
  socket needs a separate case. _Rejected:_ marking only the socket handed to the program.
- **Q:** Why is the time to ask measured rather than fixed? **A:** The time covers compiling the
  program, which grows with its size, so any fixed time is too short for some program, and requests
  sent while that program starts are then refused. The starts before it say how long it takes. Only the
  first socket of a start is measured, so a program that opens another address much later does not
  lengthen it. _Rejected:_ keeping every socket until the program listens, which holds an address for
  a program that no longer uses it.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Pudu CLI Watch]] · [[Eval Socket]] · [[Pudu CLI Watch Stamps]]
