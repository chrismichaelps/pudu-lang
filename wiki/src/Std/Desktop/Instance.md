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
atomic directory lock (`mkdir`) under the user temporary directory keyed by the SHA-256 digest of
the application name so arbitrary names map to safe, collision-free lock paths.

Exports:
- `type InstanceLock = { path: Str, name: Str }`
- `lockPath(appName: Str) -> Str`
- `acquire(appName: Str) -> Result[InstanceLock, Str]`
- `release(lock: &InstanceLock) -> ()`

## Invariants and negative logic

- `acquire` succeeds only when the atomic `mkdir` creates the lock directory; if another instance already holds it, `acquire` fails immediately without clobbering the existing lock.
- `release` removes only the owned lock directory and is idempotent.

## Resolved Grill Log

- **Q:** Why hash `appName` with SHA-256 for the lock path? **A:** Application names may contain spaces, punctuation, or slashes; hashing guarantees a deterministic, path-safe lock directory name on macOS, Linux, and Windows.

## Dependencies and consumers

Uses [[Std Env]], [[Std Fs]], [[Std Hex]], [[Std Path]], and [[Std Process]]. Consumed by [[Std Desktop App]].
