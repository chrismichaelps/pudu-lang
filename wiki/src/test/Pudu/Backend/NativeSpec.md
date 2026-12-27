---
type: module
path: "@root/test/Pudu/Backend/NativeSpec.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, backend, conformance]
aliases: [Backend Native Tests, Native Conformance Tests]
---

# Backend Native Tests

Word-map algebra (#810): register focused explicit-output and refusal groups
over [[Backend Word Map Programs]]. Resolved Grill Log: reuse byte-exact
whole-program conformance, with no interpreter fallback or relaxed diagnostics.

Add UInt and fixed unsigned entry statuses, including the UInt64 maximum.
Resolved Grill Log: preserve IntValue reporting without signed narrowing; use
the existing differential status/output harness.

Extend entry-status cases for fixed signed results, including negative minimum,
positive 127 and values clamped to 255. Resolved Grill Log (#497): compare actual
native status/output with the existing IntValue CLI policy for every admitted kind.
Rename the integer property labels to cover both platform and fixed signed kinds;
the corpus and oracle assertions remain shared.

## Explicit frame emission (#499)

Compile checked Core through lowerFrames and emitProgram's typed result before
invoking the toolchain. The unchanged observable conformance assertions include
the wide recursion regression. Resolved Grill Log: faults fail the test before
compiling, with no recursive-emitter fallback or relaxed oracle comparison.

## Regex conformance (#1233)

The interpreter mirror `isIntOrUnit` treats a completed `Ok(())` entry as nothing to report, matching the native entry tail in [[Backend Frame Program]]; `Err` and non-unit `Ok` values are still reported.

The native regex program answers as the interpreter does: [[Uses Regex]] runs through both evaluators and the compiled executable must match the interpreter on all 36 cases, including the find-all cases that advance past empty matches and the non-ASCII capture offsets.

## Entry defaults

The exit-status corpus compares default order, earlier parameter scope,
missing-argument and stopping-default diagnostics, and async task capture.

## Purpose and interface

`backendNativeProperties` holds native execution to the tree interpreter, byte
for byte: for each conformance program it runs the program in-process through
the evaluator and as a real compiled executable through [[Backend Toolchain]],
and compares standard output, rendered diagnostic text, and exit status. This
is the test that makes "the interpreter is the semantic oracle" a checked fact
rather than a design intention.

## Behavior and dependencies

- Success paths: arithmetic and comparisons, `if`/`else` values, `while`
  loops with accumulating locals, early `return`, `print` of integers,
  booleans, string literals, and `display(...)`.
- Functions: helper functions with parameters, nested and sequenced calls,
  argument evaluation order (functions that print as they are called),
  unit-returning functions, early returns inside called functions, recursion,
  and mutual recursion — each run both ways and compared byte for byte.
- Regression corpus: [[Backend Function Programs]] supplies typed helpers, Unicode names, effect ordering, operand freezing, short-circuiting, recursion, mutual recursion, and exact depth-bound/reset cases.
- Loop control: [[Backend Control Programs]] compares scalar loop results, nested and labelled transfers, repeated labels, condition reevaluation and enclosing-condition transfers, break-operand transfers, Never joins, Never scalar operands, nested unit returns, unit-valued if-without-else, print/display transfers, short circuit, and discarded-value effects and arithmetic failures.
- Exit statuses: `0`, nonzero, values above 255, and negative results — the
  `reportResult` clamp on both sides.
- Refusal paths: division by zero (`E7004`) and overflow for `add`,
  `subtract`, `multiply`, `divide` (INT64_MIN / -1), and `negate` (`E7005`) —
  stdout, stderr text, and status 1 must all match, with the excerpt and
  caret rendered from the program's own source.
- Call depth: a program whose recursion passes the evaluator's bound aborts on
  both sides with the identical `E7002` rendering at the identical call span
  and exit status 1.
- Toolchain paths: missing compiler, a scripted compiler that fails to start,
  a scripted compiler that hangs past `PUDU_CC_TIMEOUT`, a scripted compiler
  that rejects the C, and an unwritable output path — each maps to its
  `E6002`–`E6006` diagnostic.
- Generated C is asserted warning-free under the fixed flag policy.

The interpreter side runs `evaluateProgramEntryFolded` with standard output
redirected to a capture file and renders diagnostics with the interpreter's
own renderer; the native side runs the published executable with
`readProcessWithExitCode`. Both sides use the same exit-status arithmetic,
mirrored from the `pudu` executable's `reportResult` in one documented
helper.

Resolved Grill Log: standard-input cases feed the same bytes to both engines.
The interpreter temporarily borrows a file handle and restores its input after
each case. The executable receives the file as standard input. Assert exact
output for an empty line, an unterminated line, repeated end of input, calls
through a builtin value, and a persistent decoding refusal.

## Algorithm and negative logic

Programs are written to a fresh temporary directory as files whose names
match their module names — the compiler's own stem rule — so the conformance
run is an ordinary build of an ordinary program, not a special path. When no
C compiler is found the execution checks are skipped with an explicit note;
they are never silently passed. The missing-compiler check hides the compiler
by pointing `PATH` at an empty directory, because an empty `PATH` makes
discovery throw rather than answer. Colour is off in both capture paths, so
the comparison is plain text by construction, and the exit-status clamp is
checked at its boundaries rather than sampled.

Uses [[Compiler Pipeline]], [[Evaluator]] entry evaluation, [[Diagnostic Render]], [[Compiler Lower]], [[Backend Emit]], [[Backend Toolchain]],
[[Backend Runtime]], [[Diagnostic Evaluation]], and the shared test
coordinator.

## Resolved Grill Log

- **Q:** How is milestone #488 protected against C evaluation-order drift? **A:** Pure checks assert reachable function signatures and refusal spans; execution checks compare nested calls, mutable operand snapshots, short-circuit effects, recursion, and depth-bound diagnostics against the interpreter.
- **Q:** May unsupported signatures pass because they are uncalled? **A:** Yes; reachability is the contract. A reachable unsupported signature refuses at its own construct, and an unreachable one never enters Core.

## Strategies from another module

The native conformance list adds `test-fixtures/derive/HandWritten.pudu`, so the native build must answer as the interpreter does for a strategy whose implementations come from another module.

## Grill Log

- **Q:** Why does the interpreter mirror `isIntOrUnit` accept a completed `Ok(())` as silent? **A:** The native entry tail prints nothing for it, so the mirror must agree or parity fails on a healthy program; `Err` and non-unit `Ok` remain reported.
- **Q:** How are programs of several modules tested? **A:** `conformanceWith` writes each module beside `Main.pudu`, and every program, one module or many, is built through whole-program lowering (#539).

Foreign calls are compared with the interpreter's bridge in two properties: [[Backend Foreign Programs]] success programs and E7015 refusals (#850).
- **Q:** Why does the native list gain the hand-written strategy fixture? **A:** A strategy from another module is the case the native build must answer as the interpreter does.

## Callable entries and singleton tuples

The differential corpus executes a recursive source main with a defaulted parameter and prints a one-member tuple.

## Native indexing through Std.Index

The property "native indexing through Std.Index answers as the interpreter does" runs `test-fixtures/language/MultiIndex.pudu` through both evaluators and compares the compiled executable byte for byte. The fixture covers tuple keys, mixed key types, twelve indices, array keys, generic bounds, evaluation order and `MdSpan` views.

## Referenced by

[[Repository Test Runner]] · [[src/_MOC]] · [[src/Pudu/Backend/_MOC]] · [[Backend Toolchain]] ·
[[Backend Emit]] · [[Backend Runtime]] · [[Backend Emit Tests]] · [[Backend Module Programs]]


## Solved native type inputs (#491)

Construct native facts from the root CompileResult used for the checked tree. Existing differential harness also executes inferred/aliased scalar signatures and annotated mutable locals, checking stdout, stderr, status and warning-free C.

Resolved Grill Log: consume canonical settled checker facts; preserve structural Never, print carrier refusals and existing runtime representations. Rejected: re-inference, display-name ABI selection, offset-only identity or silent fallback.

## Platform Int operators (#495)

Register integer success/refusal groups through the existing conformance function: actual tree evaluation versus compiled C stdout/stderr/status and zero warnings. Keep these groups distinct for focused runs.

Resolved Grill Log: boundary and failure matrices execute real native binaries; fixed repeated properties are not described as randomized sampling. Keep full numeric-family coverage pending.

The integer success harness accepts expected stdout and requires the interpreted stdout/stderr/status to equal it before differential comparison. Expected values use independent mathematical formulas in the corpus, not production integer kernels. Resolved Grill Log: two matching wrong results must still fail the gate.

## Exact integer entry status (#498)

Add an accepted deferred positive-2^63 entry result to statusPrograms; tree and
native must both clamp it to 255 with no extra value output. The integer corpus
also tests helper returns and local/branch/loop propagation of this value.
Resolved Grill Log: an internal carrier sign bit cannot reinterpret positive
2^63 as a negative exit result. Preserve reportResult's actual value semantics.

## Wide source admission (#507)

Extend entry status sources for Int128/UInt128 extrema, high unsigned values, 0/1/255/256 and deferred positive 2^127. Reuse the exact stdout/stderr/status oracle with both evaluator modes and mathematical integer matrices. Resolved Grill Log: no signed narrowing or extra entry-result rendering, no relaxed diagnostic comparison and no test module above 500 lines. [[Native Wide Source Admission]].

## Float conformance (#512)

Two groups run [[Backend Float Programs]]: success programs against their IEEE
answers and the interpreter, refusals against the interpreter's rendered
diagnostics.

## Text conformance (#515)

Two groups run [[Backend Text Programs]]: success programs against their
answers and the interpreter, refusals against the interpreter's diagnostics.

## Str method conformance (#516)

Two groups run [[Backend Text Method Programs]] against hand-written answers
and the interpreter's refusals.

## Char conformance (#518)

Two groups run [[Backend Char Programs]] against hand-written answers and
the interpreter's refusals.

## Tuple conformance (#521)

Two groups run [[Backend Tuple Programs]] against hand-written answers and
the interpreter's refusals.

## Record conformance (#521)

Two groups run [[Backend Record Programs]] against hand-written answers and
the interpreter's refusals.

## Focused byte conformance

Resolved Grill Log: register dedicated Bytes success and runtime-refusal
properties using the existing differential harness and independent answers.
`PUDU_TEST_MATCH="native Bytes"` selects only this corpus during iteration.
The full gate and multi-module corpus remain intact.

## Output Results (#566)

Resolved Grill Log: Register output success/refusal properties using Backend Output Programs. Capture stderr along with stdout for the interpreter, then append rendered runtime diagnostics, preserving healthy source stderr as observed native output.

## Failing output entries (#1245)

Register `testOutputFailures` over `outputFailurePrograms` in [[Backend Output Programs]], expecting exit status 1 with the rendered `Err` on standard error. The interpreter oracle treats an `Err` entry as stderr text plus status 1, matching the native entry tail. Resolved Grill Log: an `Err` from `main` is a failure, so native and interpreter runs must agree on status 1 and must not print it on standard output.

The native async entry follows the same contract. The property "native async entries that fail report on standard error as the interpreter does" runs `hostFailurePrograms` and `shapeFailurePrograms`, comparing standard output, standard error and status 1 with the interpreter for each program.

## Expression bodies (#567)

Resolved Grill Log: Register focused expression-body explicit-output and runtime diagnostic properties from Backend Expression Body Programs, using the existing differential harness.

## Named callable dispatch (#568)

Resolved Grill Log: Register focused named-callable explicit-output and exact diagnostic properties with the existing conformance harness.

The named-callable lane also reruns the existing closure success/refusal corpus
to protect captured lambdas, higher-order calls, ordering and rendering.

## First-class output builtins (#569)

Resolved Grill Log: Register focused output-callable explicit stream answers and runtime failure parity through the existing harness.

## BigInt (#800)

Run [[Backend BigInt Programs]]: successes with hand-written answers and failures against the interpreter.

## Decimal (#802)

Run [[Backend Decimal Programs]].

## Focused folded constants (#808)

Register explicit-output and runtime-refusal groups over the three constant
corpora in [[Backend Module Programs]]. Resolved Grill Log: reuse the same
whole-program compiler and byte-exact oracle, retaining comprehensive module
groups rather than replacing them with this focused lane.

## Integer matrix shares (#815)

The integer operator matrix compiles one C program per row and took twelve
minutes on Linux as one property, longer than any shard of the rest of the
suite. It is registered as eight properties over interleaved rows (row index
modulo eight), so test shards spread it; together they hold every row once.

Resolved Grill Log: interleaving rather than contiguous ranges keeps each
share's mix of matrix and single-program rows alike, so no share carries all
the large matrices.

## Native byte views (#827)

Register focused native text-view explicit-output and refusal groups over [[Backend Text View Programs]] using the existing differential compiler/runner. See [[Native Text Views]].

## Indexed stores (#840)

Register the store success, module and refusal corpora as two properties. Resolved Grill Log: module programs run in the same expected-output conformance as single-module ones.

## Host services and type abstractions (#846)

Register two differential groups over [[Backend Host Programs]] and two over
[[Backend Abstraction Programs]]: successes compare with the interpreter byte
for byte, and runtime failures retain its diagnostics and exit status.
Resolved Grill Log: the new corpora use the existing whole-program conformance
runner, so a refusal or mismatch shows the same site a reader would see.
[[Backend Service Programs]] registers one more group the same way. The
library float group compares with the interpreter alone: its programs print
kernels whose last bit belongs to the machine's math library, so no answer
can be written for them.

Resolved Grill Log (#871): status programs cover entries with parameters,
which stop with the evaluator's located E7003 before any body effect.

## Resolved Grill Log for C11 FFI conformance

Use the existing linked-native conformance harness with explicit outputs for the #877 crossings so agreement alone cannot hide a shared error.

## Callback width conformance (#1028 audit)

The linked native conformance also carries a callback at the bridge's declared
width: the context and thirty-one values, which the native runtime must admit
and answer with the interpreter's value.

Resolved Grill Log: the boundary is proved by a program the checker admits,
not by a runtime refusal, so a runtime that refused an admitted width would
fail here.

## Resolved Grill Log for Foundation conformance

Run Objective-C Foundation conformance on macOS and record the platform skip elsewhere. Compare fixed output as well as interpreter/native diagnostics.

## Ledger audit programs (#1022)

The module conformance property runs `ledgerAuditPrograms` after `modulePrograms`, and the module refusal property runs `ledgerAuditRefusals` after `moduleRefusalPrograms`. See [[Backend Ledger Audit Programs]].

Resolved Grill Log: the ledger programs join the existing module properties, so Partial claims run in both engines without a new property.
## Drop programs (#1028)

The native suite runs `dropSuccessPrograms` against their written traces and
against the interpreter, and `dropStopPrograms` against the interpreter, so a
drop that is missing, late or in another order fails in one engine.

Resolved Grill Log: the drop programs join the native properties rather than
a new suite, so the same corpus answers trace parity and stop parity.
