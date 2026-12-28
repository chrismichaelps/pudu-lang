---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Lower/Kernel/Host.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Compiler Lower Kernel Host]
---
# Compiler Lower Kernel Host

Export hostPrimitives: the host builtins whose signatures hold no type
parameter, each described by its operands, guards and answer as
[[Compiler Lower Kernel Shape]] defines them.

| Family | Builtins |
| --- | --- |
| Math | the binary64 kernels, from the one list [[Native Host Math]] emits |
| Standard input | `readLine`, as `Result[Option[Str], Str]` |
| Process | `clock`, `clockNanos`, `now`, `zoneOffset`, `sleepMillis`, `arguments`, `environment`, `temporaryPath`, `userHome`, `executablePath`, `pathSeparators`, `searchSeparator`, `exit`, `secureRandomBytes`, `formatTime`, `parseTime`, `signalWatchStop`, `signalStopRequested` |
| Concurrency | `cellDispose`, the mutex builtins including `mutexClose`, `channelOpen`, `channelWaiting`, `channelFinish`, `joinThread`, `forgetThread` |
| Files | reading, writing and appending files, existence, removal, directories, renaming, sizes, modification times, permissions, symbolic links, canonical paths, listings, temporary files, atomic writes, and the open-handle builtins |
| Sockets | `tcpListen`, `tcpAccept`, `tcpConnect`, `tcpConnectWithin`, `socketSend`, `socketSendWithin`, `socketReceive`, `socketReceiveWithin`, `socketAwait`, `socketClose`, `socketFinish`, `socketPeer`, `socketPort` |
| TLS | `tlsConnect`, `tlsConnectWithin`, `tlsUpgradeWithin`, `tlsSend`, `tlsSendWithin`, `tlsReceive`, `tlsReceiveWithin`, `tlsClose`, `tlsCloseWithin`, `tlsPeer` |
| Compression | `gzipCompress`, `gzipDecompress`, `deflateRaw`, `inflateRaw` |
| Child programs | `spawnProgram`, `spawnProgramWith`, `childReadChunk`, `childReadErrorChunk`, `childWriteChunk`, `childCloseInput`, `childWait`, `childWaitWithin`, `childStop`, `runProgram` |

## Resolved Grill Log

A bounded variant is its own row with its own runtime function, because its
budget is an operand and the unbounded form has none. A host call that can fail answers through the host state rather than a
second result, so one description serves every such builtin. Each table row
is the builtin's own checked signature; nothing is inferred.

## Primitives for seeking and awaiting

The file primitive table adds `seekReader`, which takes a handle and a position and returns a unit outcome through `seek_reader`. The TLS primitive table adds `tlsAwait`, which takes a connection and a budget and returns a Bool outcome through `tls_await`.

## Grill Log

- **Q:** How is a float kernel's prelude name derived?
  **A:** Each float kernel is registered under its prelude name, and the part it names is the name without its `float` prefix. The table cannot drift from the prelude names it serves.
- **Q:** In what order are operands evaluated for a host kernel?
  **A:** In order, over every operand. A kernel with one fixed integer after its operands reads that integer last.
- **Q:** What does `tlsAwait` return on success? **A:** The ready flag, as a Bool outcome.

## Referenced by

[[Compiler Lower Kernel]] · [[Native Host Services]]

## Native desktop (#856)

Resolved Grill Log: Lower the monomorphic desktop builtins through the host outcome carrier to [[Native Host Desktop]].

## Native audio (#857)

Resolved Grill Log: Lower monomorphic audio builtins through the host outcome carrier.

## Web view builtins (#1306)

The web view group of host calls (send, pump, events, body, respond) lowers through the host outcome carrier to [[Native Host Webview]], as the desktop group does for [[Native Host Desktop]].

## Numeric method primitives (#1218)

`hostPrimitives` includes `numericPrimitives` from [[Lower Kernel Numeric]], placed after the math primitives. Float kernel methods are covered by the math primitives under their prelude names.
