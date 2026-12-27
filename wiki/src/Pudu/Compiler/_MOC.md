---
type: moc
tags: [moc]
aliases: [Program Compiler Module Map]
---

# Program Compiler Module Map

- [[Compiler Lower Store]] · [[Compiler Lower Multi Map]] — indexed stores, hashing and MultiMap primitives, direct and as values (#840).
- [[Compiler Lower Concurrent]] · [[Compiler Lower Scope]] — host concurrency and task-scope joins (#846).
- [[Compiler Lower Dynamic]] — dynamic trait sums and widening (#846).
- [[Compiler Lower Kernel Host]] · [[Compiler Lower Kernel Lanes]] · [[Compiler Lower Kernel Shape]] — host, lane and shape primitives (#846).
- [[Compiler Lower Foreign]] — calls to foreign declarations through typed native call sites (#850).
- [[Compiler Lower Word Map]] — checked direct/value sparse-word algebra (#810).

- [[Compiler Frame Lowering]] · [[Compiler Frame State]] · [[Compiler Frame Body]] — structured Core to explicit continuations for #499.
- [[Core Frame IR]] · [[Native Frame Lowering Tests]] — typed flat blocks and ordering/transfer evidence.

- [[Compile-Time Dependency Closure]] — transitive source inputs of expansion
  and folding, including ordinary pure helper bodies.

- [[Program Reflection Spec]] — loaded Meta accessor and heterogeneous-sequence checks.

- [[Compiler Product Publication]] — cache admission and analysis/execution product lifetime.

- [[Compiler Constants]] — transitive checked products selected for imported constant folds.
- [[Program Cache Spec]] — cold/warm product and constant dependency regression checks.

- [[Compiler Program]] — dependency discovery, module graph ordering, and cross-module interface
  orchestration.
- [[Compiler Program Kept]] — modules kept from one compile, reused by the next when their names, texts and settings are unchanged (#1273).
- [[Compiler Program Kept Spec]] — recompile equivalence and the changes a recompile must notice (#1273).
- [[Compiler Program Templates]] — template, type and refinement expansion from imports (#1273).
- [[Compiler Lower]] — checked tree to [[Core IR]], with typed `E6001` refusals for everything the
  native subset does not carry.
- [[Compiler Lower Drop]] — owned locals, scope-end drops and one glue per needs-drop type (#1028).
- [[Compiler Lower Function Body]] — entry and named-function boundaries, with body callbacks (#846).
- [[Compiler Lower Body]] — the block, statement, expression, and call-site traversal the reachability
  driver drives; state and signature admission have separate modules.
- [[Compiler Library]] — where a module is looked for, and how `Std` resolves from the distribution.
- [[Compiler Literals]] — integer literals resolved to their kind and value once, after checking.
- [[Compiler Literals Spec]] — resolved and preserved literal regressions.
- [[Compiler Entry]] — the program entry rules (E2020, E2021) shared by every executing command (#1247).
- [[Compiler Entry Spec]] — entry refusals, library acceptance and the exact E2020 text.
- [[Compiler Cache]] — compiled products kept across runs under content and interface keys.
- [[Compiler Vocabulary]] — identifiers a module's text holds, as sorted hashes, for reach (#1334).
- [[Compiler Reach]] — modules whose checks a module can observe, computed once per program (#1334).
- [[Compiler Verdict]] — clean verdicts replayed under the same inputs, answering a file without checking it (#1258).
- [[Compiler Image]] — stored program images, starting a program whose files and surroundings are unchanged from its last clean run (#1349).
- [[Cache Location]] — cache root, compiler identity and hex digests shared by the product and native caches.
- [[Compiler Manifest Parse]] — the text of `pudu.toml` as a value
- [[Compiler Manifest]] — one-read project snapshots, ordered dependency roots, version diagnostics,
  and setup-operation evidence.
- [[Standard Library Program Spec]] — loaded-standard-library discovery and qualified-member diagnostic regressions.
- [[Program Spec]] — the aggregate program-compiler property list.
- [[Program Graph Spec]] — discovery, graph, interface, and search-root regressions.
- [[Program Test Common]] — complete-program evaluation and exact diagnostic observations for tests.
- [[Language Foundation Program Spec]] — function literal, capture, range, slice, and destructuring regressions.

Dependency direction: Library → Program. Only [[Compiler Program]] reads files.
- [[Compiler Lower Method]] — implementation members and trait defaults as direct calls (#551).
- [[Compiler Lower Generic]] — specialization of generic bodies (#552).
- [[Compiler Lower Try]] — `?` on Result and Option (#553).
- [[Compiler Lower For]] — `for` over ranges and sequences (#554).
- [[Compiler Lower Lambda]] — lambdas and function values (#555).
- [[Compiler Lower Array]] · [[Compiler Lower Call]] — arrays and direct calls (#556).
- [[Compiler Lower Array Loop]] — collection traversal, callback validation and selected predicate results.
- [[Compiler Lower Arguments]] — evaluated operand selection for native calls (#956).
- [[Compiler Lower Sort]] · [[Compiler Lower Slice]] — sortBy and slicing by a range (#558).
- [[Compiler Lower Convert]] — convertInteger (#560).
- [[Compiler Lower Keyed]] — maps and sets (#561).
- [[Compiler Lower Range]] — range values (#564).
- [[Compiler Lower Bytes]] — byte sequences (#565).

## Referenced by

[[src/Pudu/_MOC]] · [[Compiler Pipeline]]

## Native function delivery (#488)

- [[Compiler Lower State]]
- [[Compiler Lower Signature]]

- [[Compiler Lower Control]] — resolved scalar loop targets, transfers and divergence (#489).

- [[Compiler Lower Types]] — same-module solved types for native lowering (#491).

- [[Native Solved Types Tests]] — canonical representation and fact identity regressions.

- [[Compiler Lower Scalar]] — represented operators and ordered runtime failures (#494).

- [[Compiler Lower Constant]] — typed frozen data projection, including collections and ranges (#808).

- [[Compiler Lower Reference]] — checked shared-reference identity lowering (#544).

- [[Compiler Lower Intrinsic]] — first-class builtin bodies, including Decimal primitives (#806).
- [[Compiler Lower Place]] — field and element assignment (#649).
- [[Compiler Lower Loan]] — `&mut` parameters and their call sites (#651).
- [[Compiler Lower Decimal]] — Decimal literals and primitives (#802).
- [[Compiler Lower Method Value]] — built-in methods as values (#644).
- [[Compiler Lower Default]] — default parameter values (#638).
- [[Compiler Lower Stop]] — panic and untyped convertInteger, direct and as values (#633).
- [[Bound Receiver Evidence Delivery]] — complete selected bound and receiver facts for #735.

- [[Program View Spec]] — public view compatibility and boundary evidence.

- [[Program Attribute Spec]] — declared attribute uses and their refusals, one exact-code property (#965).
- [[Compiler Verdict Spec]] — clean verdict replay, misses and the disabled cache (#1258).

- [[Compiler Lower Markup]] — kept closed `Std.Html` calls, built once per run.

## Numeric method modules (#1218)

- [[Lower Kernel Numeric]] — native primitives for the built-in Int and Float64 methods that are not float kernels.
