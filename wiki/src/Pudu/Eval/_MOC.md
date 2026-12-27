---
type: moc
tags: [moc, module]
---

# Evaluator Module Map

- [[Eval Arithmetic Tests]] — scalar operators and tuple-ordering regression checks.

- [[Eval MultiMap]] — fused persistent append and indexed membership beneath Std.MultiMap.

- [[Eval Function Closure Tests]] — receiver, generic, qualified, and missing Decimal dispatch checks.

- [[Eval Runtime]] — scoped resource ownership shared by evaluation modes.
- [[Eval Drop]] — user `drop` before parts, once per owned value (#1028).
- [[Eval Context]] — serialized accepted-state retention across evaluator actions.

- [[Eval Foreign Result]] — exact non-owning result conversion and shape failures.

- [[Eval Foreign Resource]] — destructor preflight, failed output cleanup, and cleanup diagnostics.

- [[Eval Entropy]] — bounded operating-system cryptographic entropy.
- [[Eval Hash Map]] — persistent indexed buckets and deterministic map order.
- [[Eval Bytes]] — compact byte values and their built-in operations.
- [[Eval Handle]] — runtime-owned streaming file handles.
- [[Eval Socket]] — runtime-owned TCP sockets and typed host outcomes.
- [[Eval Listener]] — listening sockets a watcher keeps open between the starts of a program.
- [[Eval Compress]] — bounded gzip compression and decompression through zlib.
- [[Eval Tls]] — secured connections held for one evaluation.
- [[Eval Concurrent]] — thread, channel, mutex, and atomic-cell tables.
- [[Eval Concurrent Line]] — waiting line: one wake per release, the awake waiter's hand-off, timed waits.
- [[Eval Concurrent Channel]] — bounded queue whose senders and receivers wait in separate lines.
- [[Eval Concurrent Mutex]] — single-holder lock with refusal of recursive and foreign use, and closing.
- [[Eval Collection]] — asks the run-time system to collect on several cores once a program starts a thread.
- [[Eval Desktop]] — evaluation-owned desktop windows and serialized present/pump/close lifetimes.
- [[Eval Audio Device]] — validated bounded PCM playback through a private target adapter.
- [[Eval Audio Stream]] — evaluation-owned persistent playback, controls, telemetry, and media clock.
- [[Eval Audio Kernel]] — compiled exact waveform and automation loops for bounded PCM slices.
- [[Eval Hash]] — digest, password-derivation, and collection-mixing primitives.
- [[Eval Builtin TextNumber]] — reading the number a whole text spells, for `toInt`, `toFloat`, and `toDecimal`.
- [[Eval Checksum]] — CRC-32, CRC-32C, CRC-64, and FNV-1a over bytes, chained a chunk at a time.
- [[Eval Frozen]] — constant values that are plain data, bound at link instead of evaluated again.
- [[Eval Install]] — a module's declarations into the environment, functions before constants.
- [[Eval Constant Order]] — the order a module's constants are worked out in, after the constants each one reads.
- [[Eval Effect]] — the operations that reach outside the program, and the refusal that keeps them out of constant folding.
- [[Eval Builtin]] — the effects, built-in methods, and conversions the prelude wires in.
- [[Eval Builtin Definition]] — the closed wired-in function vocabulary and canonical source names.
- [[Eval Stop Requests]] — process-wide stop observation.
- [[Eval Clock]] — calendar time and subprocesses.
- [[Eval Io]] — the effects a program may perform, each answering with an outcome.
- [[Eval Keyed]] — the runtime semantics of `Map` and `Set`, kept in key order by a balanced tree.
- [[Eval Order]] — which values may be keys, and the order they are compared by.
- [[Evaluator]] — declaration installation, statement and expression walking, and bounded execution.
- [[Eval Dispatch]] — array method dispatch (currently inline in Eval.hs, extraction planned).
- [[Eval Capture]] — which names a function literal can reach, so a capture holds only those.
- [[Eval Range]] — what a range is, and what can be asked of one without walking it.
- [[Eval Render]] — how a runtime value prints, and what a diagnostic calls its shape.
- [[Eval Method]] — the closed vocabulary of built-in methods a value answers to, and the name each is spelled by.
- [[Eval Compile]] — function bodies compiled to closures once per run.
- [[Eval Frame]] — one level of bindings, a name map or a compiled body's slots, read by name.
- [[Eval Compile Layout]] — whether a compiled body runs on slots, and where its locals sit.
- [[Eval Compile Walker]] — the state a body compiles against, and where its names and bindings live.
- [[Eval Compile Operation]] — a binary operator's function, chosen once per site.
- [[Eval Compile Site]] — what the syntax of a call site settles, and the direct entry it keeps.
- [[Eval Compile Cache]] — compiled bodies kept for a run, shared by its threads.
- [[Eval Rope]] — text built by `+` held as chunks, joined once when read.
- [[Eval Sort]] — stable natural merge sort by a program's comparison.
- [[Eval Value]] — runtime values, and the total order the keyed collections are held in.
- [[Eval Foreign]] — the call into a library written elsewhere, and every check made before the value leaves.
- [[Eval Env]] — environment frames, control unwinding, and abort diagnostics.
- [[Eval State]] — the types of the evaluation state, split into the per-call `Env` and the per-run `Fixed`.
- [[Eval Match]] — total pattern matching against values.
- [[Eval Operator]] — unary, binary, member, index, and `?` semantics.
- [[Eval Place]] — storing into a variable, a field, an element, or `*r`, and handing a `&mut` loan back.
- [[Eval Array]] — Array[T] runtime values, indexing, iteration, and 42 accessor methods.
- [[Eval Verify]] — runtime verification and integrity assertion preflight.

Dependency direction: Builtin Definition → Value → Env → Operator/Match/Array → Dispatch → Evaluator. No evaluator module imports a parser or resolver module other than [[Syntax Tree]].

- [[Eval Test Coordinator]] — executable registration of evaluator regression properties.
- [[Eval Binding Flow Tests]] — lexical order, branches, transfers and pure loop semantics.
- [[Eval If Unit Tests]] — no-else unit production, contextual checking, folding and boxed kernel admission.

- [[Runtime Series Map]] — pure numeric occurrence storage beneath Value/MultiMap.

- [[Eval Data Tests]] — structural Decimal equality and retained numeric representation.

- [[Eval Foreign Callback]] — interpreter registration values and token unregistration.

## Referenced by

[[src/Pudu/_MOC]] · [[Semantics]]

- [[Eval Foreign Binding]] — native metadata extracted unchanged from runtime values.

- [[Eval Loop Kernel]] — complete pure regions, proven MultiMap calls and closed module functions.
- [[Eval Loop Plan Cache]] — per-run cache of tagged plans and planner refusals, with inlined callee revalidation (#1212).
- [[Eval Loop Callback]] — whole-array `map`, `filter`, and `reduce` lowered as loops on the tagged VM, declined to the evaluator otherwise (#1357).
- [[Eval Loop Tier]] — tier sequence that chooses the machine-word VM, the tagged VM, or the boxed kernel (#1212).
- [[Eval Vm Engine]] — the one module that calls the three register engines in C, with allowances and the stop word (#1325).
- [[Eval Vm Memory]] — working memory of engine runs kept between them: at most 16 blocks of 4 MB or less, one run at a time, largest first (#1424).
- [[Eval Vm Tagged]] — facade of the tagged VM region planners and public surface (#1212).
- [[Eval Vm Tagged Isa]] · [[Eval Vm Tagged Kind]] · [[Eval Vm Tagged State]] · [[Eval Vm Tagged Pack]] — VM opcodes, kinds, planner state, and slot packing (#1212).
- [[Eval Vm Tagged Inputs]] — arrays kept between entries of a run, found by identity (#1363).
- [[Eval Vm Tagged Arith]] · [[Eval Vm Tagged Run]] · [[Eval Vm Tagged Call]] · [[Eval Vm Tagged Branch]] · [[Eval Vm Tagged Loops]] · [[Eval Vm Tagged Aggregate]] · [[Eval Vm Tagged Variant]] · [[Eval Vm Tagged Convert]] · [[Eval Vm Tagged Emit]] · [[Eval Vm Tagged Reason]] — operators, execution, inlined calls, branches, aggregates, variants of Option and declared sums, integer conversion, emission, and fallback reasons (#1212, #1351, #1405).
- [[Eval Vm Tagged Qualified]] — functions and scalar constants written as `Owner.name`, looked up as paths (#1358).
- [[Eval Vm Tagged Path]] — writes into an array or record inside another, and the push or pop of such an array, in place.
- [[Eval Vm Tagged Reclaim]] — whether a loop turn gives back its arena memory: `Turn`, `openTurn`, `closeTurn` (#1360, #1424).
- [[Eval Vm Tagged Text]] — `display` and `show` of an integer or `Bool`, and `display` of text or a character, lowered to STR_OF; text joined to a shown value (#1360, #1413, #1414).
- [[Eval Vm Tagged Character]] — `code()` of a character and `charFromCode(value)`, lowered on the register engine (#1413).
- [[Eval Vm Tagged Numeric]] — float functions and the built-in methods of numbers, lowered on the register engine (#1418).
- [[Eval Vm Tagged Function]] — a whole function that calls itself, planned as one region with frames of one width (#1212).
- [[Eval Loop Step]] · [[Eval Loop Step Tests]] — strict unboxed region outcomes, structured refusal/transfer and scratch cleanup.
- [[Eval Vm Coverage Tests]] — each program run with the register VMs on and with `PUDU_VM=off`, values and diagnostics compared.
- [[Test Eval Engine Pause]] — counted and patient runs agree, and a timeout or stop word ends endless runs without pausing other threads (#1325).
- [[Test Eval Body Scope]] — a called body reads its names in the scope that declares it, with the VM on and off (#1353).
- [[Test Eval Whole Slot]] — a loop that moves a value with a length or tag moves its header with its payload, against the evaluator and the interpreter.
- [[Test Eval Nested Values]] — loops over arrays, records and tuples that hold one another, against the evaluator.
- [[Test Eval Variant Values]] — variants with several parts, `Result` with `?`, nested patterns, and values that hold their own type, against the evaluator.
- [[Test Eval Map Values]] — maps keyed by text, characters or integers, values of any kind, `toInt` on text, and writes whose value assigns, against the evaluator.
- [[Test Eval Nested Writes]] — writes, pushes and pops into an array or record inside another, and values given away before a write, against the evaluator.
- [[Test Eval Integer Conversion]] — `convertInteger` in a loop for every pair of integer kinds at the edges of their ranges, in chains and called bodies, and on random values, against the evaluator (#1405).
- [[Test Eval Loop Return]] — a `return` or a `?` inside a loop, for every kind of loop and value kind, with writes before the return, nested loops and called bodies, against the evaluator (#1406).
- [[Test Eval Member Read]] — reads of an array's `at`, `first` and `last`, a tuple's parts, and a declared method under a built-in name, in loops against the evaluator (#1408, #1409).
- [[Test Eval Compound Assignment]] — every compound operator against its written-out form, places, indexes worked out once, refusals, and the loop engine against the evaluator.
- [[Type Check Dropped Branch Spec]] — dropped values: branches of statements, `-> ()` bodies, plain values reported, branches that are read still agree.
- [[Test Eval Shared Storage]] — names that share one array or record inside a loop never see each other's writes, against the evaluator.
- [[Eval Vm Residency Tests]] — every corpus loop runs inside a register VM; shapes that do not are listed in `knownGaps` (#1212).
- [[Eval Loop Unboxed]] — machine-word integer fast path for proven kernel regions, exact refusal parity with the boxed kernel.

- [[Eval Call Argument]] — argument values and receiver lending places.
- [[Eval Call Needs]] — evaluator callbacks shared by call dispatch and argument discovery.
- [[Eval Call Scope]] — attaching a module's environment to the functions it declared, including functions held in constants (#1137).
- [[Eval Call Enter]] — entering a function whose body is prepared, with its arguments written to the body's positions (#1369).

- [[Mutex Admission Spec]] — bounded admission, ownership and timer retirement.

- [[Eval Binary]] · [[Binary Codec Properties]] — native binary wire encoding and checked decoding.

- [[Named Sum Value Properties]] — named sum identity, patterns, fields and frozen storage.

- [[Eval Record Construction]] — shared canonical construction and named field storage order.

- [[Runtime Witness Selection Delivery]] · [[Runtime Implementation Head]] · [[Eval Type Witness]] — structural implementation parameter binding (#735).
- [[Eval Declared Owner]] — method keys that keep a declared type named like a built-in apart from it (#529).
- [[Eval Webview]] — the evaluator's end of the WebView record channel (#833).

- [[Eval Http Headers]] — evaluator `httpHeaderPairs`, returning an empty array for a head the Pudu reader must read.

## Mirrored source pages

### Pudu/Eval

- [[Eval Aead]]
- [[Eval Child]]


## Numeric method modules (#1218)

- [[Eval Builtin Numeric Method]] — applies the built-in Int and Float64 methods to values, and refuses overflow through checked arithmetic.

## Failure call trace (#1336)

- [[Eval Env]] — `passing` records a call only when its action aborts; [[Eval Call]] wraps every closure call in it.

## Outside operations (#1464)

- [[Eval Outside]] — notes whether a run learned anything from outside its program.
