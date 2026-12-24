---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Startup.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.3
depth_status: SHALLOW
coupling: 2.0
interface_stability: 0.85
tags: [module, shallow]
aliases: [Repl Startup]
---

# Repl Startup

## Purpose

Read the startup files that configure a prompt session, and decide which of them may run.

## Interface

### Signatures

```haskell
startupScripts :: IO ([[Text]], [Text])
directoryScript :: IO (Maybe [Text])
trustDirectory :: IO Text
untrustDirectory :: IO Text
```

The module answers which startup files apply to a session. Its environment variables and trust file are its whole external surface.

| Source | Meaning |
|---|---|
| `~/.puducirc` | Read at every terminal start. |
| `./.puducirc` | Read when the working directory is allowed. |
| `~/.puduci_trust` | One allowed directory per line, written by `:trust`, removed by `:untrust`. |
| `PUDUCI_STARTUP=off` | Skips both startup files. |
| `PUDUCI_STARTUP=<file>` | Reads that file instead of the two defaults. |

### Governance

- Startup files are read only when input is a terminal. A script piped into the prompt gets no startup lines.
- The home file is read first, then the working-directory file, so a project can override what the home file set.
- A working-directory file is not run until its directory is allowed. Opening a session in a downloaded folder must not run that folder's code.
- `:trust` records the working directory in `~/.puduci_trust`; `:untrust` removes it.
- A file in a directory that is not allowed is named in a message and is not run.

### Linkage

- **Requires:** [[Repl Script]], [[Repl Context]].
- **Consumed by:** [[Pudu REPL]].

## Algorithm

Check that input is a terminal. Read the environment variable. Enqueue the home file's lines, then the working-directory file's lines when its directory appears in the trust file.

## Negative Logic (Prohibited Paths)

- No file in a directory that is not trusted is read or executed.
- No startup line runs when input is not a terminal.

## Edge Cases

- A missing file is skipped without a message.
- A `PUDUCI_STARTUP` value that names no readable file reports that file and starts without it.

## Depth

DEPTH 0.3 (SHALLOW by intent). Path selection and a trust list; execution is the script queue's job.

## Grill Log

- **Q:** Why is a project's file not run at once? **A:** Opening a session in a downloaded folder must not run its code. _Rationale:_ a folder the reader has not chosen to trust can contain any file under the name `.puducirc`, and running it on open would execute code the reader never approved. _Rejected:_ running the working-directory file whenever it exists.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]]
