---
type: moc
tags: [moc, adr]
---

# Decision Map

- [[ADR-0034-templates-and-extends]] — accepted: compile-time `template` declarations, `extends` record/bound algebra, `infer` pattern extraction, `only`/`without`, and standard type templates expanding to flat nominal Pudu types.
- [[ADR-0035-desktop-target-triples]] — accepted: a desktop target is a closed triple the C compiler proves; system constants are settled by the target headers (#1190).
- [[ADR-0033-ark-on-its-own-branch]] — accepted: the engine namespace moves to the `ark` branch; dev and main ship only `Std`.
- [[ADR-0032-api-lifecycle]] — proposed: lifecycle through declared attributes, target versions from the manifest, a removal ledger and a compatibility check (#1084).
- [[ADR-0031-compiled-native-execution]] — proposed: direct calls, compiled views and one-crossing frames for native execution.
- [[Foreign Pointers and Runs]] — proposed lifetime, bounds and ABI contracts (#877).
- [[Native Mobile Targets]] — host entry, Apple SDK builds, and mobile target refusals.

- [[Callee First Call Evaluation]] — accepted callee-first conformance repair; implementation pending.

- [[ADR-0025-if-without-else-unit-results]] — accepted correctness clarification: no-else conditionals yield unit on both normal paths across typing, evaluation, residualization and native lowering.
- [[ADR-0025-integrated-engine-namespace]] — superseded by [[ADR-0033-ark-on-its-own-branch]].
- [[decisions/ADR-0026-a-webview-is-a-renderer|ADR-0026 A WebView Is a Renderer]] — accepted: the program owns the application; one record channel crosses the native boundary; deny by default; updates always verified.

- [[ADR-0024-building-a-web-application-for-any-host]] — accepted: one build step the application
  calls, rendering its pages in parallel and writing them with the chosen host's routing.
- [[ADR-0023-bounded-range-extent]] — accepted: a range has a measurable extent only when both ends
  are present, and array sequence patterns do not silently admit tuples in the evaluator.
- [[ADR-0021-a-value-the-library-owns]] — accepted design, not yet implemented: opaque by-value
  resources preserve nested ABI shape, declare transfer per result and identity by layout paths, and
  qualify live claims with generations so reused addresses or integer names do not revive stale
  values.
- [[ADR-0022-lending-a-place]] — accepted: a place is a `var`, a `mut` field, an array element, or `*r`; `&mut` is only a parameter type and a call argument, and the evaluator hands each loan back on every exit, which the rules make indistinguishable from writing through it.
- [[Foreign Callbacks and Thread Affinity|ADR-0028 Foreign Callbacks and Thread Affinity]] — accepted design, not yet implemented: a callback is a C function pointer plus a context key, registered as an owned token, run on the invoking thread, and never unwound through a foreign frame.
- [[Native Foreign Call Sites|ADR-0027 Native Foreign Call Sites]] — accepted: a native program calls each foreign function through a pointer of its declared C type, resolving libraries and symbols as the interpreter does, without libffi.
- [[ADR-0020-handing-a-library-a-run-of-bytes]] — accepted: a run of bytes a library only reads crosses as `Bytes`, which is most of what "buffers" means; the runs a library writes into or allocates keep their own ownership and lifetime questions.
- [[ADR-0019-getting-a-value-back-out-of-a-library]] — accepted: output slots return beside the
  native result, pointer absence is explicit, and scalar initialization is an unsafe contract rather
  than a zero-value guess.
- [[ADR-0015-hash-contract-and-hash-map]] — coherent equality/hashing and deterministic persistent hash maps.
- [[ADR-0018-calling-a-library-written-elsewhere]] — accepted: a foreign block declares a library once, ownership is named in the declaration, and calling one needs the capability the language already reserved.
- [[ADR-0017-what-the-web-layer-refuses]] — accepted: framing ambiguity, header injection, cross-site changes, off-site redirects, escaping paths, and self-disclosure are refused by default.
- [[ADR-0016-an-application-is-a-value]] — accepted: wiring is a graph the programmer wrote, lifecycle is a list, and the program is a value that can be read without being run.

- [[ADR-0001-language-purpose-and-v1-scope]] — coherent native systems-language purpose and staged feature admission.
- [[ADR-0002-compiler-pipeline]] — explicit Haskell phases, checked Core IR, interpreter oracle, and C11 backend.
- [[ADR-0003-ownership-and-resource-safety]] — moves, non-lexical borrows, deterministic destruction, and safe/unsafe boundary.
- [[ADR-0004-team-delivery-and-agent-review]] — issue branches, independent agent review, integration, and release flow.
- [[ADR-0005-performance-and-low-level-optimization]] — compiler throughput and proof-preserving native optimization.
- [[decisions/ADR-0006-integer-widths-and-std-numerics|ADR-0006 Integer Widths and Std Numerics]] — integers carry their width at run time; what `Std` promises about numbers.
- [[decisions/ADR-0007-decimal-precision-and-rounding|ADR-0007 Decimal Precision and Rounding]] — `Decimal` is exact, and division is exact or an error rather than silently rounded.

## Referenced by

[[00-INDEX]] · [[architecture/_MOC]]

- [[decisions/ADR-0008-protocol-oriented-typestate|ADR-0008 Protocol Oriented Typestate]] — withdrawn.
- [[decisions/ADR-0009-effects-in-the-type|ADR-0009 Effects in the Type]] — proposed: one capability set in the signature, replacing `comptime`, `unsafe`, and the runtime effect gate.
- [[decisions/ADR-0010-refutable-pattern-conditions|ADR-0010 Refutable Pattern Conditions]] — accepted: `if let` binds one successful pattern without introducing a second pattern semantics.
- [[decisions/ADR-0011-propagation-over-re-matching|ADR-0011 Propagation Over Re-Matching]] — accepted: an arm that rebuilds its own failure is punctuation, not a decision; `?` carries both `Result` and `Option`, and `let … else` binds past a fallback that cannot fall through.
- [[decisions/ADR-0012-diverging-blocks-preserve-never|ADR-0012 Diverging Blocks Preserve Never]] — accepted: a resultless block ending in a direct control transfer preserves `Never` instead of fabricating unit.
- [[decisions/ADR-0013-ordered-set-literals-and-membership|ADR-0013 Ordered Set Literals and Membership]] — accepted: `#{...}` constructs the existing ordered Set and `in` performs Set-only membership at comparison precedence.
- [[decisions/ADR-0014-parameters-of-higher-kind|ADR-0014 Parameters of Higher Kind]] — accepted: a type parameter states its arity and may stand for a constructor, so a trait can abstract over the container.
