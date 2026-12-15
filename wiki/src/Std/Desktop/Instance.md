---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Instance.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, desktop, lifecycle]
aliases: [Std Desktop Instance]
---
# Std Desktop Instance

## Purpose and interface

Single-instance application lock and deep-link handoff channel preventing duplicate launches of a
desktop application. Uses an atomic directory lock created by `createDirectoryExclusive` under the
user runtime or temporary directory (`XDG_RUNTIME_DIR`, then `TMPDIR`, `TEMP`, `/tmp`), keyed by
the SHA-256 digest of the application name so arbitrary names map to safe, collision-free lock
paths. Secondary launches carrying deep-link URLs write atomic `.url` files into the active lock
directory so the running primary instance drains and delivers them on Windows and Linux.

Exports:
- `type InstanceLock = { path: Str, name: Str }`
- `lockPath(appName: Str) -> Str`
- `acquire(appName: Str) -> Result[InstanceLock, Str]`
- `release(lock: &InstanceLock) -> ()`
- `isDeepLink(argument: Str) -> Bool`
- `extractDeepLinks(args: &Array[Str]) -> Array[Str]`
- `forward(appName: Str, url: Str) -> Result[(), Str]`
- `drain(lock: &InstanceLock) -> Array[Str]`

## Invariants and negative logic

- `acquire` succeeds only when `createDirectoryExclusive` creates the lock directory; an existing directory means another instance holds the lock, and `acquire` fails with "already running" without clobbering it.
- Any other creation failure is reported as a lock failure, not as a second instance.
- `release` removes only the owned lock directory (including any unread handoff files) and is idempotent.
- `isDeepLink` accepts only RFC 3986 `scheme://...` arguments up to 4096 bytes with no leading `-` and no control characters (`\r`, `\n`, `\0`).
- `forward` refuses invalid URLs and non-running apps, and writes via `Fs.writeTextAtomically` so `drain` never observes partial payloads.
- `drain` reads and removes every `.url` file in sorted order, delivering each forwarded URL at most once.

## Resolved Grill Log

- **Q:** Why hash `appName` with SHA-256 for the lock path? **A:** Application names may contain spaces, punctuation, or slashes; hashing guarantees a deterministic, path-safe lock directory name on macOS, Linux, and Windows.
- **Q:** Shell out to `mkdir`? **A:** No: on Windows `mkdir` is a shell builtin, so the lock always failed. _Rejected:_ mkdir process.
- **Q:** Why forward deep links via atomic files inside the lock directory instead of OS-specific IPC sockets or named pipes? **A:** One portable Pudu implementation serves both Windows and Linux with zero native FFI overhead, shares the single-instance lock lifecycle, and uses `Fs.writeTextAtomically` to prevent partial reads. _Rejected:_ platform-specific socket/pipe servers.

## Dependencies and consumers

Uses [[Std Env]], [[Std Fs]], [[Std Hex]], [[Std Io]], and [[Std Path]]. Consumed by [[Std Desktop App]].

## Grill Log

- **Q:** What does the single-instance lock guarantee?
  **A:** It is acquired atomically, so a second process cannot take it while the first holds it. Releasing it also removes any unread handoff files.
- **Q:** Which deep-link URLs are forwarded?
  **A:** Only well-formed `scheme://` URLs free of control characters, with a fixed maximum length.

## Referenced by

[[src/Std/_MOC]]
