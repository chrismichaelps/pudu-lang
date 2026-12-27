---
type: module
path: "@root/test/native-threads.mjs"
fidelity: Active
aliases: [Native Threads Gate]
tags: [module, test, concurrency, native]
---
# Native Threads Gate

## Purpose and algorithm

Threads of a native program run at once and share values. The gate builds `test-fixtures/native/SharedAcrossThreads.pudu` with the compiler given as its argument, and requires
the native program to print what the interpreter prints, in each of five runs.

The gate also checks the emitted C:

- a program that starts threads defines `PUDU_PARALLEL 1`
- a program with one thread, and a program whose threads reach foreign code, do not define it, so
  their threads take turns and their plain counts stay as written

The gate also builds `test-fixtures/native/ManyWaiting.pudu`, where 400 threads wait for one channel
while others pass messages, take turns on a lock and run out of time on it. It is built as it stands,
where its threads run at once, and beside foreign code, where they take turns. Each must print what the
interpreter prints within twelve seconds. It takes under one second when only the thread a message is
for wakes, and over twenty when every waiting thread does.

When the C compiler can build and run a thread sanitizer probe, the fixture is built again with
`-fsanitize=thread -O1` and run five times with `halt_on_error=0 exitcode=66`; each run must exit
zero and print the interpreter's output. The waiting threads are watched once in the same way. Without a working sanitizer the gate reports that races were
not watched and passes, unless `--require-watch` is given, which fails the gate instead.

## Grill Log

- **Q:** Why compare against the interpreter's output rather than a stored expected text? **A:** The
  interpreter is the reference for the language, so the fixture's answers follow it without a second
  copy to keep in step.
- **Q:** Why does a program that reaches foreign code keep its threads taking turns? **A:** Foreign C
  code is not checked for the shared-value rules, so the emitter cannot prove it safe to run in parallel.

## Referenced by

[[Repository Gates]] · [[Std Concurrent]] · [[Test Suite Map]]
