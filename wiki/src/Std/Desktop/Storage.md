---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Storage.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, desktop, storage]
aliases: [Std Desktop Storage]
---
# Std Desktop Storage

## Purpose and interface

Unified plain-and-secure key-value preferences store for desktop applications mirroring
`Std.Mobile.Storage` (`Plain | Secure`). `Plain` persists atomically as JSON under the application's
OS config directory via `Fs.writeTextAtomically`; `Secure` delegates to [[Std Desktop Vault]]'s
in-process OS credential store.

Exports:
- `type Place = Plain | Secure`
- `type StorageError = EmptyKey(Str) | Unavailable(Str) | Failed(Str)`
- `type Store = { appName: Str, plainPath: Str }`
- `open(appName: Str) -> Store`
- `openAt(appName: Str, plainPath: Str) -> Store`
- `read(store: &Store, place: Place, key: Str) -> Result[Option[Str], StorageError]`
- `write(store: &Store, place: Place, key: Str, value: Str) -> Result[(), StorageError]`
- `remove(store: &Store, place: Place, key: Str) -> Result[(), StorageError]`
- `keys(store: &Store) -> Result[Array[Str], StorageError]`
- `explain(problem: &StorageError) -> Str`

## Invariants and negative logic

- `Place` dispatches through `const` factory tables (`READERS`, `WRITERS`, `REMOVERS`), never `if` chains.
- Empty keys or keys containing `\r`/`\n` are refused with `EmptyKey`.
- Missing keys return `Ok(None)` for both `Plain` and `Secure`; removing a missing key is idempotent (`Ok(())`).
- `Plain` writes use `Fs.writeTextAtomically` so crashes never corrupt `preferences.json`.

## Resolved Grill Log

- **Q:** Why pair `Plain` and `Secure` behind one `Place` enum? **A:** Matches `Std.Mobile.Storage` so shared application logic can choose plain vs. encrypted persistence with one API across mobile and desktop. _Rejected:_ separate incompatible preference modules.

## Dependencies and consumers

Uses [[Std Desktop Device]], [[Std Desktop Vault]], [[Std Fs]], [[Std Io]], [[Std Json]], and [[Std Path]]. Consumed by [[Std Desktop Lifecycle]] and desktop applications.

## Grill Log

- **Q:** Where is a preference kept?
  **A:** In one of two places chosen per value: plain JSON preferences, or the encrypted OS vault. Each value is kept in exactly one of them.
- **Q:** Does removing an absent key fail?
  **A:** No. Removing a key that is already absent succeeds.

## Referenced by

[[src/Std/_MOC]]
