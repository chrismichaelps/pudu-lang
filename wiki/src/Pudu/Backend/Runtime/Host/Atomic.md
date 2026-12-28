---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Runtime/Host/Atomic.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, backend, runtime, concurrency, atomics]
aliases: [Backend Runtime Host Atomic]
---
# Backend Runtime Host Atomic

## Purpose

Provides C11 `<stdatomic.h>` lock-free 64-bit atomic cells (`kind = 5`) and writer-preference
reader-writer locks (`kind = 6`) for `Std.Sync` (`AtomicInt`, `AtomicBool`, `RwLock`).

## Interface

Exports `hostAtomicParts :: [(Text, [Text], [Text])]` providing:

- `host_atomic_open`, `host_atomic_load`, `host_atomic_store`, `host_atomic_swap`,
  `host_atomic_fetch_add`, `host_atomic_cas`, `host_atomic_dispose`
- `host_rwlock_open`, `host_rwlock_read_acquire`, `host_rwlock_read_release`,
  `host_rwlock_write_acquire`, `host_rwlock_write_release`, `host_rwlock_dispose`

## Algorithm & Optimization

- Atomics store `_Atomic uint64_t` (two's-complement bit representation of `Int`) so
  `atomic_fetch_add_explicit` and `atomic_compare_exchange_strong_explicit` compile directly to
  single hardware atomic instructions (`LDADDAL`/`CASAL` on ARM64, `LOCK XADD`/`LOCK CMPXCHG` on
  x86_64) with zero signed-overflow UB and zero mutex locking.
- `RwLock` uses writer-preference (`waiting_writers > 0` blocks new readers) integrated with
  `pudu_host_wait_in` / `pudu_host_wake_all` on its own queue so it never deadlocks with Pudu's cooperative run gate.
- Both register `atexit` cleanup handlers so undisposed handles never leak in counted runs.

## Grill Log

- **Q:** Does the read-write lock favour readers? **A:** No. It is writer-preference, so a waiting writer blocks new readers.

- **Q:** Use `pthread_rwlock_t` or gate-integrated writer-preference `RwLock`? **A:** Gate-integrated
  writer-preference `RwLock`, matching `pudu_host_mutex`, because blocking on an OS lock while
  holding `pudu_gate_lock` would deadlock waiting threads.
- **Q:** Use `_Atomic int64_t` or `_Atomic uint64_t`? **A:** `_Atomic uint64_t` storing `pudu_int.bits`
  directly (already two's-complement in `pudu_make` and `pudu_kernel_int`) to avoid C11
  signed-overflow UB on `fetchAdd` and avoid double-negating negative deltas.

## Referenced by

Backend Runtime Host · [[Std Sync]]
