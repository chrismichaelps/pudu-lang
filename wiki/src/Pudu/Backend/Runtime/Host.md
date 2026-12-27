---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Host.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Host Runtime]
---
# Native Host Runtime

Export hostRuntimeParts: every host part in emission order, what the program
asks of the machine it runs on. A family comes after the families its parts
call: state, math, process, concurrency, input, files, handles, scopes, lanes, raster
([[Native Host Raster]]), signals, sockets, compression, child programs, time rendering and reading, and web views
([[Native Host Webview]]).

## Grill Log

- **Q:** Does a program that asks nothing of the host carry host parts? **A:** No. Parts are selected by need like every runtime part, so host code is only emitted for programs that use it.
- **Q:** Why is the web view its own part group? **A:** A program that opens no window links none of it, so the web view parts are selected only for programs that open one.

Parts are selected by need like every runtime part, so a program that asks
nothing of the host carries none of this. [[Native Host Input]] supplies decoding\nhelpers before [[Native Host Files]] uses them.

## Foreign loader (#850)

[[Native Host Foreign]] supplies the dynamic loader, after the signal family.

## Referenced by

[[Backend Runtime]] · [[Native Host Services]] · [[Native Host Signals]] · [[Native Host Sockets]] · [[Native Host TLS]] · [[Native Host Compression]] · [[Native Host Child Programs]] · [[Native Host Time]] · [[Native Host Time Reading]] · [[Native Host Webview]]

## Native desktop (#856)

Resolved Grill Log: Register [[Native Host Desktop]] after its shared outcome, clock and signal dependencies.

## Native audio (#857)

Resolved Grill Log: Select [[Native Host Audio]] after the shared outcome and array helpers.

## Numeric method parts (#1218)

`hostRuntimeParts` includes `hostNumericParts` from [[Backend Runtime Host Numeric]], placed after the math parts and before the process parts, because the numeric parts depend on the math parts.
