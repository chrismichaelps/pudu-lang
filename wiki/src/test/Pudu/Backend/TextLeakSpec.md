---
type: module
path: "@root/test/Pudu/Backend/TextLeakSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Text Leak Tests]
---
# Backend Text Leak Tests

Word-map algebra (#810): include successes in comprehensive and focused
counted groups. Resolved Grill Log: owned keys, input reuse, closures and
balanced result trees must all return live allocations to zero.

## Purpose and interface

Export textLeakProperties. Each [[Backend Text Programs]] success program is
lowered, emitted and built with `malloc`, `calloc` and `free` replaced by
counting wrappers; an `atexit` check fails the process if any block is still
live. A case's setup can also set `test_budget`; when it is nonzero, the check fails with status 96 if more blocks were opened in all than it allows, which catches copies that are freed and so never show as leaks. Output must still equal the expected answer.

Two properties check that a record's array field is written in place, and both build
their source with the shared `fieldProgram` builder. "native record field writes reuse the
field's array" has a budget of 14000 blocks: in place writes open about 12,000 blocks for
4,000 writes, while a copy per write would open about 20,000. "native writes through a
loaned record reuse the field's array" has a budget of 18000: about 16,000 blocks in place
against about 24,000 when each write copies the array.

## Grill Log

- **Q:** Why count blocks instead of using LeakSanitizer? **A:** LeakSanitizer
  is not available on the macOS host, and a count also covers GCC builds.
- **Q:** Why `-Wno-unused-function`? **A:** Programs that never allocate text
  leave the counting `malloc` unused; the generated program itself is still
  checked warning-free by the native harness.
- **Q:** Why not compare every library case's stdout here? **A:** The flat-table and codec programs have no written answer; NativeSpec already compares them byte for byte with the interpreter, so this run owns only the allocation claim.
- **Q:** Why does the harness count every block opened, as well as the live ones?
  **A:** A copy that is freed later leaks nothing, so a live count cannot see it. A nonzero
  `test_budget` set by a case's setup fails the run with status 96 when more blocks were opened in
  all; the loaned write case allows 6,000 for 4,000 calls, where an in-place write opens about 4,000
  and a copy per call about 12,000.
- **Q:** Why share one source builder between the two field-write properties?
  **A:** The plain and the loaned case must differ only in whether the record passes through a `&mut` parameter, so their budgets compare like with like.

## Failing entries (#1245)

The property "native entries that fail release every allocation" runs
`outputFailurePrograms`, `hostFailurePrograms` and `shapeFailurePrograms` under
the counting harness, with the expected exit status 1. A failing entry must
still release every block it opened before the error is written, so the live
count returns to zero.

## Library mode

`testLibraryLeaks` writes Main.pudu to the temp directory and loads it with
`compileProgram`, so standard-library imports resolve. `emitSingle` and
`emitLibrary` feed one shared checker (`testCountedWith`). Cases with a written
answer compare stdout. The rest (the flat table and codec bodies from
[[Backend Kernel Counted Programs]]) must exit 0 with empty stderr and no live
block; their output parity is covered by the differential spec.

Property label: "native pure kernels behind library imports release every allocation".

## Reallocation

The counter also intercepts `realloc`: a reallocation from null opens a
counted block, and one that moves an existing block keeps the count. Without
it, a block the runtime opened with `realloc(NULL, n)` (the binary codec's
growth) was freed uncounted and tripped the underflow guard (exit 98).

## Method lifetimes (#551)

Resolved Grill Log: include methodSuccessPrograms, so argument temporaries and
receivers holding text or boxes are released.

## Generic lifetimes (#552)

Resolved Grill Log: include genericSuccessPrograms.

## Try lifetimes (#553)

Resolved Grill Log: include trySuccessPrograms, so rebuilt failures and bound
payloads are released.

## For lifetimes (#554)

Resolved Grill Log: include forSuccessPrograms, so sequence values and states
are released.

## Closures (#555)

Resolved Grill Log: include closureSuccessPrograms, so closures and their captures are released.

## Array lifetimes (#556)

Resolved Grill Log: include arraySuccessPrograms, so moved, grown and copied
buffers are all released.

## Array patterns (#558)

Counts cleanup for [[Backend Array Pattern Programs]] too.

## Text collections (#559)

Counts cleanup for [[Backend Text Collection Programs]], arrays of views
included.

## Conversions (#560)

Counts cleanup for [[Backend Convert Programs]].

## Maps and sets (#561)

Counts cleanup for [[Backend Keyed Programs]], tree nodes included.

## Shapes (#563)

Counts cleanup for [[Backend Shape Programs]]' single-module programs.

## Range values (#564)

Counts cleanup for [[Backend Range Programs]].

## Bytes (#565)

Counts cleanup for [[Backend Bytes Programs]].

The counted programs link the math library, which the raster kernels call and which Linux keeps apart from the C library (#855).

## Referenced by

[[Backend Text Programs]] · [[Native Text Runtime]] · [[src/_MOC]]

## Method programs (#516)

The counted run also covers [[Backend Text Method Programs]], so views that
retain their source and the text built by repeat, reverse, escapeHtml and
replace are all released.

## Char programs (#518)

The counted run also covers [[Backend Char Programs]], so the text that
display, show and toText build from a Char is released.

## Tuple programs (#521)

The counted run also covers [[Backend Tuple Programs]], so boxes and the text
they hold are released.

## Record programs (#521)

The counted run also covers [[Backend Record Programs]].

## Folded constants (#543)

Resolved Grill Log: include constantPrograms and use lowerModuleFolded with
compileFolded from the actual CompileResult. Count every allocation in nested
frozen text/aggregate construction, repeated reads and transfers; do not
synthesize constants or add an interpreter fallback to the native leak test.

## Shared reference lifetimes (#544)

Resolved Grill Log: include referenceSuccessPrograms in counted cleanup.
Existing frame-cell ownership must retain borrowed text and aggregate carriers
through parameters/results and release every allocation on completion.

## Focused byte cleanup

Resolved Grill Log: the Bytes-only counted-allocation property reuses the
existing instrumentation and explicit expected outputs, selected with
`PUDU_TEST_MATCH="native Bytes"`. The comprehensive cleanup property remains.

## Output Results (#566)

Resolved Grill Log: Register focused output cleanup. Extend the reusable counted harness to accept expected stderr alongside stdout while retaining all existing corpora and assertions.

## Expression bodies (#567)

Resolved Grill Log: Register a focused counted expression-body corpus and include it in the existing complete owned-value corpus.

## Named callable dispatch (#568)

Resolved Grill Log: Add the named callable success corpus to the full owned-value lane and its dedicated focused allocation property.

The focused named-callable cleanup lane includes the existing closure corpus,
so hidden-environment ownership is verified beside direct named targets.

## First-class output builtins (#569)

Resolved Grill Log: Register focused counted output-callable programs with explicit stdout/stderr and include them in the comprehensive output cleanup lane.

A reusable optional C setup runs after the allocation-check atexit hook is
installed and before source entry. The failed-Result property replaces each
standard output with a pipe without readers, then requires zero live
allocations after repeated Err values. This POSIX-only boundary is explicitly
reported as pending on Windows. Existing healthy corpora use empty setup.

## BigInt (#800)

BigInt successes also run under counted allocation.

## Decimal (#802)

Decimal's library-free success also runs under counted allocation.

## Focused folded constant cleanup (#808)

Register a focused native folded-constant allocation group over constantPrograms.
Resolved Grill Log: keep the existing comprehensive group and count nested
owned data, repeated reads, updates and returns with exact expected output.
Decimal's library-free successes also run under counted allocation.

## Decimal callable cleanup (#806)

Add a focused native Decimal allocation group over decimalLeakPrograms;
the comprehensive allocation corpus continues to include it. It covers
owned Decimal arguments, Option payloads, closures and text parsing via
primitive values. Resolved Grill Log: use the existing malloc/calloc/free
instrumentation and exact output checks, with no library import or fallback.

## Native byte views (#827)

Include [[Backend Text View Programs]] in full and focused counted cleanup. Shared slices, Option payloads, closures and scalar tuples must return every allocation to zero. See [[Native Text Views]].

## Indexed stores (#840)

Count allocations over storeSuccessPrograms. Resolved Grill Log: the harness compiles one module, so library-importing programs are covered by differential runs only.

## Host services and type abstractions (#846)

Count allocations over `hostCountedPrograms` and abstraction successes.
Resolved Grill Log: task, scope, file and thread programs that own resources
run only through the counted harness; programs that would wait or touch the
network stay out of it.

## Foreign handle claims (#853)

The counted harness exports a C fixture through the executable's own symbols.
A fixed address can be returned as a borrow, an owned claim or several counted
references. The fixture traces reads and releases to stdout, and also traces
releases to stderr to check their order against fatal diagnostics. Exact stdout
traces distinguish explicit releases from teardown and require borrowed handles to
remain unclaimed. Duplicate ownership and stale generations stop with E7021
and E7022 respectively, with the still-live claim released before the refusal
is reported. A null text result (E7024) must free its text argument copy and
release the handle. A record with one missing text field must release both
its argument copy and its handle before E7024, and invalid UTF-8 in another
field takes priority (E7025). The fixture also renders the address itself, so handle
rendering is tested without assuming a process address. The exit-time allocation
counter remains active on failures.

Resolved Grill Log: use stable fixture addresses so recycling and duplicate
ownership do not depend on the system allocator. Require exact stdout on all
paths, including teardown before a normal result, and a release trace followed
by the diagnostic prefix on failure. The differential corpus separately checks
the full rendered diagnostic. Export the test symbols only for this fixture.

The handle entry result case checks that teardown precedes the printed result
and that the rendered address and entry box are both released.

A folded record used exclusively as a foreign argument exercises layout
discovery without a local of that type. The C fixture reads its only field.

## Scalar foreign slots (#854)

Resolved Grill Log: interleave a written slot before a supplied operand and
an untouched slot after it. Count the result tuple and preserve its unit
first member. The unwritten slot must contain zero.

A scalar-only record slot checks zeroed fields, nested padding, and release of
the intermediate decoded record.

## Text slots (#854)

Resolved Grill Log: Count allocation ownership for both null and non-null text slots.

## Owned foreign slots (#854)

Resolved Grill Log: count one fresh claim and one null slot, and verify
that a duplicate address is released only once before E7021.

The mixed text result uses a slot and a direct result that both alias the
same input buffer. Both outputs must survive release of the argument copy.

A direct owned result and a distinct handle slot share the batch and each
release once.
## Drop programs (#1028)

The success drop corpus is counted for allocations, so a drop that runs but
releases nothing fails as a leak.

Resolved Grill Log: the counted corpus is the same one the trace property
uses, so a program cannot pass one and fail the other.
