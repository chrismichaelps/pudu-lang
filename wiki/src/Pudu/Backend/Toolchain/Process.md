---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Toolchain/Process.hs"
fidelity: Active
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, backend, toolchain]
aliases: [Backend Toolchain Process]
---

# Backend Toolchain Process

## Purpose and interface

The bounded runner every native tool invocation shares, and the failure
vocabulary of the whole toolchain.

```haskell
data ToolchainFailure
  = ToolchainNotFound !Text
  | ToolchainWrongTarget !Text !Text !Text
  | ToolchainInvocation !Text
  | ToolchainTimedOut !Int
  | ToolchainRejected !Text
  | ToolchainPublishFailed !Text
  | ToolchainSdkMissing !Text !Text
  | ToolchainTargetUnbuilt !Text
  | ToolchainOutsideLedger !Text !Finding

runToolOutput :: FilePath -> [String] -> Int -> IO (Either ToolchainFailure (Text, Text, Bool))
runTool :: FilePath -> [String] -> Int -> IO (Either ToolchainFailure Text)
invoke :: FilePath -> [String] -> Int -> IO (Either ToolchainFailure Text)
timeoutSeconds :: IO Int
tryIO :: IO a -> IO (Either IOException a)
problemText :: IOException -> Text
cleanup :: [FilePath] -> IO ()
```

## Algorithm and invariants

The runner is the one [[Backend Toolchain]] described: a structural argument
list, no shell, its own process group, both pipes drained concurrently into one
64 KiB budget, process exit and both drains inside one deadline, the group
killed on POSIX when it expires, and bounded cleanup. Exit zero answers the
captured output; nonzero is `ToolchainRejected` with it. `timeoutSeconds`
reads `PUDU_CC_TIMEOUT` and defaults to 120.

`invoke` is `runTool` with a start failure answered as `ToolchainInvocation`, so a
missing or unstartable tool is a toolchain outcome rather than an exception. The mobile
builders ([[Backend Toolchain Library]], [[Backend Toolchain Android]],
[[Backend Toolchain Shims]]) share it.

Resolved Grill Log: `runToolOutput` preserves stdout, stderr and truncation
separately on success so SDK discovery can parse the path from stdout.
`runTool` retains the combined compiler output contract.

`ToolchainWrongTarget compiler target output` is the refusal of a chosen compiler
by the target's probe: the program's name, the triple it does not build for, and
what it printed. It is built by [[Backend Toolchain]], which runs the probe; the
runner only starts and bounds the process. The probe alone runs outside this
runner; it is bounded by `timeoutSeconds` through a Haskell `timeout` instead, and
a probe past that limit is treated as a candidate that cannot start.

`ToolchainSdkMissing target detail` and `ToolchainTargetUnbuilt target` belong
to [[Backend Toolchain Library]]; they live here so one type covers every
toolchain outcome.

## Negative Logic (Prohibited Paths)

- No unbounded capture, wait or cleanup.
- No retry and no interpretation of a tool's output beyond its exit status.

## Dependencies and consumers

`process`, `unix` on POSIX, `bytestring`, `text`, and [[Backend Ledger]] for the
`Finding` type that `ToolchainOutsideLedger` carries. Consumed by
[[Backend Toolchain]] and [[Backend Toolchain Library]].

## Grill Log

- **Q:** Can a native tool call run without a time limit? **A:** No. Every invocation takes an Int budget, so no call runs unbounded.

- **Q:** Why split the runner out of the toolchain module? **A:** A mobile
  build runs two tools (the compiler and the archiver) under the same lifetime
  rules; one runner keeps one implementation of those rules. _Rejected:_ a
  second runner in the library builder.

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Backend Toolchain]] · [[Backend Toolchain Library]]
