{-| @Backend.Runtime.Host.Atomic — C11 `<stdatomic.h>` lock-free 64-bit
    atomics (`kind = 5`) and writer-preference reader-writer locks (`kind = 6`)
    for `Std.Sync`. -}
module Pudu.Backend.Runtime.Host.Atomic (hostAtomicParts) where

import Data.Text (Text)

hostAtomicParts :: [(Text, [Text], [Text])]
hostAtomicParts =
  [ ("host_atomic", ["host_objects", "host_optional"],
      [ "#include <stdatomic.h>"
      , "typedef struct { _Atomic uint64_t value; } pudu_host_atomic;"
      , "PUDU_OPTIONAL static inline uint64_t pudu_atomic_bits(pudu_int value) {"
      , "  return value.bits;"
      , "}"
      ])
  , ("host_atomic_open", ["host_atomic", "kernel_int", "memory_failure"],
      [ "static void pudu_host_atomics_end(void) {"
      , "  for (size_t offset = 0; offset < pudu_host_room; ++offset) {"
      , "    if (pudu_host_table[offset].kind != 5) continue;"
      , "    free(pudu_host_table[offset].object);"
      , "    pudu_host_forget(pudu_kernel_int((int64_t)(pudu_host_first_token + offset)));"
      , "  }"
      , "}"
      , "static pudu_int pudu_host_atomic_open(pudu_int initial) {"
      , "  static int arranged = 0;"
      , "  pudu_host_atomic *atom = malloc(sizeof *atom);"
      , "  if (atom == NULL) pudu_memory_failure();"
      , "  if (!arranged) {"
      , "    if (atexit(pudu_host_atomics_end) != 0) pudu_memory_failure();"
      , "    arranged = 1;"
      , "  }"
      , "  atomic_init(&atom->value, pudu_atomic_bits(initial));"
      , "  return pudu_kernel_int(pudu_host_register(5, atom));"
      , "}"
      ])
  , ("host_atomic_load", ["host_atomic", "kernel_int", "kernel_signed", "host_done", "host_fail"],
      [ "static pudu_int pudu_host_atomic_load(pudu_int token) {"
      , "  pudu_host_atomic *atom = pudu_host_find(5, token);"
      , "  uint64_t loaded;"
      , "  if (atom == NULL) { pudu_host_fail(\"no such atomic\"); return pudu_kernel_int(0); }"
      , "  loaded = atomic_load_explicit(&atom->value, memory_order_seq_cst);"
      , "  pudu_host_done(0);"
      , "  return pudu_kernel_int(pudu_kernel_signed(loaded));"
      , "}"
      ])
  , ("host_atomic_store", ["host_atomic", "host_done", "host_fail"],
      [ "static int pudu_host_atomic_store(pudu_int token, pudu_int value) {"
      , "  pudu_host_atomic *atom = pudu_host_find(5, token);"
      , "  if (atom == NULL) { pudu_host_fail(\"no such atomic\"); return 0; }"
      , "  atomic_store_explicit(&atom->value, pudu_atomic_bits(value), memory_order_seq_cst);"
      , "  pudu_host_done(0);"
      , "  return 1;"
      , "}"
      ])
  , ("host_atomic_swap", ["host_atomic", "kernel_int", "kernel_signed", "host_done", "host_fail"],
      [ "static pudu_int pudu_host_atomic_swap(pudu_int token, pudu_int value) {"
      , "  pudu_host_atomic *atom = pudu_host_find(5, token);"
      , "  uint64_t previous;"
      , "  if (atom == NULL) { pudu_host_fail(\"no such atomic\"); return pudu_kernel_int(0); }"
      , "  previous = atomic_exchange_explicit(&atom->value, pudu_atomic_bits(value), memory_order_seq_cst);"
      , "  pudu_host_done(0);"
      , "  return pudu_kernel_int(pudu_kernel_signed(previous));"
      , "}"
      ])
  , ("host_atomic_fetch_add", ["host_atomic", "kernel_int", "kernel_signed", "host_done", "host_fail"],
      [ "static pudu_int pudu_host_atomic_fetch_add(pudu_int token, pudu_int delta) {"
      , "  pudu_host_atomic *atom = pudu_host_find(5, token);"
      , "  uint64_t previous;"
      , "  if (atom == NULL) { pudu_host_fail(\"no such atomic\"); return pudu_kernel_int(0); }"
      , "  previous = atomic_fetch_add_explicit(&atom->value, pudu_atomic_bits(delta), memory_order_seq_cst);"
      , "  pudu_host_done(0);"
      , "  return pudu_kernel_int(pudu_kernel_signed(previous));"
      , "}"
      ])
  , ("host_atomic_cas", ["host_atomic", "host_done", "host_fail"],
      [ "static int pudu_host_atomic_cas(pudu_int token, pudu_int expected, pudu_int desired) {"
      , "  pudu_host_atomic *atom = pudu_host_find(5, token);"
      , "  uint64_t exp_bits;"
      , "  int ok;"
      , "  if (atom == NULL) { pudu_host_fail(\"no such atomic\"); return 0; }"
      , "  exp_bits = pudu_atomic_bits(expected);"
      , "  ok = atomic_compare_exchange_strong_explicit(&atom->value, &exp_bits, pudu_atomic_bits(desired), memory_order_seq_cst, memory_order_seq_cst) ? 1 : 0;"
      , "  pudu_host_done(0);"
      , "  return ok;"
      , "}"
      ])
  , ("host_atomic_dispose", ["host_atomic", "host_done", "host_fail"],
      [ "static int pudu_host_atomic_dispose(pudu_int token) {"
      , "  pudu_host_atomic *atom = pudu_host_find(5, token);"
      , "  if (atom == NULL) { pudu_host_fail(\"no such atomic\"); return 0; }"
      , "  free(atom);"
      , "  pudu_host_forget(token);"
      , "  pudu_host_done(0);"
      , "  return 1;"
      , "}"
      ])
  , ("host_rwlock", ["host_objects", "host_gate", "host_self"],
      [ "typedef struct { int readers; int writer; uint64_t writer_owner; int waiting_writers; pudu_host_queue waiters; } pudu_host_rwlock;"
      ])
  , ("host_rwlock_open", ["host_rwlock", "kernel_int", "memory_failure"],
      [ "static void pudu_host_rwlocks_end(void) {"
      , "  for (size_t offset = 0; offset < pudu_host_room; ++offset) {"
      , "    if (pudu_host_table[offset].kind != 6) continue;"
      , "    free(pudu_host_table[offset].object);"
      , "    pudu_host_forget(pudu_kernel_int((int64_t)(pudu_host_first_token + offset)));"
      , "  }"
      , "}"
      , "static pudu_int pudu_host_rwlock_open(void) {"
      , "  static int arranged = 0;"
      , "  pudu_host_rwlock *rw = malloc(sizeof *rw);"
      , "  if (rw == NULL) pudu_memory_failure();"
      , "  if (!arranged) {"
      , "    if (atexit(pudu_host_rwlocks_end) != 0) pudu_memory_failure();"
      , "    arranged = 1;"
      , "  }"
      , "  rw->readers = 0;"
      , "  rw->writer = 0;"
      , "  rw->writer_owner = 0;"
      , "  rw->waiting_writers = 0;"
      , "  rw->waiters = (pudu_host_queue){NULL, NULL};"
      , "  return pudu_kernel_int(pudu_host_register(6, rw));"
      , "}"
      ])
  , ("host_rwlock_read_acquire", ["host_rwlock", "host_done", "host_fail"],
      [ "static int pudu_host_rwlock_read_acquire(pudu_int token) {"
      , "  pudu_host_yield();"
      , "  for (;;) {"
      , "    pudu_host_rwlock *rw = pudu_host_find(6, token);"
      , "    if (rw == NULL) { pudu_host_fail(\"no such rwlock\"); return 0; }"
      , "    if (rw->writer && rw->writer_owner == pudu_host_self) { pudu_host_fail(\"the rwlock is already write-locked by this thread\"); return 0; }"
      , "    if (!rw->writer && rw->waiting_writers == 0) { rw->readers += 1; pudu_host_done(0); return 1; }"
      , "    (void)pudu_host_wait_in(&rw->waiters, NULL);"
      , "  }"
      , "}"
      ])
  , ("host_rwlock_read_release", ["host_rwlock", "host_done", "host_fail"],
      [ "static int pudu_host_rwlock_read_release(pudu_int token) {"
      , "  pudu_host_rwlock *rw = pudu_host_find(6, token);"
      , "  if (rw == NULL) { pudu_host_fail(\"no such rwlock\"); return 0; }"
      , "  if (rw->readers <= 0) { pudu_host_fail(\"the rwlock is not read-locked\"); return 0; }"
      , "  rw->readers -= 1;"
      , "  if (rw->readers == 0) pudu_host_wake_all(&rw->waiters);"
      , "  pudu_host_done(0);"
      , "  return 1;"
      , "}"
      ])
  , ("host_rwlock_write_acquire", ["host_rwlock", "host_done", "host_fail"],
      [ "static int pudu_host_rwlock_write_acquire(pudu_int token) {"
      , "  pudu_host_rwlock *rw;"
      , "  pudu_host_yield();"
      , "  rw = pudu_host_find(6, token);"
      , "  if (rw == NULL) { pudu_host_fail(\"no such rwlock\"); return 0; }"
      , "  if (rw->writer && rw->writer_owner == pudu_host_self) { pudu_host_fail(\"the rwlock is already write-locked by this thread\"); return 0; }"
      , "  rw->waiting_writers += 1;"
      , "  for (;;) {"
      , "    rw = pudu_host_find(6, token);"
      , "    if (rw == NULL) { pudu_host_fail(\"no such rwlock\"); return 0; }"
      , "    if (!rw->writer && rw->readers == 0) {"
      , "      rw->waiting_writers -= 1;"
      , "      rw->writer = 1;"
      , "      rw->writer_owner = pudu_host_self;"
      , "      pudu_host_done(0);"
      , "      return 1;"
      , "    }"
      , "    (void)pudu_host_wait_in(&rw->waiters, NULL);"
      , "  }"
      , "}"
      ])
  , ("host_rwlock_write_release", ["host_rwlock", "host_done", "host_fail"],
      [ "static int pudu_host_rwlock_write_release(pudu_int token) {"
      , "  pudu_host_rwlock *rw = pudu_host_find(6, token);"
      , "  if (rw == NULL) { pudu_host_fail(\"no such rwlock\"); return 0; }"
      , "  if (!rw->writer) { pudu_host_fail(\"the rwlock is not write-locked\"); return 0; }"
      , "  if (rw->writer_owner != pudu_host_self) { pudu_host_fail(\"the rwlock is write-locked by another thread\"); return 0; }"
      , "  rw->writer = 0;"
      , "  rw->writer_owner = 0;"
      , "  pudu_host_wake_all(&rw->waiters);"
      , "  pudu_host_done(0);"
      , "  return 1;"
      , "}"
      ])
  , ("host_rwlock_dispose", ["host_rwlock", "host_done", "host_fail"],
      [ "static int pudu_host_rwlock_dispose(pudu_int token) {"
      , "  pudu_host_rwlock *rw = pudu_host_find(6, token);"
      , "  if (rw == NULL) { pudu_host_fail(\"no such rwlock\"); return 0; }"
      , "  if (rw->writer || rw->readers > 0 || rw->waiting_writers > 0) { pudu_host_fail(\"the rwlock is still held\"); return 0; }"
      , "  free(rw);"
      , "  pudu_host_forget(token);"
      , "  pudu_host_done(0);"
      , "  return 1;"
      , "}"
      ])
  ]
