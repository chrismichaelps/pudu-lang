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

Single-instance application lock preventing duplicate launches of a desktop application. Uses an
atomic directory lock created by `createDirectoryExclusive` under the user temporary directory,
keyed by the SHA-256 digest of the application name so arbitrary names map to safe, collision-free
lock paths. The lock needs no helper program: creating the directory exclusively succeeds for one
process on every platform.

Exports:
- `type InstanceLock = { path: Str, name: Str }`
- `lockPath(appName: Str) -> Str`
- `acquire(appName: Str) -> Result[InstanceLock, Str]`
- `release(lock: &InstanceLock) -> ()`

## Invariants and negative logic

- `acquire` succeeds only when `createDirectoryExclusive` creates the lock directory; an existing directory means another instance holds the lock, and `acquire` fails with "already running" without clobbering it.
- Any other creation failure is reported as a lock failure, not as a second instance.
- `release` removes only the owned lock directory and is idempotent.

## Resolved Grill Log

- **Q:** Why hash `appName` with SHA-256 for the lock path? **A:** Application names may contain spaces, punctuation, or slashes; hashing guarantees a deterministic, path-safe lock directory name on macOS, Linux, and Windows.
- **Q:** Shell out to `mkdir`? **A:** No: on Windows `mkdir` is a shell builtin, so the lock always failed. _Rejected:_ mkdir process.

## Dependencies and consumers

Uses [[Std Env]], [[Std Fs]], [[Std Hex]], [[Std Io]], and [[Std Path]]. Consumed by [[Std Desktop App]].
