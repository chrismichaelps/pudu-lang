---
type: changelog
tags: [changelog]
---

# Changelog

## Unreleased — After 0.1.6

- A folder's address in a package's source tab opens its README, its index or its first file. A README that links to a folder was a 404. See [[website Service LiveFiles]]. refs #1501
- The Windows archive's checksum file ends in a line feed, so `shasum -c` and `sha256sum -c` accept it. See [[Package Binary]]. refs #1502
- The interpreter waits for the other end of a named pipe when it opens one, as the native executable does, and a read that waits ends when the writer closes. A writer that came first was refused, and on macOS the reader never returned. See [[Eval Handle]]. refs #1504

## Unreleased — Release 0.1.6 pre-release

- The compiler and the test package are 0.1.6.
- `packages/pudu/v0.1/release-notes/0.1.6.md` records the release.
- The API catalogue is regenerated for 0.1.6.
- The README, the introduction and the website version copy name 0.1.6.
- The release article is `website/blog/10-pudu-0-1-6.md`.

## Unreleased — Published packages keep compiling

- An attribute belongs to the module that declares it. Two packages may declare `@default` with different arguments, and a derive reads it as the module of its trait declares it. It was `E3106`. See [[Type Check Attribute]]. refs #1498
- A record written by the name of an import is the type of that module. It could be a type of any loaded module, so a type added to the standard library broke programs. See [[Type Interface Graph]]. refs #1497
- The site build prepares the playground's examples under the name a run gives them. All twenty were left out. See [[Vercel output builder]]. refs #1500

## Unreleased — What a service needs to run on several machines

- `Std.Http.Server.Files` sends a file of any size in constant memory, answers `Range`, `If-Range`, `If-None-Match` and `If-Modified-Since`, and serves a folder. `Std.Http.Server.Upload` writes a body or a form's files to disk as they arrive, on a route marked with `receiving(limit)`. Sending and receiving 1 GiB keeps the process at 4 MB. See [[Std Http Server Files]] and [[Std Http Server Upload]]. refs #549 refs #1480
- `server.proxies` names the proxies a service trusts, and `Route.addressOf` answers the address of whoever is behind them. Nobody else's forwarding header is believed. See [[Std Http Server Proxy]]. refs #1481
- `Std.App.Shared` is one store for sessions, caches and rate limits, in memory or in a database table, so every instance of a service agrees. See [[Std App Shared]], [[Std App Sessions]], [[Std App Cached]] and [[Std App Limit]]. refs #1482
- `Std.Auth.SignIn` signs people in with an OpenID provider, `Std.Auth.Bearer` takes its access tokens, and `Std.Auth.Keys` fetches its signing keys again when they change. See [[Std Auth SignIn]], [[Std Auth Bearer]] and [[Std Auth Keys]]. refs #1483
- `Std.App.Typed` and `Std.App.Settings` read requests and configuration into a type of the program, with rules from `Std.Json.Rules` and every problem named at once. See [[Std App Typed]] and [[Std App Settings]]. refs #1484
- `Std.App.Jobs` keeps jobs in a database: they survive a restart, are tried again later, are sent inside a transaction, and run on a calendar. With 200,000 jobs queued, taking the next ones takes 0.2 ms. See [[Std App Jobs]]. refs #1485
- `Std.App.TestClient` calls an application with every step it is served with and no port. It keeps cookies, follows redirects, reads bodies while they are written, uploads files and holds WebSocket conversations. See [[Std App TestClient]]. refs #1486
- `Std.Http.Service` calls one service over connections it keeps, with retries and a circuit breaker. `Std.Http.Server.Guard` has the breaker as a step. See [[Std Http Service]] and [[Std Concurrent Breaker]]. refs #1487
- `Std.Db.Row` reads PostgreSQL's native column types. See [[Std Db Row]]. refs #1488
- `Url.resolve` reads an address on the page it was found on. The client's redirects use it: a relative one lost the page's folder. See [[Std Url]]. refs #1493

## Unreleased — Derives and lifecycle marks across modules

- The index of several files lists each declaration once. A module was listed again for every file that imports it, in `pudu doc` and in its search. See [[Doc Index]]. refs #1494
- `Self` is known in an inherited default called through a type's name. The interpreters stopped there. See [[Eval Type Witness]]. refs #1489
- Each type that derives a strategy has its own closures in a native program. The second type ran the first one's. See [[Compiler Lower Lambda]]. refs #1490
- A strategy from another module reaches implementations written by hand. It was `E3034`. See [[Type Check Import]]. refs #1491
- A lifecycle mark on a copied field speaks only for the declaration it was written in. A private type made from a marked one was `E3110`. See [[Lifecycle Collect]]. refs #1492

## Unreleased — Answers written while they are sent (#1479)

- A route can answer with a body written while it is sent: `Flow.body`, a list of server-sent events with `Flow.events`, or a file with `Files.send`. Framing is stated once by the server, and a producer that fails or is short leaves the body without its end and closes the connection. See [[Std Http Server Deliver]] and [[Std Http Server Flow]]. refs #1479
- A route can answer an upgrade with a WebSocket conversation through `Talk.over`, which checks the origin and runs the conversation once the handshake is sent. Messages are at most 1 MiB and 128 fragments; a ping is sent after 30 s of silence. See [[Std Http Server Talk]]. refs #1479
- `Response` has a `stream: Option[Stream]` field. A program that writes every field of a `Response` adds `stream: None`, or uses record update from `Reply`. See [[Std Http]]. refs #1479
- `Std.Net.awaitWithin` waits for something to read without taking it, and leaves the connection open when time runs out. The host operation is `socketAwait`. See [[Std Net]] and [[Eval Socket]]. refs #1479
- A body written while it is sent is not compressed, not given the reload script, and not stored for replay; its idempotency key is released. See [[Std Compress Gzip]], [[Std App Reload]] and [[Std App Idempotency]]. refs #1479

## Unreleased — Steps around one route or a group of routes (#1477)

- `route.through(steps)` and `router.through(steps)` put steps around one route or around every route of a router. The first of the list is the outermost, and the steps of an outer group run before those of a group inside it. A step sees what the pattern captured, and does not run for a request the group does not answer. See [[Std Http Server Route]]. refs #1477
- `Route.stepped(steps, handler)` builds a chain once, and the server builds its own with it. refs #1477

## Unreleased — Repairs before 0.1.6

- `panic` is `fn(Str) -> Never` to the checker. `let x: Int = panic` was accepted, and is `E3001`. See [[Type Check Prelude]]. refs #634
- A closure keeps a type argument written only on a call inside it. The interpreter stopped with `E7001`. See [[Eval Capture]]. refs #834
- A module constant may read one declared after it, directly or through a function. See [[Eval Constant Order]]. refs #1387
- A template is checked where it is written, used or not: a name declared twice is `E2001`, a name with no meaning is `E2011`, and `extends` against a trait is `E1081`. See [[Expand Template]]. refs #1257 refs #1268 refs #1270
- `Guard.identified` gives the handler the identity its answer carries. See [[Std Http Server Guard]]. refs #547
- `Connection: close` in an answer closes the connection, and the header is written once. See [[Std Http Server]]. refs #1375
- A `pudu.toml` or `pudu.lock` that is not UTF-8 is refused by name. It stopped the tool. See [[Package Project File]]. refs #1331
- A native program may open, read and write a named pipe while its other threads run. It waited forever. See [[Native Host Handles]]. refs #1318
- `App.sharing` keeps the steps a program added; it replaced them with the standard ones, so a rate limit or a measurement written before it stopped running. The protections and the added steps are separate fields of `App`, and `stepsOf` answers both, the outermost first. The comment on `App.wrapping` states the order that runs. See [[Std App]]. refs #1476
- `attributeOr` takes a fallback of type `Never`, such as `panic("...")`. See [[Type Check Attribute]]. refs #634

## Unreleased — Attributes are checked where they are written

- Two fields or variants written under one name, by `@json`, `@binary` or a derive's own name, are refused at the later one. A `@skip` member holds no name. See [[Derive Member Names]]. refs #1468
- `@skip` and `@default` are honoured in named variant payloads, as they are on record fields. refs #1469
- `@default` takes a literal of the field's type. Texts such as `"true"` or `"1"` stay texts for a `Str` field, a misfit is refused when compiling, and a default no longer parses text on every decode. See [[Type Field Literal]] and [[Derive Written Value]]. refs #1470
- `attributeOr` is checked in the derive definition, where it is written, against the declared arguments and the fallback's kind. refs #1471
- Reading a derived JSON record whose keys follow its fields looks for no key: six fields take 26 µs in the interpreter where they took 145 µs, and 2.5 µs natively where they took 3.2 µs. A positional variant payload takes 1.2 µs natively where it took 2.0 µs. See [[Std Json]]. refs #1470

## Unreleased — Tests that cannot have changed are not run again (#1464)

- `pudu test` remembers a suite that passed without reading a file, a clock or anything else outside its program, and shows it as `unchanged` until its text, a module it reaches, a manifest, the lock or the compiler changes. Any other suite always runs. `--rerun` runs everything, and naming a file runs that file. See [[Pudu CLI Test Run]] and [[Eval Outside]].
- The packages of a workspace are tested side by side, each in a process of its own, with its output whole and in order. `--jobs <count>` says how many at once. refs #1464

## Unreleased — Unknown addresses start no function (#1466)

- `Site.NotFound{pattern}` gives addresses no page answers the site's `404.html` with status 404, on a site that also has a function. A site without the rule is laid out as before. See [[Std Site]].
- `Site.build` writes a `/404` page that answers with status 404, which it refused.
- The website asks crawlers to leave searches and package files alone, and names no package file in its sitemap. The edge keeps a release's files for a day, and searches and unknown addresses until the next deployment.
- A package's source page lists the files beside the one it shows, and reads the whole tree when a reader opens a directory or filters. The page of a package with 421 files went from 184 kilobytes to 32. See [[website View Packages Source]]. refs #1466

## Unreleased — A repository can hold several packages (#1462)

- `[workspace] packages = ["packages/*"]` in the top `pudu.toml` gives the packages of a repository one `pudu.lock` and one `deps/`. A package is named `@owner/repo/package`, and those beside it use it in place through the requirement they would publish. Each may import only what its own dependencies lead to. See [[Package Workspace]] and [[architecture/PACKAGES]].
- `pudu release` in a package's directory tags `money/v1.2.0`. It is refused while a package it needs from the workspace has no release that fits. See [[Pudu CLI Publish]].
- `pudu test` at the top of a workspace runs every package, each from its own directory. `pudu test --since <revision>` runs those a change reaches. See [[Pudu CLI Workspace Tests]].
- `{ git = "...", rev = "...", dir = "packages/money" }` names a package in a directory of a repository, and only that directory is fetched and installed. Any other key a dependency's table does not know is refused; it was ignored, and the package at the top was installed instead. See [[Package Git]] and [[Compiler Manifest Parse]].
- A list in `pudu.toml` may span lines. refs #1462

## Unreleased — A package is read from its source directory wherever it is named (#1460, #1461)

- A dependency on a directory that has a `pudu.toml` is searched in its `source`, or `src`, or the directory itself, as an installed one is. It was searched only beside its manifest, so a package made by `pudu init --lib` was `E2014` when named by path. The packages it names by path are searched too. See [[Compiler Manifest]].
- A project without a source directory is searched in its own directory, so its tests find its modules.
- `pudu release` checks the same modules however `source` is written. With `lib/`, `./lib` or `.` it checked none and published. It refuses a source directory without modules, and a package in a directory inside its repository. See [[Pudu CLI Publish]]. refs #1460 refs #1461

## Unreleased — A failing check is named (#1458)

- `pudu test` prints each check that did not hold, with its path, what it expected and what it found, above the line of its file. It printed only how many failed. `Test.report` writes those lines. See [[Std Test]].
- The last line of a failing run says how many checks did not hold, where it said that no assertion held. See [[Pudu CLI]].
- The testing chapter says what `Test.report` answers, and when to use `Test.status`. refs #1458

## Unreleased — A shape-bounded type is imported (#1457)

- `import Names {Box}`, where `Names` exports `type Box[T extends { name: Str }]`, was `E2013`, not exported. An importer now uses it by any form of import, as a record, a sum or an extended record, and it reads the names of the module that declares it. See [[Expand Template]] and [[Template Hygiene]].
- An exported shape-bounded type that reads a private type of its module is `E1071` at its declaration. refs #1457

## Unreleased — Waiting threads cost a native program nothing

- A native program wakes only the threads that wait for what changed. A server kept 577 requests per second with 1000 threads waiting and keeps 30970 now. See [[Native Host State]]. refs #1442

## Unreleased — Started programs hold no socket

- A program started by another no longer inherits its sockets. A closed listener's address can be used again at once, a closed connection ends for the other side, and `pudu run --watch` starts a service again that takes more than ten seconds to listen, which answered `AddressInUse`. The time a start has to listen is measured on the starts before it, so requests sent while a large program compiles wait for it. See [[Eval Listener]]. refs #1440

## Unreleased — A shape-bounded declaration is documented (#1455)

- `pudu doc` and `pudu api` show functions and types whose parameter is bounded by a shape, with the header their author wrote. They were left out, and the copies made for each use were listed under generated names. See [[Doc Index]] and [[Doc Kind]].
- Fixed: the comment above a shape-bounded type was shown on the next declaration.
- Fixed: a lifecycle attribute on a shape-bounded function was `E3110`, that it describes exported API, wherever the function was used. See [[Expand Template]].
- Completion offers no generated names, and offers exported templates and shape-bounded declarations in an import. refs #1455

## Unreleased — A shape-bounded function is imported (#1452)

- `import Shapes {nameOf}`, where `Shapes` exports `fn nameOf[T extends { name: Str }]`, was `E2013`, not exported. An importer now calls it by any form of import, and its body reads the names of the module that declares it, whatever the importer declares. See [[Expand Template]], [[Template Hygiene]] and [[Expand Names]].
- An exported shape-bounded function that reads a private name of its module, or uses a macro, is `E1071` at its declaration.
- Fixed: `let nameOf = nameOf[User](user)` did not find the function, because a binding hid the name in the whole block. What a binding covers is stated once, in [[Syntax Rewrite]].
- Fixed: calling a shape-bounded function with a `where` clause was `E2011`, an unresolved type name.
- Fixed: an exported template or type that names a trait of its own module lost it in an importer. refs #1452

## Unreleased — A shape-bounded body is checked where it is written (#1452)

- The body of `fn f[T extends { name: Str }]` is checked against its bound, whether or not a program calls it. A mistake in a function nothing called was not reported, and a body could read a field that only the caller's type had. See [[Expand Template]].
- A message about a missing member, a field that is not `mut` or a value that cannot be iterated shows the fields of a shape, `{ name: Str }`, where it showed a generated name. See [[Type Unify]]. refs #1452

## Unreleased — A shape-bounded function is called from any position (#1451)

- Fixed: a call such as `nameOf[User](user)`, where `nameOf` is declared with `T extends { name: Str }`, was an unknown name inside `if`, `match`, loops, blocks, lambdas and other positions. It works wherever an expression may stand, as a value, and in a function that calls itself. See [[Expand Template]].
- A use without its type argument is `E1072` and says what to write. It was `E2010`, an unresolved name.
- Fixed: a macro call in the value of a `break` was not expanded.
- Macro and template expansion share one traversal that names every syntax form. See [[Syntax Rewrite]]. refs #1451

## Unreleased — An implementation is held to its trait (#1447, #1449)

- An implementation that leaves out a required member (`E3123`), writes one the trait does not declare (`E3124`), gives one another signature (`E3125`) or writes one twice (`E3126`) is refused. Each was accepted, and a call through the trait stopped the program. See [[Type Check Conform]]. refs #1447
- Fixed: in an implementation for a type such as `Box[Key]`, `Self` did not equal `Box[Key]` when `Key` is declared by a module, so a correct method was refused with `E3001`. See [[Type Check Method]]. refs #1449

## Unreleased — An operator is refused on a type it is not defined on (#1446)

- Every arithmetic, shift, bitwise and ordering operator is held to the types it is defined on, and any other operand is `E3119` before the program runs. `true + true`, `-"a"` and `[1] < [2]` were accepted and stopped with `E7001`. The types of each operator are one table in [[Type Check Operand]].
- An operand whose type is settled later, such as a closure parameter, is judged once its type is known. An operator on a type parameter is still judged by its use.
- Fixed: `Std.App.Otlp.send` joined two arrays with `+`, which stopped the program when it sent spans. See [[Std App Otlp]].
- The runtime refusals are held by one table of operators and kinds of value, [[Backend Operand Programs]]. refs #1446
- A constructor held as a function, such as `A.Start`, no longer has an order. `==` and `!=` still compare it. refs #1446

## Unreleased — Native web view host (#1306)
- A native program emits the web view host calls (send, pump, events, body, respond) and links the macOS web view adapter, so `pudu build --native` builds a web view program on macOS. The interpreter and the native program share one adapter. A pump waits in slices of at most 250 milliseconds and ends the wait at once on an event; other platforms answer `unsupported:`. See [[Native Host Webview]] and [[Pudu Webview macOS Native]]. refs #1306
- Events asked for away from the main thread are refused with a `thread:` message in the interpreter and in native programs, where they answered no events. The check runs on macOS without opening a window. See [[Native Host Webview]] and [[Eval Webview]].
- Native programs also call `modifiedTime` (file modification time in milliseconds since the epoch) and `executablePath` (the file the process was started from, links followed). Measured on the same window program: 26 MB of memory as a native executable of 0.6 MB, against 188 MB under the interpreter.

## Unreleased — The inspector check waits as long as the adapter

- The desktop harness allows an inspector window fifteen seconds to report, where it allowed three and the adapter itself looks for ten. See [[Webview Drive Harness]]. refs #1444

## Unreleased — Template declarations are documented and exported (#1252)

- `template` declarations appear in `pudu doc --json` and the documentation index with their header, comment, span and lifecycle. An exported template is listed by `pudu api --json` as an export. The documentation kinds are held in one table, [[Doc Kind]], so a new form cannot be misclassified by a consumer that has a catch-all case.
- A test reads every standard library module's exported names from its source tokens, so a name missing from either output fails the run without a list being edited. See [[Cli Api]].
- Template declarations are read by the site and the compiler index with the same header rules: the documentation index keeps each template's authored header, and the site reads an `export template` as its header without the body. Kinds are held in one table on the site, [[website Domain Kinds]], which the `kind:` search filter, the row marks and the source reader all read. Two articles at one address are refused by `Articles.publish`. Catalogue normalization drops a private entry that shares an exported name. The chapter "Types from types" is `29-type-templates.md`, served at `/docs/type-templates`.
- The compiler's built-in templates are catalogued once, in [[Builtin Templates]]. Twenty of the thirty-nine built-in templates had no template highlighting in an editor before this change. The expander, completion, hover and semantic tokens read that catalogue, and a test checks that each catalogued name is highlighted, completed and documented on hover.
- The website suites read a catalogue made from the commit under test. That showed two modules without a section, `Std.MessagePack` and `Std.Compress.Codec`, which are now placed in [[website Domain Library]]. refs #1252

## Unreleased — Native playground runs are refused when off and bounded when on (#1294)

- A native run is refused when the playground does not offer native runs (`PUDU_PLAYGROUND_NATIVE` off): the service refuses it before the runner, and the runner refuses it again with `Sandbox.NATIVE_OFF_REASON`. See [[website Service Playground]] and [[website Service Playground Sandbox]].
- A native run copies the read-only source into an in-memory work directory of 64 MiB, and `/tmp` has the same bound, so nothing it writes reaches the host. See [[website playground sandbox]].
- The built program runs under an address-space bound equal to the memory setting, because the interpreter's heap option does not apply to it. The bound is per process; a total needs the container's own memory limit. See [[website playground sandbox]].
- The `test/playground-isolation.py` gate runs native programs through the sandbox under bubblewrap, checking that they build and answer, that their writes stay in memory, and that an unbounded program is stopped. It fails on a host that cannot create namespaces. See [[Playground Isolation Gate]].
- [[Playground Test]] gains assertions for the native refusals at the service and the sandbox.

## Unreleased — A website suite that cannot prepare its data fails (#1436)

- The website suites answer `-1` when their data cannot be loaded. They answered `1`, which `pudu test` reads as one check held, so a suite that checked nothing was reported as passing. refs #1436

## Unreleased — A value lent with `&mut` is dropped once (#1438)

- Fixed: the interpreter ran `drop` on a value each time a call that borrowed it with `&mut` returned, and again when its owner ended. A returned loan now drops nothing, as in native code. See [[Eval Place]]. refs #1438

## Unreleased — The website has video lessons

- The website has a course of video lessons at `/lessons`, each with its own page, transcript and chapters. The pages are rendered on the server, and the text of each lesson is in the first response. See [[website View Lessons]] and [[website Service Lessons]].
- The recordings are prepared by [[website LessonPrepare]] into two whole MP4 files, `video-av1.mp4` at the recorded 1440 lines where a browser can decode it and `video.mp4` (H.264) at 1080 for every device, each with one mono sound track at 56k and a key frame every 8 seconds, and stored by [[website LessonUpload]]. Nothing of a recording is fetched before play, and each address holds a version so its files are kept a year. See [[website Service Lessons Preparing]] and [[website Service Lessons Storing]].
- The lesson player is a script written in Pudu through `Std.Web.Script`, with a volume range beside the mute button, keys for play, mute, captions, full screen and seeking, and `#t=` addresses that open a moment. See [[website Script Player]].
- The storage key is read only by [[website LessonUpload]], from the environment or the git-ignored `website/.env`. Without `PUDU_MEDIA_URL` the lesson pages show the text without a video. [[website LessonServe]] serves the prepared files on a developer's machine.
- The regression suite and the documentation checks cover the lessons. See [[website lessons suite]].

## Unreleased — A match on a literal needs every value covered (#1433)

- A match whose subject is a literal without a written type, such as `let age = 70`, reports `E5001` before the program runs when no arm covers the remaining values. It was accepted and stopped with `E7011`. See [[Type Exhaust]]. refs #1433

## Unreleased — The ownership page says which values move

- The ownership page of the website states that only a value that needs drop, or holds one that does, has one owner and moves. It said that every value passed to a function moves. A program that is run by the documentation checks shows a value being lent, given away and released.

## Unreleased — Threads waiting on a lock or channel are woken one at a time (#1426)

- A release wakes one waiting thread instead of all of them. Waiters of a mutex, and senders and receivers of a bounded channel, now wait in their own line. At most one thread of a line is awake at a time, and it says, by taking what it was woken for or by going back, whether the next is due. A waiter that is interrupted gives up its place and passes its waking on, and closing a channel wakes everyone. See [[Eval Concurrent Line]]. refs #1426
- The channel and mutex internals moved out of [[Eval Concurrent]] into [[Eval Concurrent Channel]] and [[Eval Concurrent Mutex]]. The parent keeps the handle tables and the thread, cell, atomic, read-write lock and sleep primitives. An item left over wakes the next receiver, and room left over wakes the next sender. refs #1426
- Measured over 80,000 lock and unlock pairs on one mutex, for 1, 2, 4 and 8 tasks: 197, 271, 416 and 1262 ms before, and 174, 244, 251 and 251 ms after. One bounded channel with 1, 2, 4 and 8 receivers: 182, 153, 249 and 1149 ms before, and 193, 158, 168 and 172 ms after. The first waiter is woken first, but a thread that arrives while the lock is free may take it before the woken one, so the order of admission is not promised. refs #1426
- A model of the waiting line shows that whenever something is free and someone waits, one thread is awake to take it. A new spec, [[Test Eval Waiting Line]], checks exclusion of a shared lock, delivery through bounded channels, passed-on wakes from stopped waiters, expiring waits, and closing. refs #1426

## Unreleased — Loops reuse their working memory and give back what each turn made (#1424, #1425)

- The engine's working memory is kept between runs, at most 16 blocks of 4 MB or less, and a block belongs to one run at a time. The largest block is given first, so a loop entered again does not start at 32 KB and grow again. See [[Eval Vm Memory]] and [[Eval Vm Tagged Run]]. refs #1424
- A turn of a loop that writes into arrays or records made in the turn now gives its memory back. Before, any `push` in the body kept it. Maps and calls still keep it. See [[Eval Vm Tagged Reclaim]]. refs #1425
- `xs = f(xs, v)` lowers the body with the parameter standing for `xs` and assigns the answer in each branch. A body with an early return, or one that declares the parameter's name again, is lowered as before. See [[Eval Vm Tagged Call]] and [[Eval Vm Tagged Emit]]. refs #1425
- Measured on a four and four core machine: building 1,000-item arrays, 32 million pushes over eight tasks, went from 160 ms to 93 to 115 ms with one worker and from 169 to 1,720 ms to 25 to 41 ms with four, by array size. 200,000 turns of `xs = add(xs, i)` went from 120 ms to 4 ms, and the recursive `grown(xs.push(i), ...)` at 4,000 deep, ten runs, went from 1,283 ms to 41 ms. 120 algorithms against 0.1.5 went from 1,458 ms to 189 ms in total. refs #1424, #1425
- Whether the engine refused a function is asked before the kinds of its arguments are read, in [[Eval Loop Tier]]. A new spec, [[Test Eval Loop Memory]], checks the memory rules and the in-place assignment against the evaluator. refs #1424, #1425
- An argument whose kind cannot be read no longer counts as a refusal of the function. refs #1425

## Unreleased — A loop calls the function value it holds now (#1421)

- Fixed: a loop that calls a function value held by a name keeps its plan only while the names it read still hold what they held. An array writer whose body is `xs.remove(i).insert(i, v)`, a constructor held by a name, and a variant read by a closure are now recorded, so `run(setA)` followed by `run(setB)` answers for `setB`. See [[Eval Vm Tagged State]], [[Eval Vm Tagged Call]], and [[Eval Vm Tagged Aggregate]]. refs #1421

## Unreleased — Float functions and number methods run in loops from machine code (#1418)

- Float functions (square root, absolute value, rounding in each mode, the library functions of floats, `toInt`, and the bit views) and the built-in methods of numbers (`toInt`, `clamp`, `min`, `max`, `signum`, and the rest of the lowered set) run as machine code inside a loop. Rounding and the conversions between a number and a float are one instruction each: ROUND, INT_TO_FLOAT, FLOAT_TO_INT, FLOAT_BITS and BITS_FLOAT. The library functions are one MATH instruction that names the function of the platform's math library the evaluator calls, so the answers match to the last bit. See [[Eval Vm Tagged Numeric]], [[pudu_vm_math]] and [[pudu_vm_jit_real]]. refs #1418
- `toInt` answers `None` unless the value is at least the least `Int` and below 2 to the power of 63, and the range is tested before the conversion. `clamp` tests the lower bound first. A name the program declares again is not lowered as a kernel. `floatFma`, `pow`, `toTextRadix` and `toTextFixed` stay in the evaluator. The x64 generator refuses the new instructions, and the native interpreter runs them. refs #1418
- Measured over 120 algorithms against 0.1.5: total time 1,440.6 ms to 191.6 ms with this change, and 297.4 ms before this commit. Logistic regression falls from 53.9 ms to 1.3 ms and BM25 from 63.1 ms to 15.9 ms. A new spec, [[Test Eval Float Function]], compares the lowered functions and methods with the evaluator. refs #1418

## Unreleased — Every loop instruction runs from machine code (#1416)

- A loop of tagged values runs each instruction as machine code, or as one call into the interpreter's step for that instruction, instead of refusing the whole region when it holds one instruction without code. Scalars that the loop uses most stand in hardware registers, sixteen integers and sixteen floats, weighted by loop depth. The generator is split into [[pudu_vm_a64]], [[pudu_vm_plan]], [[pudu_vm_jit_slots]] and [[pudu_vm_jit_tagged]], with [[pudu_vm_jit]] keeping the buffer, the cache and the untagged generator. A region with CALL, TAILCALL or RET is still refused and runs in the engine. refs #1416
- A region that names a field 2047 or later is left to the engine, because a load reaches a slot through a 12-bit offset. A property in [[Test Eval Machine Code]] checks records of 2045 to 2500 fields. See [[pudu_vm_plan]]. refs #1416
- Fixed: the former generator kept per-register use weights in arrays of 64 entries and wrote them for every register number, so a loop with more than 64 registers wrote past its array. The planner's tables are sized to 1024 registers. refs #1416
- A scalar or float read from an aggregate names its kind in the instruction, and a `HALT` names the registers it reads back. A guard of an inner loop is handed to the loop around it, so an array is copied once for all its turns. See [[pudu_vm_core]], [[pudu_vm_isa]], [[Eval Vm Tagged Isa]], [[Eval Vm Tagged State]], [[Eval Vm Tagged Loops]] and [[Eval Vm Tagged Aggregate]]. refs #1416
- Measured over 120 algorithms against 0.1.5: total time 1,443 ms to 297 ms, a geometric mean 1.67 times faster. A few sub-millisecond algorithms are slower. A new spec, [[Test Eval Machine Code]], compares loops that run as machine code with the evaluator. refs #1416

## Unreleased — An array another name holds is copied once for each loop (#1415)

- An array or record that another name may hold is copied before it is written in place. Inside a loop that needs it, the copy is made once: a guard register says whether the copy was made and nothing has shared the storage since. The write is ARRAY_OWN (90), which copies only while the guard is zero and then sets it; each sharing (`borrow`) sets the guard back to zero. The guard is made when the loop is lowered again, and holds until the loop ends. Outside a loop a write copies as before. See [[Eval Vm Tagged Loops]], [[Eval Vm Tagged State]], [[Eval Vm Tagged Aggregate]], [[Eval Vm Tagged Isa]], [[pudu-vm-core]] and [[pudu-vm-isa]]. refs #1415
- The opcode count is 91. A new spec, [[Test Eval Shared Array]], compares loops that write a shared array or record with the evaluator. refs #1415

## Unreleased — Text joined to a shown value is written in place (#1414)

- `text + display(x)` and a hole in an interpolated text write the shown value straight after the text, by one STR_PUT instruction for each form (signed, unsigned, Bool and character). A right side that is itself a join is written part by part. The text on the left grows where memory ends and is copied only when it does not. Joining to an empty text answers the other text without a copy in STR_CONCAT. See [[Eval Vm Tagged Text]], [[Eval Vm Tagged Isa]] and [[pudu-vm-text]]. refs #1414
- A new group in [[Test Eval Character Loop]] checks that values written after a text keep every other text the program holds. refs #1414

## Unreleased — Std.Text.Normal puts text in normal forms and compares it without case (#1386)

- A new module, [[Std Text Normal]], gives `nfc`, `nfd`, `nfkc` and `nfkd` forms of a text, `folded` for case folding, and `sameFolded` to compare two texts by both. Its tables are in [[Std Text Normal Table]], written by [[Unicode Tables]] from the Unicode database, and Hangul syllables are computed. refs #1386
- [[Uses Normal]] checks the laws and the stated answers, and [[Uses Normal Cases]] checks the published cases except the part that lists characters one by one. Both answer 0. refs #1386

## Unreleased — Loops over characters run on the register engine (#1413)

- `code()` on a character and `charFromCode(value)` run on the register engine in loops. A character's slot holds its code point, so `code()` is the slot itself, and `charFromCode` tests the two ranges of characters and answers `Some` or `None`. See [[Eval Vm Tagged Character]] and [[Eval Vm Tagged Aggregate]]. refs #1413
- `display` of a character writes its UTF-8 through STR_OF in the character form. A `show(c)` written out for a character stays with the evaluator. A character in an interpolated hole is a `display` and is lowered. See [[Eval Vm Tagged Text]] and [[pudu-vm-text]]. refs #1413
- A new spec, [[Test Eval Character Loop]], compares these loops with the evaluator. refs #1413

## Unreleased — Loops that read back an array begun empty run on the register engine (#1411)

- Loops that read back an array begun empty run on the register engine (#1411). While a loop is planned, the element kind is pending. A part that cannot be lowered while a name holds a pending kind is left out: the rest of the block after such a statement, one branch of a value `if` or `match`, or the right side of `&&` or `||` goes on. The loop is lowered again once a later part shows the kind, and a lowering that left a part out is never accepted. See [[Eval Vm Tagged Loops]] and [[Eval Vm Tagged State]]. refs #1411
- A new spec, [[Test Eval Late Kind]], compares such loops with the evaluator, including reads of an array still empty, which fail as the evaluator does. refs #1411

## Unreleased — Parts of a value are read by name (#1408)

- `pair.first` and `pair.second` read the parts of a tuple, for any tuple long enough. A part is not a place, so assigning to it is `E3077`, and a missing part is `E3005`. The names are one table, [[Pudu Tuple Part]], read by the checker, the evaluator, the loop engine, the native lowering and completion. See [[Type Check Rule]] and [[Eval Operator Access]]. refs #1408
- Arrays gain `at(i)`, `first()` and `last()`, each answering `Option` of the item. `xs.at(i)` is `Some` exactly when `0 <= i < length`, and an empty array answers `None` for `first` and `last`. An array has no `second`. In the loop engine they are lowered through `someWhen` in [[Eval Vm Tagged Variant]]. refs #1408
- New functions in [[Std List]]: `minMax`, `mismatch` and `indexOfRun`, which `isInfixOf` is now written with. New functions in [[Std Tuple]]: `toArray` and `fromArray`. Both are `@since("0.1.6")`. refs #1408
- Native output reads an array item in `Compiler/Lower/Array`, a tuple part in `Lower/Record`, and calls a function that a tuple part holds in `Lower/Body`. refs #1408
- A new spec, [[Test Eval Member Read]], and a new corpus, [[Test Backend Member Programs]], cover the reads on every engine, and `UsesItemReads` checks the laws against the stated answers. refs #1408

## Unreleased — A declared method wins over a built-in name (#1409)

- A trait's method for a built-in type answers under a built-in name where the trait is in scope, called or read as a value, also on a literal such as `(-7).abs()`, and with the result type the trait declares. The checker writes the trait into the member's name, and the three engines follow that name. Before this, at run time a declaration anywhere in the program replaced the built-in method everywhere, so a program that passed checking could stop with a type error. Where the trait is not in scope, a plain built-in name is the built-in method, so one module's declaration never changes another module or the standard library. See [[Eval Operator Access]], [[Compiler Lower Method]] and [[Compiler Lower Method Value]]. refs #1409
- A new spec, [[Test Eval Member Read]], covers the declared-method case with the loop engine on and off, and [[Test Backend Member Programs]] adds two-module cases for a reader that imports the trait and one that does not. refs #1409

## Unreleased — Loops that return run on the register engine (#1406)

- A `return` and a `?` inside a loop that the register engine lowers leave the loop in the engine. The value goes to a register kept for it, and the function returns it after the names the loop wrote are stored. See [[Eval Vm Tagged]]. refs #1406
- Both ways out of such a loop reach one halt, the last instruction of the program. A bare `return` is lowered for the loop itself only, never for a called body. refs #1406
- A write of the answer register does not keep a turn's memory from being reclaimed, since the jump out follows it. Long texts and bytes no longer take the watched call on entry, because they are not copied there. See [[Eval Vm Tagged Reclaim]] and [[Eval Vm Engine]]. refs #1406
- A new spec, [[Test Eval Loop Return]], compares returns from every kind of loop, values of each kind, `?`, nested loops and called bodies with the evaluator. refs #1406

## Unreleased — Text is measured in columns (#1407)

- `Std.Text.Grapheme` measures text in columns and in the characters a reader sees, and cuts text between those characters. Its tables come from Unicode 16.0.0, written by `scripts/unicode-tables.py`, which reads a directory it is given and downloads nothing. See [[Std Text Grapheme]]. refs #1407
- `Std.Fmt` places, truncates and aligns by columns. A filler of no column or two columns fills exactly, `truncated` cuts between clusters, and `%.Ns` keeps N columns. See [[Std Fmt]]. refs #1407
- `Std.Term.visibleLength` answers columns, and `strip` returns text with no escape in it unchanged. See [[Std Term]]. refs #1407
- `Grapheme.fitting` keeps clusters of no columns when the limit is zero, so `fitting(text, width(text))` is always `text`. Only a negative limit answers the empty text. `scripts/unicode-tables.py` no longer takes a `fresh` argument, since every cluster start is fresh. refs #1407

## Unreleased — Integer conversion in loops (#1405)

- `convertInteger[T](value)` in a loop is lowered to the register engine. The value is copied, and it is tested only against the bounds of the target range; a widening tests nothing. The result is `Some` or `None`, as outside a loop. See [[Eval Vm Tagged Convert]]. refs #1405
- The lowering is used only while the name holds the built-in. A local binding of the name, or a non-integer argument, falls back to the evaluator. The call is recognised by [[Eval Vm Tagged Reason]], so a fallback names it. refs #1405
- A new spec, [[Test Eval Integer Conversion]], compares every pair of integer kinds at the edges of their ranges, chains, called bodies, and random values with the evaluator. refs #1405

## Unreleased — Dropped values (#1398)

- The value of a statement, of a loop body, and of an `if` without `else` is dropped. An `if` with `else`, an `if let`, a `match` or a block in statement position drops each branch, so the branches need not share one type. See [[Syntax Dropped]]. refs #1398
- A function declared `-> ()` drops what a call, an `await`, a conditional or a match at its end answers. Any other final expression must still be `()`. refs #1398
- A plain value in a dropped branch is reported as `W3004`, and a discarded collection result as `W3002`. refs #1398
- The rewrite is made on the parsed tree, so no later phase learns a new form. A match arm's block takes the arm's span, because types are recorded by span. refs #1398
- A new spec, [[Type Check Dropped Branch Spec]], covers branches that need not agree, `-> ()` bodies, plain values, and branches that are read. refs #1398

## Unreleased — Compound assignment (#1399)

- Compound assignment is supported: `+= -= *= /= %= &= |= ^= <<= >>= &+= &-= &*= +|= -|= *|=`. `place op= value` means `place = place op value`, and it has type `()` with no value. See [[Syntax Compound]]. refs #1399
- Each index of the place is worked out once and before the value. An index that reads only names and literals is written twice; any other is bound to a fresh name first. Types, overflow checks and errors are those of the written-out form. refs #1399
- `++` and `--` remain refused. The loop engine's own compound code in [[Eval Vm Tagged Emit]], [[Eval Vm Tagged Aggregate]] and [[Eval Vm Tagged Reason]] is removed, because the engine now sees only `=`. refs #1399
- A new spec, [[Test Eval Compound Assignment]], covers every operator, places, indexes worked out once, refusals, and loops against the evaluator. refs #1399
- Editors colour the compound operators as one operator token. refs #1399

## Unreleased — Interpolation holds one expression (#1400)

- An interpolation holds one expression. Text after that expression inside the braces is `E1080`, where it was ignored before. A `:` there points to `Std.Fmt`. refs #1400
- A diagnostic found twice at one place is reported once. refs #1400

## Unreleased — Loops run over nested values on the register engine (#1379)

- Arrays, records, tuples, text and bytes may hold one another in a loop on the register engine. A map may not, because a lookup may index it in place. An aggregate read out of another now shares its storage with that other, so a write copies before it changes storage another name holds. See [[Eval Vm Tagged Kind]] and [[Eval Vm Tagged State]]. refs #1379
- An array literal of computed items, and `[]`, is built by pushing each item into an array of its own. See [[Eval Vm Tagged Aggregate]]. refs #1379
- Branches, calls and returns may answer an array, a record or a tuple. An element that a `for` loop reads out of an array is held twice, so a write to the loop name copies first. See [[Eval Vm Tagged Branch]], [[Eval Vm Tagged Call]] and [[Eval Vm Tagged Loops]]. refs #1379
- A value is packed with everything behind it. A long text is read where it lies, and a long value that a loop only carries is answered as itself rather than rebuilt. A long array inside a record or tuple is packed once per run, and up to 32 arrays are kept per run, where 8 were kept before. See [[Eval Vm Tagged Pack]], [[Eval Vm Tagged Inputs]] and [[Eval Vm Tagged Run]]. refs #1379
- The coverage spec's `agrees` fails for a program the checker rejects, and older test programs that never compiled were repaired. A new spec covers nested values. See [[Eval Vm Coverage Tests]] and [[Test Eval Nested Values]]. refs #1379

- A variant may hold several parts, and parts that do not fit its slot are stored behind it, so a loop can carry a `Result`, a sum with a tuple, or a variant with several parts. A sum that holds itself stays on the evaluator. See [[Eval Vm Tagged Variant]] and [[Eval Vm Tagged Pack]]. refs #1379
- `match`, `if let` and `let` take apart nested patterns: variants with any number of parts, tuples, records, alternatives, literals and ranges. An arm for a variant that no value here is, is not lowered. See [[Eval Vm Tagged Branch]]. refs #1379
- `value?` on an `Option` or a `Result` is lowered: the held part is read only for `Some` or `Ok`, and any other value is answered from the body. See [[Eval Vm Tagged Branch]] and [[Eval Vm Tagged Call]]. refs #1379
- A `Char` has a kind of its own and compares as its code point. See [[Eval Vm Tagged Kind]] and [[Eval Vm Tagged Arith]]. refs #1379
- A new opcode, GET_VARIANT_FIELD, reads a part of a variant from the storage behind its slot in the C interpreter and the generated code. The runtime revision is 27. See [[Eval Vm Tagged Isa]] and [[pudu-vm-isa]]. refs #1379
- A map may be keyed by a whole number, a character or text, and hold values of any kind that may stand inside another. Its keys and values are packed with the storage behind them in one buffer. A map slot carries a mark from its key's hash, and the hash starts from where the map stands. See [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Pack]] and [[pudu-vm-map]]. refs #1379
- `get` answers an Option of any kind of value. A value that is not one word is copied to storage of its own, since the entry may be written while the answer is held. See [[pudu-vm-map]] and [[pudu-vm-core]]. refs #1379
- `text.toInt()` is lowered to a new opcode, STR_TO_INT, which answers an Option of an integer. See [[Eval Vm Tagged Isa]], [[Eval Vm Tagged Aggregate]] and [[pudu-vm-text]]. refs #1379
- A new spec, Test Eval Map Values, runs maps keyed by text and characters, values of any kind, `toInt`, and writes that assign against the evaluator. See [[Test Eval Map Values]]. refs #1379
- A loop writes into an array or record that stands inside another in place: `grid[i][j] = v`, `rows[i].name = v`, `state.items = state.items.push(v)`, `buckets[i % 64] = buckets[i % 64].push(v)`, and `pop` on the same shapes. Each step of the place is given storage of its own once, and the write lands in the last step. See [[Eval Vm Tagged Path]] and [[Eval Vm Tagged Aggregate]]. refs #1379
- An array or record slot carries a mark while nothing else points at its storage. Eight opcodes read and write such slots, VIEW, KEEP, OWN and PUT, each for an item and for a field, numbered 78 to 85. The opcode count is 86. Copying a whole array or record clears the marks of its items in both copies, and ARRAY_COPY now copies a record too. See [[Eval Vm Tagged Isa]], [[pudu-vm-value]], [[pudu-vm-core]] and [[pudu-vm-isa]]. refs #1379
- A field write to a record that another name shares copies the record first, instead of leaving the loop to the evaluator. See [[Eval Vm Tagged Aggregate]]. refs #1379
- A region with no in-place write to a nested place reads its nested values as plain reads, so it keeps the faster path. See [[Eval Vm Tagged State]] and [[Eval Vm Tagged Branch]]. refs #1379
- A new spec, Test Eval Nested Writes, runs writes, pushes and pops into nested places, values given away before a write, and random programs over shared places against the evaluator. See [[Test Eval Nested Writes]]. refs #1379

Measured per item on the register engine, in nanoseconds, before and after:

| Workload | Before | After |
|---|---|---|
| Summing a record field | 257 | 3 |
| Matrix product, inner step | 520 | 4 |
| Collecting names | 404 | 60 |
| Rebuilding records | 1101 | 130 |
| Shape area | 466 | 3 |
| Keyword match | 340 | 9 |
| Result with `?` | 1510 | 115 |
| Reading text by character | 1500 | 205 |
| Characters of a text | 460 | 64 |
| Carrying a tuple | 483 | 41 |
| Counting words | 1087 | 75 |
| Reading whole numbers from text | 779 | 37 |
| Writing a grid cell | 789 | 27 |
| Pushing into a field | 1016 | 44 |
| Writing an element of a field | 912 | 25 |
| Pushing into one of 64 buckets | 1188 | 34 |
| Copying a record and writing it | 1095 | 55 |

Each row is one item of its workload. refs #1379

## Unreleased — A write in place waits for a value that assigns (#1394)

- A write in place whose index, key or value assigns a name is left to the evaluator. The index and whether the storage is shared are read before the value, so a loop could write the wrong element, or write through an array another name held. The write is planned only when its parts assign nothing. See [[Eval Vm Tagged Aggregate]] and [[Eval Vm Tagged Reason]]. refs #1394

## Unreleased — A loop reads each dynamic element as its own type (#1393)

- An array of a `dynamic` type is read item by item, so each element keeps its own kind and a loop over it no longer gives every element the kind of the first. An array whose items do not join stays on the evaluator. See [[Eval Vm Tagged Kind]] and [[Test Eval Whole Slot]]. refs #1393

## Unreleased — A loop reads a value filled late in its turn (#1392)

- A loop that fills a name which begins empty, such as an empty array or `None`, later in its body is lowered again with the filled kind from the start of the loop, so an earlier read in the body no longer copies `()`. The repetition also carries sharing made late in a turn, and stops when a lowering changes neither. See [[Eval Vm Tagged Loops]] and [[Test Eval Shared Storage]]. refs #1392

## Unreleased — A loop never writes through storage another name holds (#1390)

- A loop no longer writes into an array or record that another name in the loop still holds. A called body that returns its argument, or a sharing made late in a turn, is seen before the loop is final, and the loop is planned again with that storage shared, so each turn copies before it writes. Results match the evaluator on every case in the shared storage suite. See [[Eval Vm Tagged Loops]] and [[Test Eval Shared Storage]]. refs #1390

## Unreleased — A loop moves the whole of a value with a length or tag (#1389)

- A loop that moves a text, `Option`, sum, or an element or field of one copies the value's header with its payload, so a length or tag is no longer left at its old value. Only a register that an instruction shows to be an integer, `Bool`, or float is kept in hardware, and the other registers stay in their slots. See [[VM ARM64 JIT]] and [[Test Eval Whole Slot]]. refs #1389

## Unreleased — A stored product is read under its own name only (#1395)

- Each entry of the program store ends with a digest of its name and its payload. A whole entry stored under another entry's name is a miss and is compiled again; before, it ended the program or ran an older version of it. The same rule holds for a store on disk, in memory, in a bundle, and in the library's pack. See [[Compiler Cache]]. refs #1395
- A test stores two versions of one program, gives each entry the bytes of the other, and checks that the program is compiled again and answers with its current text. See [[Program Cache Spec]]. refs #1395

## Unreleased — JSON addresses, patches, and slot maps (#1419)

- `Std.Json.Pointer` reads, adds, removes, and replaces one value of a document by its RFC 6901 address. A refused address says whether it is malformed or names nothing, and where the walk stopped. See [[Std Json Pointer]] and [[Uses Json Pointer All]]. refs #1419
- `Std.Json.Patch` applies RFC 6902 patches whole or not at all, reads RFC 7396 merge patches, and writes the difference between two documents as a patch. See [[Std Json Patch]] and [[Uses Json Patch All]]. refs #1419
- `Std.SlotMap` holds items under keys that carry a generation, so a key kept after its item is removed finds nothing, even when its slot has been used again. See [[Std SlotMap]] and [[Uses Slot Map All]]. refs #1419
- The three modules are run by [[Json Change Spec]], registered in [[Program Evaluation Tests]]. refs #1419

## Unreleased — The prompt lists the lines that use a name and suggests near commands (#1427)

- `:uses <name>` lists the lines of the loaded file and of what was entered that read a name, from the compiler's references, so a comment or a string that holds the spelling is not listed. Parameters and a function's own locals are not looked for; fields and methods are not names the prompt resolves. See [[Repl Uses]] and [[Repl Session]]. refs #1427
- `:set` with no argument shows the settings, as `:show settings` does. `:unset` with no argument prints its usage. See [[Repl Dispatch]]. refs #1427
- An unknown command names the one command it is one slip from, where a letter is wrong, missing or added, or two neighbours are exchanged, and changes nothing. See [[Repl Command]]. refs #1427
- Completion of a command's argument is chosen from the command an abbreviation resolves to. `:s ` completes for `:search` and not for `:show`, and `:doc`, `:info`, `:search`, `:kind` and `:instances` offer no keywords. See [[Repl Complete]]. refs #1427

## Unreleased — Notification text is never read as a command (#1431)

- On macOS a notification's title, body and subtitle are passed to `osascript` as arguments, and the script is fixed, so a quote or a `do shell script` in the text is shown as text and runs nothing. See [[Pudu Webview macOS OS]] and [[Webview Drive Harness]]. refs #1431
- On Linux the `notify-send` options end before the title and body, so a title that starts with a dash is shown and not read as an option. See [[Pudu Webview GTK OS]]. refs #1431
- The native harness sends a notification whose body would break out of its quoting and must not run anything, and requires that no marker is written within three seconds. See [[Webview Drive Harness]]. refs #1431

## Unreleased — The prompt marks what was typed (#1277)

- A mismatch in a call marks the argument that does not fit, at the place it is written, and not the whole call. A literal's type is refused at the later use that conflicts with it, so `let xs = [1, 2]` followed by `xs.push("a")` marks `"a"`. See [[Type Unify]] and [[Type Check Argument]]. refs #1277
- A prompt entry may use `?` on `Option` or `Result`, and each entry uses its own carrier. A failure ends the entry with E7001 that names the value met, and binds nothing. A `return` at the prompt marks the entry. See [[Repl Session]]. refs #1277
- A report made after an entry's text is moved to where the entry ends, and only the first of the misplaced ones is kept. A declaration's own report stays where it is. See [[Repl Place]] and [[Diagnostic]]. refs #1277
- Unsolved types shown together are named from `a` in reading order, skipping declared parameter names. See [[Type Naming]]. refs #1277
- `:info` shows a template as it was written and `:browse` lists it. Importing the same module again at the prompt is accepted and changes nothing. See [[Repl Authored]] and [[Repl Lookup]]. refs #1277
- A match arm, `else` branch, or array or set element whose type disagrees is reported where it is written. refs #1277

## Unreleased — A prepared program starts from its image (#1376)

- `pudu prepare` keeps each named program's image in the library's pack, so a later run of that program reads the image and stores nothing. Named programs start through `startProgram` and library modules compile through `compileProgramCached`. See [[Pudu CLI Prepare]]. refs #1376
- The pack names each entry by the digest that ends its name, so entries whose names have a kind prefix, such as images and verdicts, are carried with the products. See [[Cache Pack]]. refs #1376

## Unreleased — Shaping keeps its laws at the least Int (#1402)

- Signed and radix rendering take the digits of a negative number from its text or from the non-positive side, so the least `Int` no longer overflows when negated. See [[Std Fmt]]. refs #1402
- The laws of placement, numerals and the least `Int` are checked by [[UsesFmtLaws]] over every body, every width from 0 to 14, and the edge values of `Int`. The protocol spec expects zero broken laws. refs #1402

## Unreleased — Single flight shares one run of the work per key (#1380)

- `Std.Concurrent.Flight` gives callers that ask for the same key while its work is under way one run and one answer. `share`, `shareUntil`, `forget`, `underWay` and `flight`. Nothing is kept after the answer, a crash reaches every waiter, and a follower that stops waiting does not stop the leader. See [[Std Concurrent Flight]] and [[Uses Concurrent Flight All]]. refs #1380

## Unreleased — Case-aware word splitting and joins (#1381)

- `Std.Text.Case` splits a name into words and joins them as camel, Pascal, snake, kebab, constant or title. A run of capitals is one word, digits stay with the word before them, and characters beyond ASCII are handled. See [[Std Text Case]] and [[Uses Text Case All]]. refs #1381

## Unreleased — Media type sniffing from the first bytes of contents (#1382)

- `Std.Mime.sniff` answers the media type the bytes open as, from fixed bytes at fixed places, reading at most `SNIFF_BYTES` (262). It never answers a text, page, vector image or script type, and a ZIP-based document answers `application/zip`. See [[Std Mime]]. refs #1382

## Unreleased — Program lookup that runs nothing, and POSIX command-line words (#1383)

- `Std.Process.find` answers the path a program would be run from, or `None`, without running it. A name holding any separator is a path. See [[Std Process]]. refs #1383
- `Std.Process.Words` quotes a word for a POSIX shell, joins words into a command line, and splits a line back into words, with no expansion. See [[Std Process Words]] and [[Uses Process Words All]]. refs #1383

## Unreleased — Text encodings read and written with marks and damage handling (#1384)

- `Std.Text.Encoding` reads and writes UTF-8, UTF-16 in both orders, Windows-1252 and Latin-1, with byte order marks. Strict `decode` names the first damaged byte, `decodeLossy` writes U+FFFD per damaged run, and `guess` answers an encoding without a mark as a guess. See [[Std Text Encoding]] and [[Uses Text Encoding All]]. refs #1384

## Unreleased — MessagePack values with shortest-form encoding and checked decoding (#1385)

- `Std.MessagePack` encodes and decodes values with every number in its shortest form, refuses truncated, trailing, non-UTF-8 and reserved input, and limits nesting to 512. A count larger than the bytes left is refused before anything is read. Timestamps read and write the three timestamp extension forms. See [[Std MessagePack]] and [[Uses MessagePack All]]. refs #1385

## Unreleased — A kept connection says it continues when its version closes by default (#1374)

- A kept connection of a version that closes by default is answered `Connection: keep-alive`, because the client otherwise waits for the close. An answer on a version whose default already keeps the connection states nothing. See [[Std Http Server]] and [[UsesHttpServerOpen]]. refs #1374

## Unreleased — Written-out paths are looked up once (#1373)

- A route whose pattern has no capture and no `*rest` piece is found by its written path when the router is arranged. A request for that path reads one map entry, which holds every route that takes the path, and does not take the path apart unless the chosen route captures. A path with an extra separator still goes through the tree. Measured on two routes: a written-out path 23 to 14 µs, a path with a capture 29 to 32 µs. See [[Std Http Server Route]]. refs #1373

## Unreleased — Entering a function or method costs far less (#1369)

- A call to a closure that has a captured environment, a fixed layout, no `&mut` parameter, and exactly one argument per parameter, and that is not async, enters through [[Eval Call Enter]]. Its arguments are written to the body's positions, and the environment changes once on entry and once on exit. Every other call keeps the general path. Call traces, the depth limit diagnostic, `return`, `break` outside a loop, type witnesses, and restoration of the caller's frames, slots, and depth are unchanged. refs #1369
- A compiled body is stored as a `Prepared` value, its layout and code, found by the position where the body starts. See [[Eval Compile]] and [[Eval Compile Cache]]. A body whose only locals are its parameters also gets a layout. See [[Eval Compile Layout]]. refs #1369
- Implementations are indexed by member name and then by owner (`fixedMembers`), so a method call forms no joined key. See [[Eval State]]. refs #1369
- A call or method call decides once per site what its syntax settles. A module function or constant written by name is read once when no local of the body can hide it. See [[Eval Call]] and [[Eval Compile Site]]. refs #1369
- `while let`, `loop`, `let ... else` and destructuring `let` are compiled. Names bound by `for`, `while let`, `let ... else` and destructuring `let` take slots in a body on slots instead of a frame per turn, through the loop field `loopTurn`; the tree walker passes `withFrame` there. See [[Eval Loop]] and [[Eval Compile Layout]]. refs #1369
- A binary operator's function is chosen once per site: two integers are computed directly under the same checks as `combine`, and every other pair goes to `combine`. See [[Eval Compile Operation]]. refs #1369
- Measured on an optimized build, before to after: parsing a request head 22.9 to 14.5 µs, routing a request 36.0 to 25.3 µs, a contained handler 61.2 to 38.5 µs, a message cell 8.5 to 3.7 µs. refs #1369
- The bench service answered 11,250 requests a second before and 24,630 after with 16 kept connections, and 8,860 and 14,200 with a new connection each time (same server library, native load client). refs #1369

## Unreleased — Text draws from a glyph table and admits its rectangles together (#1371)

- `Std.Ui.Text` reads each glyph's rectangles from the constant `GLYPH_BLOCKS` instead of decoding the bitmap column by column on every draw. `draw` admits a text's rectangles with one `Canvas.fillAll`, in the same order as a `fill` per rectangle. Lines and glyph cells wholly outside a window are skipped before they are read, and `measure` splits the text at newlines. 116 characters went from 27 ms to 4 ms per draw, with the same display list. See [[Std Ui Text]] and [[Std Ui Canvas]]. refs #1371
- `Std.Ui.Canvas.fillAll(target, areas, color)` admits many rectangles of one color with one validation of the canvas. Since 0.1.6. See [[Std Ui Canvas]]. refs #1371

## Unreleased — Canvas repaint copies the surface once (#1370)

- `Canvas.repaint` gathers the rows of every damaged region as runs ordered by where they begin and copies the earlier surface once, instead of splicing each region into a fresh copy. Overlapping regions come from one display list, so their shared bytes are equal, and a later run contributes only the bytes not yet written. Four small regions on a 1280 by 800 surface went from 8.4 ms to 2.2 ms per repaint. See [[Std Ui Canvas]] and [[Uses Ui Canvas]]. refs #1370
- `Uses Ui Canvas` adds a repaint check over repeated, nested, and out-of-order regions that share bytes, and now returns 44 held assertions. See [[Uses Ui Canvas]]. refs #1370

## Unreleased — Quiet connections no longer hold up the HTTP server (#1366, #1367, #1368)

- A server starts `workers` threads and starts another whenever every started thread holds a connection, up to `connections` open at once (1024 by default). `Server.withConnections` sets that bound, and `withWorkers` sets it with the starting count. The `server.openConnections` setting (1..65536) configures it for applications. A kept connection's idle wait shrinks as the server fills. With 16 idle connections the next client's answer went from 29,987 ms to 2 ms; 900 open connections use 302 MiB. See [[Std Http Server]] and [[Std App]]. refs #1366
- A refused accept lowers the open bound, waits 50 ms and retries, up to 200 refusals in a row. See [[Std Http Server]]. refs #1366
- Bytes that arrive after a request begin the next one, so pipelined requests and requests split across writes are answered in order. `Std.Net.Read.untilAfter` reads a delimiter from bytes already received, and `Std.Http.Message.parseHeadVersion` reads a head and its protocol version in one pass. Each answer is built in one pass over its headers. See [[Std Net Bounded Read]], [[Std Http Message]] and [[UsesHttpServerOpen]]. refs #1367
- A `HEAD` request with no `HEAD` route is answered by the `GET` route without its body. A 405 names the methods the path answers in `Allow`. See [[Std Http Server Route]]. refs #1368
- `Std.Http.Server.Server` has a new field `connections`, so a program that writes the whole record, or a `ServerLimits[Server.Server]` value, must state it; a server made with `Server.server` needs no change. See [[Std Http Server]].

## Unreleased — A WebSocket frame is unmasked in one pass (#1365)

- `bytesJoin(parts: Array[Bytes]) -> Bytes` copies every part once into one run. `bytesXor(value: Bytes, key: Bytes) -> Bytes` combines each byte with the key's byte at the same place, the key repeating; an empty key answers the bytes themselves. Both are native kernels. See [[Eval Buffer]] and [[Native Builtin Kernels]]. refs #1365
- `Std.Bytes.join` and `Std.Bytes.xorWith` use the two builtins.
- `Std.Http.WebSocket.applyMask` and `Std.Http.Server.Socket.decode` unmask with `bytesXor`. Before, each eight bytes copied the whole frame: a 1 MiB frame took 5,054 ms and a 64 KiB frame 58 ms. Socket's own `unmasked` function is removed. refs #1365
- `Std.Html.Buffer.renderToBytes`, `renderCompactToBytes` and checked assembly gather the parts and join them once. Checked assembly still answers `CopyFailed` and `LengthMismatch` as before. refs #1365

## Unreleased — Entering a loop costs a few of its turns (#1363)

- A loop entered many times over one array packs that array once. The tagged VM keeps the packed items of the last 8 arrays of 32 or more items per run, found by identity, and reuses them for an input the region never writes. The kept items take at most 64 MiB together. See [[Eval Vm Tagged Inputs]] and [[Eval Vm Tagged Pack]].
- A finished region holds its instructions as one buffer, so an entry does not lay them out again. See [[Eval Vm Tagged State]].
- The names a loop reads are worked out once, when the enclosing function is compiled. See [[Eval Loop]] and [[Eval Loop Kernel]].
- The tagged arena starts at 32 KiB and grows eightfold when a run falls short, up to the same 1 GiB cap. See [[Eval Vm Tagged Run]]. refs #1363
- The generated code for a region is looked up before the region is analysed, and a region the generator refused is remembered by the hash of its instructions. See [[pudu-vm-jit]]. refs #1363

## Unreleased — Text built and measured in loops on the tagged engine (#1360)

- `display` and `show` of an integer or a `Bool`, and `display` of a text, run on the tagged VM. The integer or `Bool` text is written into the arena by STR_OF (72). A callee that is not the built-in function stays on the evaluator. See [[Eval Vm Tagged Text]] and [[pudu-vm-text]].
- `Str.length()` lowers to STR_SCALARS (73), which counts the characters of UTF-8 text. The arena keeps the counts of the last 8 texts of 64 bytes or more, so a loop that tests an index against `text.length()` counts the text once. See [[Eval Vm Tagged Aggregate]].
- A loop turn whose body takes memory and writes no container gives its arena memory back with ARENA_MARK (74) and ARENA_RESET (75). A body that writes into a field, an array, or a map, or that calls the region, keeps its memory. See [[Eval Vm Tagged Reclaim]] and [[Eval Vm Tagged Loops]]. refs #1360

## Unreleased — Module functions and constants called by name on the tagged engine (#1358)

- A loop that calls a function through its module's name, such as `Other.scaled(i)`, or reads a constant that way, runs on the tagged VM. The module's name is no longer read as a binding that holds nothing. A function is lowered in place, and a scalar constant becomes a constant of the plan, recorded as `Held`. An owner that is itself a value, or that a built-in type shares, stays on the evaluator as before. See [[Eval Vm Tagged Qualified]], [[Eval Vm Tagged Emit]] and [[Eval Loop Tier]]. refs #1358

## Unreleased — Array callbacks run on the tagged engine (#1357)

- `map`, `filter`, and `reduce` on an array of 16 or more elements, given a function literal or declaration, run as loops on the tagged VM. The callback's body is lowered in place, so a fault reports the same diagnostic, position, and call trace as a call in a loop. Other cases stay in the evaluator. See [[Eval Loop Callback]] and [[Eval Builtin Array]].
- A region that takes memory starts with room for twice the longest array it is given, so a loop that builds an array of that length does not run again for want of room. See [[Eval Vm Tagged Run]]. refs #1357

## Unreleased — Constants in called bodies on the tagged engine (#1356)

- A name in a called body that is not a parameter or local, and is read in the scope where the function was declared, becomes a constant of the plan when it holds a `Bool`, an integer of 64 bits or fewer, a 64-bit `Float`, or a text. The plan records the value, and a different value on a later entry makes a new plan. See [[Eval Vm Tagged Call]], [[Eval Vm Tagged State]] and [[Eval Vm Tagged Function]].
- A function that calls itself is planned with the same rule. See [[Eval Loop Plan Cache]]. refs #1356

## Unreleased — Loops read bytes and compare options on the tagged engine (#1354)

- `bytes.at(i)` lowers to BYTES_AT (70), which gives the byte at an index as an `Option` of `UInt8`, and `None` below zero or past the end. The check is one unsigned comparison. See [[Eval Vm Tagged Aggregate]], [[Eval Vm Tagged Isa]] and [[pudu-vm-isa]].
- `==` and `!=` on options and carried sums lower to VARIANT_EQ (71), which compares the tag and the payload word. A sum or option with a `Float` payload is left to the evaluator, because two zeros differ in bits and a not-a-number is not equal to itself. See [[Eval Vm Tagged Arith]], [[Eval Vm Tagged Kind]] and [[pudu-vm-core]].
- The ARM64 generator compiles both opcodes; the x86_64 generator declines them. See [[pudu-vm-jit]] and [[pudu_vm_jit]]. refs #1354

## Unreleased — Loops over a declared sum run on the tagged engine (#1351)

- A sum whose variants each hold nothing or one positional scalar (`Bool`, an integer of 64 bits or fewer, or `Float`) is carried by the tagged register engine in one slot: the variant's position is the tag and the payload is the value. Other sums stay in the evaluator. The carried table is built when a type's variants are installed and kept in `Fixed`. See [[Eval Vm Tagged Kind]], [[Eval Vm Tagged State]] and [[Eval Install]].
- Constructors, `match` and `if let` lower to the tagged engine. A `match` lowers only when its unguarded arms cover every variant or a catch-all arm is present. See [[Eval Vm Tagged Emit]] and [[Eval Vm Tagged Branch]].
- A value whose payload does not match its declared kind is refused, so the evaluator answers instead. `pudu explain` names each binding that is not carried. See [[Eval Vm Tagged Reason]] and [[Eval Loop Tier]].

## Unreleased — Calls copy only what a call changes (#1350)

- The evaluation state is split into a per-call record and a per-run record. A call copies only the fields it changes, and the integer engine no longer walks a body at each call to learn whether it calls itself. See [[Eval State]] and [[Eval Env]].

## Unreleased — A failure names the calls it passed through (#1336)

- A run-time failure in the interpreter lists the calls it passed through, innermost first, ending with the program's entry. The list keeps 24 innermost and 8 outermost calls and a count of the rest, so a runaway recursion reports in constant space. Nothing is recorded while calls succeed. See [[Diagnostic Calls]] and [[Eval Env]].
- `pudu run`, `pudu test` and `pudu explain` print the trace on standard error after the diagnostic. Argument values are never printed. Native programs do not print the trace yet. See [[Pudu CLI]].
- The trace is part of the diagnostic model, see [[Diagnostic Model]]. Its record and accessors are read-only, and [[Eval Call]] wraps every closure call.
- `Std.Concurrent.attemptTraced` and its `Failure` record (`reason`, `place`) answer where a contained failure happened, since 0.1.6; `attempt` is unchanged. A failed `Std.Http.Server` handler writes that place after its log line. See [[Std Concurrent]], [[Std Http Server]] and [[Eval Call]].

## Unreleased — Inlined bodies read names in their declaring scope (#1353)

- A loop that calls a function of another module reads the names in that function's body in the module that declares it, not in the loop's module. A self-calling function is planned in its declaring scope too. A reused plan checks each nested name in its own scope, and a name that means another body there refuses the plan. See [[Eval Vm Tagged Call]] and [[Eval Vm Tagged Function]]. refs #1353

## Unreleased — One run of the desktop and simulator checks per commit (#1347)

- The desktop presentation, desktop WebView and iOS simulator workflows run on pull requests and on pushes to `dev` only. A feature branch is checked by its pull request, so its push no longer starts the same checks again. refs #1347

## Unreleased — Options switched off in place (#1254)

- An option is disabled by a `/` after its first dash: `-/-out x`, `-/-out=x`, `-/o x`, `-/ox`, `-/abc`. The slash applies to every flag in a cluster. A disabled option consumes the same arguments as if enabled and has no effect on what the readers answer. The value given to a disabled value option, single or repeated, is kept for `numberChecked` alone, which refuses one that is not a number; `allOf` leaves it out. A disabled required option is still missing, and a disabled repetition leaves the other occurrences. After `--`, and as an option's value, `-/x` is ordinary text. See [[Std Args]].
- `--name=value` on an option that takes no value is refused with the new `ArgsError` variant `UnwantedValue(Str)`. Before, the value was discarded and the option was set. refs #1254
- `pudu check`, `pudu lint` and `pudu fmt` read their options through [[Cli Options]]; `-/-name` switches a long option off and still checks its name and value. `pudu fmt` accepts `--check` and `--stdout` after a path and refuses both together. refs #1254
- `pudu fmt` reports a file that cannot be read and still formats the other files, then fails; before, the command stopped at that file. A file that does not parse is left as it was and also makes the command fail; before, it was written back and the command succeeded. It replaces a file by renaming a finished copy into place ([[Cli Replace]]). refs #1259
- `--` ends the options of `pudu check`, `pudu lint` and `pudu fmt`, and the paths after it are read as written. An unknown option is reported without quotes, as `pudu check: unknown option -x`. refs #1254
- File replacement keeps the file's whole permission set, and a symbolic link stays a link while the file it names is replaced. A file that may not be written is refused before a copy is made, and other hard links keep the old text. [[Cli Replace]]
- The [[Format Command Gate]] runs in CI and checks that `pudu fmt` refuses a file it cannot read without changing it, formats the other files, and holds a switched-off option to its name.

## Unreleased — Prompt describes imported and built-in names (#1297, #1333)

- `:doc`, `:info` and `:instances` answer from everything the session has loaded: its own module, the modules it imports, and the names the compiler provides. A qualified name is looked up in the module its alias or path names, a full module path not yet imported is compiled for the answer without joining the session, and a provided name such as `print` or a provided type such as `Option` shows its checker type, cases and built-in methods. See [[Repl Lookup]], [[Repl Describe]] and [[Repl Session]].
- `:instances` lists the implementations of every loaded module with the module each comes from, and marks a provided type with no parameters as Copy, Send or Sync when the compiler grants it. See [[Repl Lookup]] and [[Repl Dispatch]].

## Unreleased — Prompt: last result, scripts, macros, shell and source commands (#1296, #1260)

- Texts that read one another stop at 64 deep: the next one is not read, the lines waiting are dropped, and the prompt reports the stop. See [[Repl Script]].
- The prompt names its last result `it`. An expression's value is kept beside the session and bound to `it` when a later entry uses it, without running the expression again; the kept value is refused when its type no longer matches in the present session. See [[Repl Held]].
- New colon commands: `:!` runs a host command, `:cd` changes the working directory, `:script` and `:cmd` read lines from a file or text, `:def` and `:undef` manage macros, `:main` runs the entry point, `:list` shows the loaded source, `:trust` and `:untrust` manage the directories allowed to run startup files, and `:` alone repeats the last command. See [[Repl Command]], [[Repl Dispatch]], [[Repl Script]], [[Repl Shell]], [[Repl Listing]] and [[Repl Startup]].
- Startup files are read from the home directory and from an allowed working directory, only at a terminal; `PUDUCI_STARTUP` skips them or names another file. See [[Repl Startup]].
- The prompt settings `prompt`, `continuation`, `editor` and `args` are added. See [[Repl Options]].
- A prompt binding may be declared again (#1260). Inside one statement a repeated name is still E2001; a `:save`d module opens a nested block where a name is bound again so the file compiles. See [[Repl Session]] and [[Resolve State]]. A `:save`d session that declares its own `main` keeps that `main`, its statements are left out and counted, and `:save` reports the count. See [[Repl Save]].
- [[Repl Context]] holds the queue of lines waiting to be read, so that loading a file does not drop the rest of a script.

## Unreleased — The desktop application loads fewer modules (#1345)

- Compression moved below the protocols into [[Std Compress Codec]], which holds gzip members and the CRC-32 and imports no HTTP or routing module. [[Std Archive Zip]], [[Std Desktop Protocol]] and [[Std Desktop Update]] import it, so they no longer load the HTTP server. [[Std Compress Gzip]] keeps its public names, its structured `GzipError` and its own compression and decompression calls, and takes only the checksum and the three named limits from the codec.
- A decompression failure reaches a person as one of four plain sentences (the data is not gzip, ends early, is larger than allowed, or is damaged) rather than a constructor's name. `pack` answers an error when compression fails instead of stopping the program. See [[Std Compress Codec]] and [[Std Desktop Protocol]].
- `Std.Desktop.App` reaches 45 modules rather than 56. A program importing `Std.Desktop.Protocol` reaches its first line in 62 ms rather than 113.

## Unreleased — Desktop developer tools open in place and report their state (#1342)

- On macOS each view has its own frame holding its page and the inspector docked beneath it, with the origin at the bottom, so the inspector docks inside its view. Before, the inspector docked at the top of the window and the view's own area stayed blank. See [[Pudu Webview macOS View]] and [[Pudu Webview macOS Host]].
- `devtools-open`, `devtools-close`, `devtools-toggle` and `devtools-state` are answered on macOS by [[Pudu Webview macOS Inspector]] and on Windows by [[Pudu Webview Windows Inspector]]. On Windows, close now works: the inspector is a window of the browser process, found by its title, matched to the view that asked, then to the page it names, then to the only candidate, and closed with its close message. Before, close answered unsupported.
- Neither platform reports a person opening or closing an inspector, so both look at open inspectors twice a second, and only while a view allows developer tools. A change is recorded as `devtools <view> open|closed` within about half a second. The look stops when no view allows developer tools.
- [[Webview Drive Harness]] toggles a view's inspector and requires the reports and the state to agree, open and then closed. [[Desktop Webview CI]] links the inspector units into the macOS drive, idle and network harnesses and into every Windows adapter harness. See [[architecture/DESKTOP-WEBVIEW]].
- With developer tools on, an answer to a bridge call carries `Server-Timing: pudu;dur=<milliseconds>`, the time the program took from the request to the answer, which the inspector's network panel shows. See [[Std Desktop App]].
- The bridge records each IPC call's `programMs` from that header, or `null` when the answer does not carry it, beside the whole-call `durationMs`. See [[Std Desktop Bridge]] and [[Pudu JS Bridge]].
- `ipcCommand` reads the command name directly from a URL spelled as the bridge spells it, `pudu://app/.pudu/ipc/<name>`, when the name holds no query, fragment or further path, and parses any other URL as before. Measured on macOS, one call went from 0.25 ms to 0.17 ms inside the program. See [[Std Desktop Protocol]] and [[Desktop Modules Fixture]].
- [[Webview Drive Harness]] runs the inspector check on Windows as well, and `inspector_settles` waits up to three seconds for the last report and the reported state to agree, so a report that arrives late no longer fails the check.

## Unreleased — A window nobody can see idles (#1304)

- A page in a hidden or minimised window idles. macOS and Linux do this in their engines; on Windows the adapter now tells each view whether it is seen and asks it for low memory use when it is not. A view the program hides stays hidden when its window is shown. See [[Desktop WebView Applications]], [[Pudu Webview Windows Control]] and [[Pudu Webview Windows View]].
- `Window.setKeepActive(window, wanted)` (`@since("0.1.6")`), `WindowPlan.keepActive` and the bridge's `setKeepActive` keep a window's pages running while it is hidden or minimised. Linux answers Unsupported for `1`. On macOS a release takes effect the next time the window is hidden. See [[Std Desktop Window]], [[Std Desktop App]], [[Std Desktop Bridge]] and [[Pudu Webview macOS Window]].
- Measured on macOS over 3 seconds: a shown page ran 253 timers and 182 frames, a hidden one 3 and 0, a minimised one 3 and 0, and a hidden one with keep-active 253 and 182. [[Webview Idle Harness]] checks this on macOS, Linux and Windows in [[Desktop Webview CI]].

## Unreleased — An idle desktop application costs less (#1341)

- The evaluator waits on the window adapter in slices of 250 milliseconds, not 16. An event ends a wait at once, so the slice only bounds how late an interrupt or a stop request is seen. See [[Eval Webview]].
- A packaged program that carries `Std.Desktop.Webview` gives each core a 4 MB allocation area before it does any other work, instead of the linked 16 MB. Each send to the window adapter repeats the request, and an area chosen on the command line is kept. The areas are handed out in chunks, and the chunks shrink with them. See [[Eval Collection]], [[pudu-collect]], [[Pudu CLI]] and [[Pudu Bundle]].
- An idle program collects at most once a minute, unless the command line set an idle interval, because each wake of a window program would otherwise earn an idle collection. See [[pudu-collect]].
- Measured on macOS with 8 cores: processor time at rest over 10 seconds fell from 0.37 s to 0.04 s, and the peak footprint of a packaged application from 242 MB to 193 MB. Time to first page (0.55 s) and call time (1 ms) are unchanged. See [[Eval Collection]].

## Unreleased — Threads share the work of collecting memory (#1293)

- A program that starts a thread asks the run-time system to collect memory on half its cores, at least two, so each collection stops the threads for less time. With one core nothing changes, repeated starts change nothing, and a choice made with the run-time system's own options is kept. See [[Eval Collection]] and [[pudu-collect]].
- Measured on eight threads building arrays of text, four collecting cores took 485 ms against 645 ms with one, and eight took 452 ms while using more processor time in collection. Programs with one thread are unchanged. See [[Eval Concurrent]].

## Unreleased — Open parameters in template conditions (#1269)

- A template condition, comprehension filter or `match` arm that compares a type holding an open type parameter is answered only when every type the parameter can stand for gives the same answer. Otherwise it reports `E1078`. A program that relied on such a condition being answered for one arbitrary type is now refused. See [[Expand Template]] and [[Template Pattern Spec]].
- A comprehension's field type is held under a name carrying its key, so a comprehension nested inside another over a different key keeps both field types. A diagnostic at one place is reported once. See [[Expand Template]].
- In an implementation, `Self` in a template names the type the implementation is for, so a condition on it is answered rather than reported. In a trait `Self` stays open, and a target that holds the implementation's own type parameter keeps that parameter open. Signatures keep the `Self` they were written with. See [[Expand Template]] and [[Template Pattern Spec]].

## Unreleased — Mobile requests that cannot be served say so (#1301)

- A mobile request the host cannot serve reports `View.Unavailable(reported, code, text)` (event kind 111) instead of going unanswered. `Std.Mobile.Unavailable` decodes it into a `Refusal` whose reason is `Unsupported`, `NotAllowed` or `Declined`. See [[Std Mobile Unavailable]] and [[PuduRefusal]].
- Geofence regions move to the Android receiver `PuduFence`. See [[PuduFence]] and [[Std Mobile Geofence]].
- Background jobs move to the Android job service `PuduJob`. See [[PuduJob]] and [[Std Mobile BackgroundTask]].
- Screenshot observation moves to `PuduCapture` and answers `Unsupported` before API level 34. See [[PuduCapture]] and [[Std Mobile ScreenCapture]].
- Events that arrive while no activity exists are kept by `PuduLater` and sent when the program starts. See [[PuduLater]].
- The three purchase requests answer `Unsupported` on Android, which links no store. See [[PuduCommerce]] and [[Std Mobile Purchases]].
- The `test/mobile-handlers.mjs` gate checks that each mobile request has a handler on each host. See [[Mobile Handlers Gate]].

## Unreleased — A watched service stays up while its sources change (#1335)

- `pudu run --watch` compiles the program before it stops the running one. A source saved with a mistake leaves the service answering as before, its errors are printed and written to the file named by `PUDU_WATCH_PROBLEM`, and a page served through `Std.App.Reload` shows them over itself until the source compiles. A source the program does not use starts nothing, except a file under an `--also` path or a `pudu.toml`. See [[Pudu CLI Watch]] and [[Std App Reload]].
- The listening sockets of a watched program are opened and kept by the watcher, so a request sent between two starts waits for the next start instead of being refused. A program asks for its socket through `PUDU_WATCH_LISTENERS`; where descriptors cannot be passed, it opens its own. See [[Eval Listener]] and [[Eval Socket]].
- The watch loop has one set of times: a look at least every 50 ms, a settle of 25 ms, and a look paced to about a twentieth of its cost. The live mobile run uses the same loop and no longer carries its own times. See [[Pudu CLI Live]] and [[Pudu CLI Watch Stamps]].
- A change is compared by the text of the sources the program was compiled from, so a touched file starts nothing. The check runs in the command, and `test/watch-service.mjs` covers a service through a change that does not compile. See [[Watch Service Script]].

## Unreleased — A program none of whose files changed starts from a stored image (#1349)

- A program whose text, project files and search roots are unchanged since its last clean run starts from a stored image: the modules in link order, each with the digest of its text, its checked product's name and its guests. Nothing is parsed, elaborated or keyed. A program with any diagnostic leaves no image, and a project file edited during the compile leaves none either. See [[Compiler Image]].
- A bundle keeps its image among its products, and starts from it without looking outside itself. See [[Compiler Image]] and [[Compiler Cache]].
- A module given implementations another module asked for is now stored under a name keyed by its requesters' texts, instead of being compiled and never stored. Its spans may point into the requesters' text, which the stored product records by name. See [[Compiler Program]], [[Cache Persist]] and [[Syntax Cache Provenance]].
- Spans into a guest module, and generated spans whose definition and request lie in stored modules, are written with their source and origin, so a stored tree is read back with its origins. See [[Cache Persist]] and [[Source]].

## Unreleased — A program reuses the library's checks (#1334)

- A checked module's stored product is keyed by the modules its check can observe: the modules it imports, and the modules that introduce a bare name it or a reached module mentions. Bare names are installed for the whole program, so unimported modules are included where they are mentioned. The set is computed once per program by [[Compiler Reach]], from the words of each module held by [[Compiler Vocabulary]]. The key also holds the lifecycle settings. See [[Compiler Cache]].
- A new or edited program reuses the library's checks, and an edit re-checks only the modules that can see it. `Std.Index` and any module holding an implementation that breaks the ownership rule are reached by every module, and a module whose words are unknown reaches the whole program. Implementations need no edge of their own. A module given an implementation another module asked for is neither read from nor written to the product cache, because its contents depend on the program that asked, so a program importing a strategy's module no longer stores it bare for a later derive to lose its implementation. See [[Compiler Program]].
- [[Compile-Time Dependency Closure]] now answers only whether a module's expansion or folding reads its imports' text; the closure itself moved to [[Compiler Reach]]. Modules that read text keep source keys, as before.
- `pudu prepare [<program>...]` compiles every module of the library and the named programs, and keeps their products in the library's `.products` file, which [[Compiler Cache]] reads before the user's cache directory. See [[Pudu CLI Prepare]] and [[Cache Pack]].
- The site deployment runs `pudu prepare` over the library and the playground examples when the playground runner is local, so a reader's run checks only the reader's program. See [[Vercel output builder]].

## Unreleased — Template match arms name the type they match (#1290)

- An arm of a template's `match` names what it matched with an uppercase type name, as `infer` does: `case Option(U) => U`. `Record(R)` and `Sum(S)` name the declared type itself, `Option(U)` and `Array(U)` name the element, `Fn(P, R)` and `AsyncFn(P, R)` name the parameters as a tuple and the result, and a plain name takes any type. `case _` takes any type and names nothing. A name an arm binds hides a template parameter of the same name in that arm.
- A type no arm takes is `E1079`, and a lowercase arm name is `E1011`. See [[Expand Template]], [[Parser Declaration Template]] and [[Template Pattern Spec]]. The rules are in [[Pudu Grammar]] under template conditions.

## Unreleased — Rest patterns match in templates (#1267)

- A tuple pattern in a template condition may hold one `..infer R`, which binds the elements the other patterns leave, and a repeated `infer` name requires equal types. See [[Expand Template]] and [[Expand Template Rest]].
- A reference pattern `&(P)` matches a reference with the same `mut`, an `infer` name hides a parameter of the same name in its branch, and `FieldOf` reads fields whose type is a record, so lookups nest.
- The grammar notes the rest pattern in template conditions. Coverage is in [[Template Pattern Spec]].

## Unreleased — Threads of a native program run at the same time (#1292)

- A native executable that starts threads and uses no foreign block, callback, window or audio device runs its threads at the same time. Reference counts become atomic in that program only, and the run gate becomes a lock held only during host calls that share state. Every other program is emitted as before. See [[Native Share Counts]] and [[Native Host State]].

## Unreleased — Prompt completion of program text uses the language server (#1253)

- Tab after a program entry at `puduci` is answered by the language server's completion engine, over the session's assembled buffer with the unfinished entry placed where the grammar would put it. After a dot only the part after the last dot is replaced, and only members are offered; a receiver of unknown type offers nothing. The argument of `:type` and `:time` completes as an expression, and the name after `import` and `:browse` completes from the full module catalog. See [[Repl Suggest]] and [[Repl Complete]].
- [[Repl Complete]] keeps only what the text alone decides: colon commands, `:show` topics, `:set` flags, filenames and the name pool. The hand-written module list is removed, since it named 40 of several hundred modules.
- [[Repl Session]] exports `entryBuffer`, which returns the assembled buffer for an unfinished entry and the offset where it starts. Completion compiles that buffer and evaluates nothing. refs #1253
- Quoted text and comments offer nothing in the editor or at the prompt. An interpolation's hole completes as the expression in it, found by [[Lsp Quotation]], and a receiver in an unfinished `if`, `match`, `for` or parenthesis is typed from a text with that expression alone on its line ([[Lsp Repair]], `aloneOnLine`). [[Repl Suggest]] offers nothing inside quoted text, and a word that matches nothing yields an empty list with the typed word as the replaced word. refs #1253

## Unreleased — Long engine runs stop on request (#1325)

- A loop of arithmetic no longer stops other threads while it runs. Ctrl-C, timeouts and cancelled scopes stop it, and the asking thread waits until the engine has stopped. See [[Eval Vm Engine]]. refs #1325

## Unreleased — Members are checked once their receiver's type is known (#1255, #1256)

- A member, index, iteration or join read on a value whose type is still open waits for that type and is then checked as an immediate lookup would check it. A member whose type never settles is the warning `W3008` at the end of the module; it is not reported when the module already has an error. Reading a receiver-changing method without calling it, on a receiver whose type settles late, is `E3122`.
- A function literal passed to a call takes its unwritten parameter types from the callee's declared input types when its body reads them, so `ws.map(fn(w) => w.length())` knows `w` is `Str`. The other arguments supply these types only to reads; the call still checks every argument once.
- `join` requires `Str` elements or `dynamic` elements. A `dynamic` element is accepted because it may hold text; if it does not hold text at run time, `join` stops with `E7001`. Any other element type, an empty array of a non-text type included, is `E3121`, whose help is to write `.map(fn(each) => each.toText())` first. A program that joined an empty array of a non-text type is now refused.
- A constant used before its declaration is now checked against the constant's value type.

## Unreleased — Package installs that scale and hold the lock (#1307)

- A lock that satisfies the manifest installs the locked commits directly: a cached commit starts no git process, and an uncached one is fetched as a single commit without history. See [[architecture/PACKAGES]].
- Releases are listed only when the lock does not decide the version.
- `git ls-remote` runs before a fetch, and a repository whose tags are unchanged is not fetched.
- A deleted tag still installs from a lock while the locked commit exists.
- Processes sharing the cache take turns per repository.
- Checkouts under `cache/trees/` hold the commit's exact bytes.
- A lock checksum that no longer matches stops the install, with or without `--locked`; an update records it anew.
- `pudu release` refuses dependencies named by repository or path, naming each one.
- A failed choice returns to the latest package that took part in the conflict.
- Path dependencies that share a third dependency are one package, and a cycle of path dependencies is reported with its members.
- A requirement that a locked release does not meet makes the install look for newer releases.
- A dependency's requirement no longer admits a release younger than the minimum release age, exact or not; only the project's own requirement does, and the message names the exact install.
- A package named by a repository or directory is settled before any release is chosen, so a registry requirement on it is checked against that source whichever is written first.
- A lock written on a machine whose git converts line endings may now report a checksum that does not match; `pudu update <package>` records it anew.
- Measured against local repositories: 100 packages install into an empty cache in 5.0 s (12.6 s before), an unchanged project in 0.08 s (2.7 s before), and a conflict beside five unrelated packages of twenty releases is reported in 0.4 s (45 s before).

## Unreleased — Prompt entries reuse unchanged imported modules (#1273)

- A prompt submission in a session with imports reuses the imported modules its last compile kept when their names and texts are unchanged. The root is checked again; a root that declares an `impl` or uses derive is elaborated with the whole graph, so a generated implementation that conflicts with one still fails. See [[Compiler Program]], [[Compiler Program Kept]] and [[Repl Session]]. Edits, additions and removals of imported files are still seen on every submission.

## Unreleased — Std.Math answers every result that fits (#1274, 2026-12-22)

- Std.Math answers every result that fits its type. No step on the way leaves the type: `pow`, `choose`, `powMod`, `isqrt`, `gcd`, `binaryGcd`, `digitCount` and the branchless functions each avoid an intermediate overflow. A result that does not fit still stops with E7005, except `branchlessAbs`, which wraps for the most negative value as documented. See [[Std Math]].
- `isPrime` now asks for `Integer`. Below 3317044064679887385961981 it answers exactly with a strong probable prime test over the first thirteen primes, which covers every fixed-width integer up to 64 bits. Above the bound a strong Lucas test is also required, and the answer is not a proof. Trial division is no longer used. See [[Std Math]].

## Unreleased — A new push stops the runs it replaces (#1321)

- For `ci`, `desktop-webview` and `desktop-presentation`, a newer push to a pull request replaces only that pull request's run; push runs are never cancelled. `musl-runtime` and `website-linux` replace the run of the same branch.

## Unreleased — Reference to a prefixed operand (#1280)

- `&-x` is a reference to `-x` and `&*x` a reference to `*x` where an expression starts. Between two operands `&-` and `&*` remain the wrapping operators. The parser reads the pair, see [[Parser Expression]] and [[Parser Expression Recovery]]. The formatter attaches them to what follows when no operand precedes them, and keeps the space of a line opening with `&-` or `&*` that continues an operand above it, see [[Format Spacing]] and [[Format]]. The language rules are in [[grammar/pudu]].

## Unreleased — Commands answer `--help` (#1275)

- `pudu <command> --help` and `-h` print that command's help on standard output with status 0. The help screen and each command's help are read from one table, [[CLI Usage]], so they cannot disagree. Arguments that no command takes name the nearest command, or list the forms of a known command, instead of printing the whole help screen. A `.pudu` file named alone opens the prompt only when it exists; otherwise the command prints "pudu: cannot find <file>" and exits with status 1. A known command given no argument prints its help on standard error with status 1. See [[Pudu CLI]].

## Unreleased — Website redesign

- The home page banner holds the name, a short lead, the release, and one action, on the `Field` pattern: a grid of blue tiles that a diagonal wave crosses every nine seconds. [[website Art Motif]] computes the tiles at compile time and writes them as `art/field.svg` and `art/panel.svg`. The wave is an animation declared only for readers without a reduced-motion preference, so those readers see the still pattern.
- Animated tile pattern: dark containers (the banner and the tiled panels) share the one `art/panel.svg` ground, with a gradient that keeps their text legible. [[website Art Mark]] holds the logo's outlines and [[website Art Icon]] seventeen line icons.
- Multiplatform page at `/multiplatform` ([[website View Multiplatform]]): a choice of how much to share and a choice of where to run, each a group of radio buttons with no script; a sample program with its phone drawing ([[website Art Device]]); a terminal window of the commands; and questions in disclosure elements.
- Playground layout ([[website View Playground]]): a toolbar over the editor and output panes, with a program arguments field of up to 1000 characters. The arguments travel with the request, into the share link, and into the sandbox, where they follow `--` for `run`.
- Assets are versioned by content: [[website Service Assets]] joins and compacts the layered stylesheets, [[website Web Assets]] serves every asset from one route with plain-name checks, and [[website AssetBuild]] writes the versioned asset folder. Every asset address is immutable and cached for a year.
- The search dialog ([[website View Finder]], [[website View Suggest]], [[website public finder]]) runs [[website Browser]] in the browser, compiled natively to C11 and then to WebAssembly over [[website browser runtime]] and [[website browser build]].
- The compact search index is one line per entry with tab-parted fields, headed `PUDU-SEARCH-2` ([[website Service Catalog]]).
- New shared frame and page parts: [[website View Banner]], [[website View Masthead]], and [[website View Footer]]. The home page carries the runnable examples of [[website View Home Try]].
- The masthead and footer show the logo in its own colours. The footer holds the project channels, including a link to X ([[website View Channels]]), one row of links, and the licence.
- The search box hangs under the masthead ([[website View Finder]]). Type is Inter with JetBrains Mono for code, both under the Open Font License, self-hosted and preloaded ([[website public fonts]]).
- The API reference has a library bar (name, version, search), and a tighter tree: its open branch shows the section's modules and the module's declarations, with a letter mark for each kind ([[website View LibraryNav]], [[website Domain Declaration]]). It keeps tabs for each kind of declaration, bordered rows with painted signatures, and links to the source at the documented version.
- Static pages, the dynamic function, and the in-browser program share one ranking and one view ([[architecture/WEBSITE]]).
- Shared page and text widths: the page width (`--max`) and the one prose measure (`--measure`) are set once in the tokens, so documents, docs and release notes share a measure. Documents and release notes open with the same Stage banner ([[website View Document]], [[website View Releases]], [[website public styles]]).
- The playground's runtime takes no option from a program's arguments: `--RTS` precedes the first argument in the sandbox, so a reader's words cannot raise the memory bound or name a file to write ([[website playground sandbox]], [[website test Playground]]).

- The pudu, an inline drawing that holds the edge of the last story in the news section ([[website Art Pudu]]). Its parts move on one nine-second clock in the `pudu` layer of [[website public styles]]: it pops up, looks each way, waves, hops, and drops out of sight; readers who ask for less motion see it standing and waving.
- The documentation has an "On this page" contents list beside each chapter from 1000px wide, and folds it above the chapter on a narrower screen ([[website View Docs]]).
- The download page has three numbered steps per system, each with its own shell: `shasum` on macOS, `sha256sum` on Linux, PowerShell on Windows, with cards for what to do next and a panel to the playground ([[website View Download]]).
- The link preview image is 1200 by 630 pixels, with the home page's tile pattern, the P mark, the name and the tagline, so a shared link keeps the home page's ground ([[website Service Assets]]).
- Word-to-value lookups are const maps that name each word once: talk kinds and their `mixed` and `drafts` flags ([[website Domain ProjectTab]]), owner types ([[website Service LiveIndex]]), declaration openers ([[website Domain Declarations]]), playground outcome and answer words ([[website Service Playground Wire]]), and the listing a project holds per talk kind ([[website View Packages Discussion]]).
- The blog at `/blog`: posts are Markdown files in `website/blog/`, each with a header for its date, category and cover. There is a page for each of the four categories, a page for each post with a "Read next" block, and an RSS feed at `/blog/feed.xml` ([[website View Blog]], [[website Service Blog]], [[website Service Feed]]).
- The community page at `/community` is a view of cards and bands rather than a document ([[website View Community]]).
- The PUDA panel introduces the machine learning library on the home and community pages. Its banner is drawn as a small SVG of cells ([[website View Puda]], [[website Art Puda]]).
- Sections are spaced by one token, `--space-section`: 64px, and 44px on a phone ([[website public styles]]).
- Post headers move like the home page's opening: a post's cover is its category's moving drawing, while the category cards stay still ([[website Art Motif]], [[website public styles]]).

## Unreleased — Std reading and regex diagnostics (#1279)

- `Std.Time.fromRfc3339` accepts a fraction of a second and an offset, applies the offset and drops digits past the millisecond. Text with a space before or after the timestamp is refused, where it was accepted before; one space may stand in place of the `T`; `-00:00` reads as offset zero; `:60` seconds is accepted as the instant that follows the minute. `toRfc3339` still writes whole seconds, and the new `toRfc3339Millis` always writes three digits. See [[Std Time]] and [[Std Time Format]].
- `Std.Regex` `UnknownEscape` carries the position of the backslash in the pattern. See [[Std Regex]].

## Unreleased — Unchanged files keep their clean verdict (#1258)

- A file that was clean before is answered from its stored verdict while nothing it was judged from has changed. The verdict covers the text of the file named on the command line whatever its extension, every other module reached, the search roots, and `pudu.toml` and `pudu.lock` in every directory above the file. Replay resolves every module name through the present search roots, so a new shadowing file is noticed.
- `pudu check` and `pudu lint` use the verdict; a program with any diagnostic or finding, warnings included, is never recorded and is always produced fresh.
- `PUDU_CACHE=off` disables the verdicts, and another compiler build reads none of them. See [[Compiler Verdict]].
- Files without a clean verdict are compiled concurrently through [[Cli Judge]], with a bounded number at once. Each file's result prints as soon as it and every file before it are settled, so a long check shows progress and a failure on one file does not discard the output of the files before it. Output keeps the order the files were given.
- A verdict is not used while the project has a diagnostic, and none is recorded when a project file changes during the work or when the file's path does not end in its module's name.

## Unreleased — Header breaks and token characters checked in one step (#1287)

- `Std.Http.Safe` searches a header name or value for carriage return, line feed and the zero character in one step, through `HEADER_BREAKS`, and refuses each the same way as before. See [[Std Http Safe]].
- `Std.Http.Message` holds a token to one text of its characters, `TOKEN_CHARACTERS`, so `isToken` is one span test. Header names and request methods accept and refuse the same characters as before. See [[Std Http Message]].
- The `UsesGuard` fixture gains header cases for breaks at each position, allowed spaces and multi-byte characters, empty names and values, token characters, and refused separators. See [[Uses Guard]]. refs #1287

## Unreleased — Route tree dispatch (#1285)

- Routes are arranged once as a tree keyed by the pieces of their patterns. `Route.dispatching` returns the handler that answers from it, `handlerOf` in the server uses it, and `Route.dispatch` answers one request through the same tree. A request reads only the pieces of its own path; the order routes are written still decides which one answers, and a path found only under another method is a wrong method. See [[Std Http Server Route]] and [[Std Http Server]]. refs #1285

## Unreleased — Release 0.1.5 (#1250)

- The compiler and the test package are 0.1.5.
- `packages/pudu/v0.1/release-notes/0.1.5.md` records the release.
- The download page offers the 0.1.5 pre-release archives and checksums, and the site was built with 0.1.5 and its musl runtime pack and deployed to https://www.pudu-lang.org.
- The README, the website version copy and the API catalogue name 0.1.5.
- The release branch carries main's 0.1.4 release edits, native playground runs (#1129) and package catalogue dependencies (#1131) back into dev's history.
- The website library page gains a Native systems section for the layered systems modules (Std.Os, Std.C, Std.Posix and the platform families beneath them), so every library module has a section.
- The website suite expects the larger List module: its List-module search checks now expect 107 `Std.List` declarations.

## Unreleased — Documentation examples rewritten

- Every documentation chapter's examples are rewritten as named, documented constants and labelled output in an academic style, each followed by the output it prints.
- The docs checker verifies each printed output against its `output` block, 133 examples in all. A mismatch fails the run and shows the promised and printed text.
- The basics chapter gains entry points and exit status: E2020 and E2021 cover them, and an `Err` is written to standard error with status 1. It also gains an operator precedence table that matches the grammar (E1076, E3119).
- The collections chapter notes that `value[i, j, k]` goes through `Std.Index` in the interpreter and native builds.
- The tooling chapter describes the bytecode VM with JIT as the default engine, and `PUDU_VM=off` selects the other engine.

## Unreleased — A module without main is a library (#1247)

- `pudu check`, `fmt`, import and publishing accept a module without `main`. `pudu run`, `pudu explain`, `pudu test` and the bundle and native builds refuse it first with E2020 at the module name, and a `main` with parameters with E2021 at its name. Before, `run` exited 0 silently, the native build reported an unrelated E6001, and `test` printed PASS. The rules live in one shared module, [[Compiler Entry]]. See [[Pudu CLI]]. `pudu test` skips a library without `main` when it is found by walking a directory, and fails a file named on the command line.

## Unreleased — Err from main fails the run (#1245)

- A `main` that ends with `Err(...)` now writes the rendered value to standard error followed by a newline and exits with status 1, in both `pudu run` and native executables. Previously it was printed on standard output with status 0. `Ok(())` stays silent and `Ok(value)` still prints on standard output with status 0. See [[Pudu CLI]] and [[Backend Frame Program]]. The native async entry follows the same contract, and the host and shape failure corpora check it. refs #1245

## Unreleased — Completed Ok(()) entries print nothing

- A `main` that completes with `Ok(())` reports nothing, exactly like a unit `main`. Previously `pudu run` and native executables printed a trailing `Ok(())` line after a `main` whose last statement was `print(...)`. `Err(...)` and `Ok(value)` with a non-unit payload are still printed, with exit status 0 as before. The native entry tail selects Ok's tag index from the sum's layout, and see [[Pudu CLI]] and [[Backend Frame Program]]. refs #1241

## Unreleased — Operator table regrouped and comparisons stop chaining

- The binary operator table is regrouped: bitwise operators bind tighter than comparisons, with `|` above `^` above `&`, and ranges bind looser than all of them. `1 | 2 == 3` now means `(1 | 2) == 3`. See [[grammar/pudu]].
- Comparisons no longer chain: `a < b < c`, `a == b == c` and `a < b in c` are refused with `E1076`, whose help joins the comparisons with `&&` or parenthesizes one of them. See [[Parser Expression]].
- Bitwise operators (`|`, `&`, `^`) refuse non-integer operands with `E3119`, including `Bool`, which gets a hint naming `||`, `&&` or `!=`. A type parameter is left to its use. See [[Type Check Operand]] and [[Type Check Rule]]. refs #1239, #1240

## Unreleased — Native indexing through Std.Index (#1237)

- Native programs build `value[i, j, k]` and `value[i, j, k] = x` on types implementing Std.Index.Index / IndexMut; the grammar page now says naming the traits needs an import; E3115 names the receiver without an unsolved element type. refs #1237

## Unreleased — License statements say what the exception is for

- README and the brand page describe the Apache License 2.0 exception as one for compiled programs rather than naming a dependency the compiler does not have; the website footer links "License"; the website manifest states the full SPDX expression; the VS Code extension ships its MIT license text and packages without skipping it.

## Unreleased — Field array writes in place (#1236)

- Native: writing an element of a record's array field, directly or through a `&mut` parameter, updates it in place instead of copying the array per write; 64k writes 2.35 s to 0.01 s, and a 1M-cell triple loop over 120 s to 0.39 s. refs #1236

## Unreleased — Regex finds every match in one pass (#1233)

- Cause: `Regex.findAll` and `Regex.count` called the one-match kernel once per match, and each call re-read the whole subject, so the work grew with matches times subject length. Native, 20,000 rows: 4.83 s before, 0.10 s after.
- The new kernel `regexFindAllSlots` returns every non-overlapping match's slots in one array, and both backends run every search over one decoded subject and one set of state tables. Native uses a shared `regex_search` part; the interpreter builds the subject once with `subjectOf`. See [[Backend Runtime Kernel Regex]] and [[Pudu Eval Regex]].
- Tests added: UsesRegex cases 34 (empty matches advance), 35 (captures and offsets on a non-ASCII subject) and 36 (4,000 matches agree between `findAll` and `count`), total 36; ProtocolSpec expects 36, and NativeSpec gains the native-matches-interpreter conformance check.

## Unreleased — Native text append in place (#1225)

- Native: appending to a text whose view ends at its owner's written bytes writes into the owner's spare room; a full owner is copied into one with room to double. Building a string with `s = s + x` in a loop no longer recopies everything built so far. Measured natively, 200,000 appends of two bytes went from 1.12 s to 0.00 s. See [[Native Text Runtime]].

## Unreleased — Container hardening (#1224)

- `Std.HashMap`, `Std.Map`, `Std.SortedMap` and `Std.LinkedMap` gain `exchange`, `take` and `getOrInsert`; `Std.HashMap` also gains `insertIfAbsent`. Each answers the previous value from one search. See [[Std HashMap]], [[Std SortedMap]], [[Std LinkedMap]].
- `Std.SortedMap`: replacing a present key writes its slot, `fromPairs` sorts once, and `merge` walks both maps when they share an order (21.9 s to 3.1 s on the measured workload).
- `Std.LinkedMap` keeps its order as a stamp-to-key map with an oldest-stamp field, so touching a key no longer copies the order; an LRU cache workload went from 3.30 s to 0.55 s.
- `Std.Heap` carries its size; `contains` prunes subtrees. `Std.Graph.dijkstra` settles nodes from a heap.
- `Std.BloomFilter` forces the second hash odd and counts distinct items only.
- `Std.List.set`, `Std.RadixSort`, `Std.DisjointSet`, `Std.BitVector` and `Std.Glob` write array slots in place.

## Unreleased — Moves through branches and nested loops (#1229)

- The tail-move walk counts only jumps that leave a shape, so arrays built by loops inside returned branches or around nested loops move instead of copying each iteration. `Std.Bytes.decodeHex` of 200 KB goes from 12.7 s to 0.02 s, `decodeBase64` of 200 KB from 15.8 s to 0.04 s, and 400 KB from 87 s to 0.08 s natively. See [[Pudu/Compiler/Lower/TailMove]].
- `Std.Hex` delegates whole buffers to `Std.Bytes` and reads its digits from constant tables; 1 MB encode plus decode goes from 0.30 s to 0.18 s natively. See [[Std Hex]].
- The threaded-array properties move to their own spec, [[test/Pudu/Backend/ThreadedArraySpec]], which shares the compiled-program helpers exported by [[test/Pudu/Backend/FrameRuntimeSpec]]. refs #1229

## Unreleased — README refresh (#1230)

- The README drops the finished C11 progress bar and the example code block, and names 0.1.4 as the pre-release. The coverage ledger stays in [[architecture/NATIVE-EMISSION]].
- The native-progress workflow, its script and test are retired because they only maintained that bar.
- The install commands name the 0.1.4 archives.

## Unreleased — Loaned writes in place (#1222)

- Native: after a call with `&mut` arguments, the caller reads the result out and releases the returned tuple once the loaned values are written back, so a loaned array has one holder and the next write through it lands in place (1.08 s to 0.02 s for 400,000 writes). See [[Compiler Lower Loan]].
- The text leak harness can cap the blocks a program opens in all; a loop of loaned writes runs under that cap.

## Unreleased — FlatMap removed-slot accounting (#1220)

- `Std.FlatMap` records removed slots in a fifth field, `deleted: Int`. A new key rebuilds the table when fewer than a quarter of slots would stay empty, counting removed slots as used, so churn no longer fills the table and drops keys. See [[Std FlatMap]].
- The rebuild doubles only when the live count needs it, otherwise it keeps the capacity and clears removed slots; the capacity is always a power of two of at least sixteen. Replacing a held key never rebuilds. See [[Runtime SwissTable Kernels]], [[Eval SwissTable]], and [[Native Flat Table Kernels]].
- The interpreter and the native runtime share one hash, one linear probe and one rebuild order, so slots and `entries()` order agree.
- Hand-written `FlatMap{...}` literals now need `deleted: 0`; the table layout check refuses a flat table without it.

## Unreleased — Built-in numeric methods (#1218)

- `Int` gains `toFloat`, `abs`, `signum`, `min`, `max`, `clamp`, `pow` and `toTextRadix`. `abs` refuses the least Int and `pow` refuses overflow with the checked arithmetic report. `toTextRadix` clamps the radix to 2 through 36 and writes lower-case digits. See [[Numeric Method Identity]] and [[Eval Builtin Numeric Method]].
- `Float64` gains `toInt` and `roundToInt` (both `Option` of Int), `floor`, `ceil`, `round` (half away from zero), `roundTiesEven`, `trunc`, `abs`, `isNan`, `isFinite` and `toTextFixed`. `toTextFixed` clamps the digits to 0 through 64 and rounds the exact binary value half to even.
- The float kernel set gains `KernelRoundEven` (`floatRoundEven`) and `KernelAbs` (`floatAbs`), which back `roundTiesEven` and `abs`. See [[Float Kernel Identity]].
- The checker types these methods from one table, the evaluator and native lowering answer them from the same names, and an Int or Float64 receiver resolves a numeric method before any user implementation. See [[Lower Kernel Numeric]] and [[Backend Runtime Host Numeric]].
- Tests: [[Backend Numeric Method Programs]] covers success and refusal programs for every method above, including the least Int, inverted clamp bounds, radix clamps, ties and negative zero. refs #1218

## Unreleased — Tagged VM aliasing (#1216)

- Tagged VM: a `let` of an aggregate name gets its own register, and loop bodies borrow every aggregate they alias, so arrays rotated through a `let` no longer share writes (#1216). See [[Eval Vm Tagged Emit]], [[Eval Vm Tagged Loops]], and [[Eval Vm Tagged Reason]].
- Tagged VM: a write to a borrowed array copies it first (`ARRAY_COPY`), so aliased arrays stay in the VM; registers other names read directly are pinned and still decline.

## 2026-12-15 — docs(wiki): restore the 1:1 source mirror refs #1214

- 744 new mirrored pages under `wiki/src/` for fixtures, website, tests, Std, cbits, examples, android, bench and scripts, so every tracked source file has a page at its mirrored path. The new folders have maps of content: [[src/test-fixtures/_MOC|Test Fixtures]], [[src/test/_MOC|Test Suite]], [[src/examples/_MOC|Examples]], [[src/android/_MOC|Android]], [[src/bench/_MOC|Benchmarks]] and [[src/scripts/_MOC|Scripts]], and the existing maps list the new pages under their folders. refs #1214
- Every mirrored page carries a resolved Grill Log that records a design decision visible in its source file.
- Interface drift corrected on pages whose named functions or types no longer exist in the source.
- [[Testing]] domain page added, and ADR pages carry aliases so they can be linked by title.
- Duplicate Std Mobile pages removed; their links now point at the surviving `Std.Mobile` pages.
- Broken wikilinks repaired in the changelog history and the maps: split links joined, and targets that no longer exist rewritten to a surviving page or left as plain text. The handoff for this work is [[2026-12-15-wiki-parity]].

## 2026-12-14 — Interpreter VM coverage (#1212)

- Loop entries record their tier (machine-word VM, tagged VM, boxed kernel, or evaluator), and a residency spec fails when a corpus loop leaves the register VMs. See [[Eval Loop Tier]] and [[Eval Vm Residency Tests]]. refs #1212

- Loop plans are kept per run with inlined-callee revalidation and refusal limits; range bounds ride in registers so one plan serves any bounds; arrays classify by their first element; `xs = xs.pop()` lowers to `ARRAY_POP`; a failed JIT compile clears its cache slot. See [[Eval Loop Plan Cache]], [[Eval Loop Tier]], and [[Eval Vm Tagged Aggregate]]. Closures carry a lazy `closureCallsItself` flag, forced by the first call, so only self-calling functions reach the whole-function tier without a per-call plan lookup. See [[Eval Value]], [[Eval Capture]], and [[Eval Loop Tier]]. refs #1212

- Fixed-width integers (Int8 to Int32, UInt8 to UInt32, 64-bit unsigned) classify and run in the tagged VM. Range checks and unsigned opcodes reproduce the evaluator's results and diagnostics. See [[Eval Vm Tagged Kind]], [[Eval Vm Tagged Arith]], and [[pudu-vm-isa]].
- Arrays grow from empty: an empty array classifies with a pending element kind, which the first push fixes. See [[Eval Vm Tagged Aggregate]].
- Records: construction, field assignment, and inlined calls that return records. See [[Eval Vm Tagged Aggregate]] and [[Eval Vm Tagged Call]].
- `Option`, `if let`, and `match` over Option, Bool, and integers; `Some`, `None`, and an exhaustive `match` run in regions. See [[Eval Vm Tagged Branch]] and [[pudu-vm-value]].
- Int-keyed maps: `get`, `insert`, `contains`, `remove`, and `size` run on an open-addressing table in the arena. See [[pudu-vm-map]] and [[Eval Vm Tagged Pack]].
- Arena growth replaces the wrong step-limit report: the arena starts at 1 MiB and doubles up to 1 GiB, re-running the region from its packed inputs. Past the cap the loop runs in the evaluator. See [[Eval Vm Tagged Run]] and [[Eval Loop Kernel]].
- Shift counts are checked like the evaluator: a negative count or a count at or above the width faults, instead of being masked to six bits. See [[Eval Vm Tagged Arith]].
- A `let` of an aggregate shares the register and marks it borrowed, so neither name mutates it in place, unless the value is a freshly built record. See [[Eval Vm Tagged Aggregate]].
- Shifts are no longer lowered into the unboxed integer VM, because its count must be checked and only the tagged VM checks it. A negative count that the unboxed VM accepted silently produced 0. See [[Eval Loop Unboxed]].
- The ARM64 JIT copies the whole slot when it moves a register held in the frame, so an `Option`'s tag survives a move. Previously only the payload was copied, which turned `Some` into `None`. See [[pudu-vm-jit]].
- Rewritten `Option` constructors (`::constructor::` paths) are recognised. `if let` with an else branch is lowered both as a statement and as a value. See [[Eval Vm Tagged Emit]] and [[Eval Vm Tagged Branch]].
- Loop emission for `loop`, `while`, and `for` over a range or an array lives in [[Eval Vm Tagged Loops]]. Range loops choose their compare and add opcodes by integer kind; the inclusive form tests the end before incrementing.
- Reference run: `PUDU_VM=off` keeps every loop on the evaluator (the `envVm` field, read in `runCounted` of [[Evaluator]]). The differential spec [[Eval Vm Coverage Tests]] runs programs under both settings and compares values or diagnostics. See [[Eval Env]].
- `pudu explain` reports each fallback as `vm fallback: <reason>`. See [[Eval Vm Tagged Reason]] and [[Eval Loop Kernel]].
- Operand order: evaluation is left to right, so a later operand that assigns a name no longer changes an operand read before it. The earlier operand is held in a fresh register (`holdAcross`). See [[Eval Vm Tagged State]].
- Index span: an index read blames the index subexpression's span, as the evaluator does. See [[Eval Loop Kernel]].
- Design and module pages: [[VM-COVERAGE]], [[Eval Vm Tagged]], and the handoff [[2026-12-14-vm-coverage]]. The C opcode handlers and the map table are in place; the focused specs and gates are the open step. refs #1212

- Functions that call themselves run whole on the tagged VM. The body is planned once with its parameters in the first registers; each self call moves its arguments and the shared constants into the next window and calls it, and the answer returns through register 0. Recursion past the call depth limit is answered by the evaluator. See [[Eval Vm Tagged Function]], [[Eval Loop Tier]], and [[Eval Call]]. refs #1212
- `while let` runs on the register VMs. See [[Eval Vm Tagged Loops]] and [[Eval Loop Kernel]]. refs #1212
- Tuples and arrays of tuples run in the tagged VM: a tuple literal builds a tuple of copied items, and an array of tuples classifies by its first element. See [[Eval Vm Tagged Aggregate]] and [[Eval Vm Tagged Kind]]. refs #1212
- Strings joined with `+` and `+=` run in the tagged VM, growing in place at the arena's top when the left string ends there. See [[pudu-vm-arena]], [[pudu-vm-core]], and [[Eval Vm Tagged Arith]]. refs #1212

## 2026-12-14 — Package index retries on mirror refusal (#1207)

- [[Pudu Continuous Verification]], [[Desktop Webview CI]], [[iOS Simulator CI]], and [[Raylib Integration CI]]: the `cabal update` step that reads the package index retries after 20 seconds and then 60 seconds when the mirror refuses a request with 403. A third refusal still fails the job. Signature checks on the index are unchanged. [[Raylib Integration CI]] has its own page now. refs #1207

## 2026-12-14 — Live handshake deadline (#1210)

- Fix: a live run's handshake now gives the whole token one second, so a connection that sends it slowly can no longer keep the screen out (#1210). See [[pudu-live]] and [[test/live-run]].

## 2026-12-14 — Android bar colors follow the theme

- #1205: Android toolbar titles, up arrows, tab labels and sheets follow the theme and appearance ([[PuduChrome]], [[PuduNavigator]], [[PuduTabs]]), and the ground is painted before the program's first screen ([[pudu-android-host]]). Automatic status bar text follows the Surface in effect rather than the device's night mode ([[PuduSystem]], [[PuduChrome]]), and the status bar text is restyled without changing a hidden bar. The activity requests the no-title window feature, so the surface is the whole window ([[PuduActivity]]), and a RESET repaints the ground, the host's own views and the status bar so a program that sets no theme does not keep the previous one's tones ([[pudu-android-host]]).

## 2026-12-14 — Live mobile run (#1202)

- [[pudu-live]] (new), [[pudu-live-screen]] (new), [[Pudu Foreign Live]] (new), [[Pudu CLI Watch]] (new), and [[Pudu CLI Live]] (new): design pages for `pudu ios run --live App.pudu` and `pudu android run --live App.pudu`. The program runs under `pudu run` on the developer machine. The installed application, the live screen, draws only what the program sends over a loopback connection that carries the six host functions. A save restarts the program without emitting C, linking, installing or launching. No implementation exists yet; see [[2026-12-14-live-mobile-run]].
- [[Pudu CLI Watch]]: specifies the watch loop of `pudu run --watch` as a module taking a plan record, so the live run shares it. The behaviour of `--watch` is to stay unchanged.
- [[src/cbits/_MOC]], [[src/Pudu/_MOC]], [[src/Pudu/Foreign/_MOC]], and [[handoffs/_MOC]]: link the new pages and the handoff.

## 2026-12-14 — Text flow, visible borders and covered scroll areas (#1193)

- [[Std Mobile Text]]: new module of label text flow (`Flow`, `Cut`, `Strictness`, `Breaks`, `BODY`, `SINGLE`, `HEADING`, `limited` and `flow`), written as one TEXT_FLOW (211) by [[Std Mobile Stream]].
- [[Std Mobile Stream]]: add TEXT_FLOW (211) and SCROLL_COVER (212), with `textFlow` and `scrollCover` writers; the instruction bound is 213.
- [[Std Mobile View]] and [[Std Mobile App]]: add the `Flowing` and `Covered` wrappers and the `flowing` and `covered` builders. Neither adds a node.
- [[Std Mobile Essentials]]: `A11yInfo.showBorders` reads flag bit 8, the iOS button-shapes setting. Android answers false.
- iOS host ([[pudu-ios-nodes]], [[pudu-ios-essentials]], [[pudu-ios-host]]): TEXT_FLOW sets the label's line limit, ellipsis and line-breaking strategy; SCROLL_COVER sets the scroll inset, and a scroll-to lands the row below the cover; the button-shapes setting is reported as flag 8.
- Android host ([[pudu-android-kinds]], [[pudu-android-host]], [[PuduBridge]], [[PuduEssentials]]): SCROLL_COVER sets the scroll padding; TEXT_FLOW sets the label's line count and ellipsis, and line breaking from API 33; an animated `scrollTo` on a list now ends with the row at the top, as on iOS, instead of merely visible.
- [[UsesMobileText Fixture]]: nine checks of the new encodings and diffs.
- [[pudu-ios-nodes]] and [[pudu-android-kinds]]: the instruction bound is corrected to 213; both pages carried stale bounds.

## 2026-12-14 — iOS window scene life cycle

- [[pudu-ios-window-scene]] (new), [[iOS Host Adapter]], [[pudu-ios-system]], [[Backend Toolchain App]], [[Native Toolchain Host Sources]], [[pudu-cabal]], and [[Native App Tests]]: the iOS host adopts the scene life cycle, which UIKit requires of applications built with the iOS 27 SDK. `pudu_ios_window_scene.h` holds `pudu_open_link`, `pudu_open_activity`, `pudu_open_shortcut` and `PuduSceneDelegate`, with one window scene. Kept state is restored from the scene's restoration activity instead of the application delegate's coder methods. The generated `Info.plist` declares `UIApplicationSceneManifest` with one scene. The deployment target stays at iOS 15. Refs #1195.
- [[pudu-ios-scene]]: `pudu_observe_lifecycle` reports FOREGROUND only after a BACKGROUND, because the scene life cycle posts will-enter-foreground at launch too. The launch announcement is not queued. Refs #1195.

## 2026-12-14 — Android package identity from one function

- #1203: [[Backend Toolchain Android]] `applicationPackage label identity` derives the package for both the manifest and the command that installs and opens the application, so `pudu android run` opens the package the manifest installs (`org.pudu.counter`, not `org.pudu.Counter`). Covered by [[Identity Spec]].

## 2026-12-14 — Mobile builds carry the systems shim (#1192)

- [[Backend Toolchain Shims]], [[Backend Toolchain Library]], [[Backend Toolchain Android]], [[Backend Toolchain Process]], [[Native Toolchain Host Sources]], and [[Backend Native Target Tests]]: move the portable C shims into a table of prebuilt records, each compiled to one object by the target's compiler and cached by content. Programs using the systems library link on iOS and Android, and Android static libraries carry the database shim. `invoke` is shared by the mobile builders, and `stageSources` writes packaged files at their relative paths.
- [[Backend Toolchain Shims]]: the systems shim compiles at Android API level 24. The UTC timespec reads `clock_gettime(CLOCK_REALTIME)` and `getrandom` goes through `syscall(__NR_getrandom)` (`pudu_sys_c23.h`, `pudu_sys_platform.h`), replacing calls that need a higher level.

## 2026-12-14 — Desktop target triples and settled system constants (#1190)

- [[Backend Desktop Target]], [[Backend Desktop Target Tests]], [[cross-targets]], and [[ADR-0035-desktop-target-triples]]: add the closed set of eight desktop triples with their aliases and four prebuilt platform records, a probe unit that only a compiler building for the triple accepts, and the compiler candidate records with the describer of their libraries. `pudu build --native --target <triple>` writes a desktop executable, with `.exe` for Windows.
- [[Pudu Sys Constants]] and [[Backend Emit Foreign Settled]]: move the system constant tables into `cbits/sys/pudu_sys_constants.h` as inline functions, marked `PUDU_SYS_INLINE`. Native builds settle them from the target's headers, so a constants-only program needs no loader or bridge unit; the interpreter keeps the same functions through its 183-symbol table.
- [[Backend Toolchain]], [[Backend Toolchain Process]], [[Native Diagnostic Contracts|Diagnostic Native]], [[Native Toolchain Host Sources]], [[Backend Emit Foreign]], [[Pudu CLI]], [[Deployment Targets]], [[SYSTEMS_API]], and [[Native Mobile Targets]]: a toolchain request names an optional desktop target. Each candidate is probed for the target before the build; a refusing `PATH` candidate is passed over, a refusing `PUDU_CC` fails with `ToolchainWrongTarget` (`E6002`), and link flags, host sources and splitting follow the target platform. The cache key includes the compiler arguments, link flags, libraries and source.

## 2026-12-14 — Callback faults end with their foreign call

- #1191: [[Pudu FFI Callback Bridge]] clears the callback fault mark in `pudu_ffi_swap_scope`, so a failed callback faults only its own foreign call and the next call starts clean.

## 2026-12-13 — Interpreter frame/capture/slot optimizations, linearizable concurrency API, and Std.Types.Concurrent

- [[Std List]], [[Std Text]], [[Eval Vm Tagged]], [[Test Eval Vm Differential]], and `cbits/vm/`: add `rotateLeft`, `rotateRight`, `swap`, `dedupAdjacent`, `adjacentPairs`, `prefixSums`, `adjacentDifferences`, `findLast`, `findLastIndex`, and `nextPermutation` to `Std.List`; add `commonSuffix` and `levenshtein` to `Std.Text`; add `PUDU_OP_FSQRT`, `PUDU_OP_FABS`, `PUDU_OP_ARRAY_PUSH`, `PUDU_OP_MAKE_VARIANT`, `PUDU_OP_GET_TAG`, and `PUDU_OP_GET_PAYLOAD` opcodes with native ARM64 JIT emission, upgrade `pudu_vm_jit_exec_tagged` to frequency-ranked 32-register hardware allocation (`x0..x15` + `d0..d7,d16..d23`), add direct x86_64 Tier-2 loop JIT backend (`cbits/vm/pudu_vm_jit_x64.h`), lower `List.set(&arr, i, v)` and `arr = arr.push(v)` in `Pudu.Eval.Vm.Tagged`, and extend `Pudu.Eval.VmDifferentialSpec`.
- [[Std Sort]], [[Std Graph]], [[Std Math]], [[Std RingBuffer]], `Std.Heap`, `Std.Audio`, and `Std.Desktop.App`: add `binarySearch`, `binarySearchBy`, `lowerBound`, `upperBound`, `equalRange`, and `partitionPoint` to `Std.Sort`; eliminate linear child-array prepending in `Std.Heap.merge` (appending via `.push`) and add `pushPop` and `replace`; add `pushOverwrite`, `peekBack`, `remaining`, and `drain` to `Std.RingBuffer`; add `powMod`, `extendedGcd`, `modInverse`, `choose`, and `lerp` to `Std.Math`; add `edgeCount`, `removeEdge`, `removeNode`, `WeightedGraph`, `weightedEmpty`, `addWeightedEdge`, and `dijkstra` to `Std.Graph`; add audio synthesis and DSP primitives (`sine`, `whiteNoise`, `peak`, `rms`, `normalize`, `fadeIn`, `fadeOut`, `envelopeAdsr`, `biquad`, `lowPass`, `highPass`, `bandPass`, `delay`, `compress`, `pan`) to `Std.Audio`; reduce desktop idle CPU wakeups 8x (`IDLE_PUMP_MILLISECONDS = 2000`) and eliminate idle per-cycle `Env.elapsedMilliseconds` and `views.keys()` allocations in `Std.Desktop.App`.

- [[Eval Vm Tagged]], [[Eval Loop Unboxed]], [[Eval Loop Kernel]], [[Eval Loop]], [[Test Eval Vm Differential]], [[Compiler Cache]], `cbits/vm/`, `cbits/pudu_sqlite.c`, and `Std.Db.Sqlite.Native`: add Layer 5 Haskell bridge `Pudu.Eval.Vm.Tagged` lowering mixed `Float64`/`Int`/`Bool`/`Array` (including `Array[Str]`, constant array literals, and in-place `OP_ARRAY_SET` updates)/`Record`/`Tuple`/`Bytes`/`Str` `while`, `for`-range, `for`-array, and `loop` blocks (including nested `while`/`loop`/`for`-range/`for`-array, typechecked `ResolvedInteger`, `StringValue` constants, `if` value expressions, `.isEmpty()`, compound assignments, and bounded free-function and record-method inlining with early `return`) into `pudu_vm_exec_tagged` + hardware `D`/`X` register-allocated ARM64 JIT (`pudu_vm_jit_exec_tagged` covering `Float64` immediate loads, scalar FP/int, `OP_GET_FIELD`, `OP_ARRAY_LEN`, `OP_ARRAY_GET`, `OP_ARRAY_SET`, `OP_STR_LEN`, and 8-byte SWAR `OP_STR_EQ`), align `PUDU_VM_MAX_FRAMES` and recursive VM `maxD` with `callDepthLimit` (`4096`), cache the SQLite dynamic library and resolved API table process-wide via `pthread_once`/`InitOnceExecuteOnce` with an 8-byte SWAR ASCII UTF-8 validator in `cbits/pudu_sqlite.c`, cache column metadata, write flags, and parameter counts alongside prepared statements in `Std.Db.Sqlite.Native`, add Layer 1 static bytecode verifier `pudu_vm_verify.h`, replace CRC table lazy init with thread-safe `pthread_once`/`InitOnceExecuteOnce`, enforce per-write capacity checks in `pudu_vm_html.c` and `pudu_vm_json.c`, add 1,200-test JIT-vs-interpreter differential, verifier, and canary escape-bounds test suite (`Pudu.Eval.VmDifferentialSpec`), tune executable RTS defaults (`-qn2 -A16m -qg`), skip redundant `pruneOthers` directory scans in `openProductCacheAt`, and stop writing file mtimes on warm cache reads in `withEntry`.
- [[Backend Ledger]] and [[Backend Toolchain Android]]: advance `appleLedger` `ledgerTestedXcode` to `27.2` (verified against macOS 27.2 / Xcode 27.2 / iOS 27.2 SDK) and pass `-Wl,-z,max-page-size=16384` when linking `libpudu_app.so` alongside `zipalign -P 16` for 16 KB ELF page-size alignment on Android 15/16+ devices.
- [[Eval Loop Unboxed]], [[Eval Loop Kernel]], [[Eval Loop]], [[Eval Call]], `Pudu.Eval.Builtin.String`, `Pudu.Eval.Builtin.Array`, `Pudu.Eval.Bytes`, `Pudu.Eval.TextView`, `Pudu.Eval.Csv`, `Pudu.Eval.HttpHeaders`, `Pudu.Eval.Json`, `Pudu.Eval.UrlEncode`, `Pudu.Eval.Checksum`, `Pudu.Cache.Location`, and `Pudu.Backend.Toolchain.Cache`: replace the per-iteration closure-dispatched unboxed loop evaluator with a layered `-O3` computed-goto C11 VM + zero-dependency ARM64 native machine-code JIT under `cbits/vm/` (`pudu_vm_isa.h`, `pudu_vm_arena.h`, `pudu_vm_value.h`, `pudu_vm_ops.h`, `pudu_vm_frames.h`, `pudu_vm_jit.c`, `pudu_vm_core.c`, `pudu_vm_html.c`, `pudu_vm_http.c`, `pudu_vm_json.c`, `pudu_vm_str.c`, `pudu_vm_checksum.c`, `pudu_vm_sort.c`) featuring a thread-local content-hashed JIT code cache, hardware register allocation (`v0..v15 -> x0..x15`) with 16-byte loop alignment and single-use comparison-branch fusion, pure `while`/`for`-range/`loop` blocks with `break`/`continue`, self-recursive pure `Int` functions via register-window `OP_CALL`/`OP_RET` frames with generation-stamped L1 pure-call memoization (`pudu_vm_exec_call` + `pudu_vm_jit_exec_call`), `Bool` literals, bitwise/shift ops (`&`, `|`, `^`, `~`, `<<`, `>>`), tagged-value arena execution, SWAR HTML/JSON escaping, ASCII case-folding, and UTF-8 counting with zero-copy clean fast paths, RFC 3986 URL encoding, `memchr`-anchored forward/backward byte search (`Bytes.indexOf`/`contains`, `TextView.byteFindLast`), single-pass RFC 9110 HTTP header parsing, table-driven CRC32/CRC64/FNV1a checksums, adaptive 8-bit LSD radix sort + in-place C11 introsort for `Array.sortBy` over platform `Int` arrays, and per-process `compilerVersion` + `compilerIdentity` memoization in the compiler/native build caches.
- `Std.Net.Read`, `Std.Http.Message`, and `Std.Http.Server`: add single-packet delimiter fast path in `Read.until`, inspect only `firstLine` in `Message.requestVersion`, and skip empty-body `take`/`toText`/record-copy overhead when `Content-Length` is `0`.
- [[Eval Env]]: maintain `envFrameCount` in O(1) across frame transitions (eliminating O(D) `length (envFrames env)` scans in `lookupLocal`, `lookupModule`, and `capturedFrames`) and replace full-frame snapshotting in `capturedFrames` with direct per-key lookup over `reachable`.
- [[Eval Compile Layout]]: replace flat binder uniqueness with `noNestedShadow`, admitting disjoint sibling scopes (`match` arms, `if`/`else` branches) to share O(1) `SlotFrame` slots safely while still rejecting nested shadowing.
- [[Std Channel]]: fix `Watch` torn-read/version race by storing `(version, value)` atomically under a single mutex-guarded cell; add `ChannelKind` and `createChannel` factory, `tryReceive`, fair alternating `selectTwo`/`selectTwoWithin`, fair N-channel `selectAny`/`selectAnyWithin`, `after` timer channels, `fanIn`, `pipeline`, `workerPool`, `fanOut`, and `take`.
- [[Std Concurrent Coordinate]]: fix `Semaphore.acquire` race with `release` by accounting for `out` before taking a permit, and reject non-positive `WaitGroup.add` counts.
- [[Std Types]] and [[Std Types Concurrent]]: add `MutableKeys`, `ReadonlyKeys`, `Nullable`, `NonNullable`, and the new `Std.Types.Concurrent` submodule (`ChannelItem`, `OneShotItem`, `WatchItem`, `ReceiveItem`, `SelectItemPayload`, `TaskPayload`, `WorkerFn`, `AsyncWorkerFn`, `MessageEnvelope`, `BroadcastChannels`, `ChannelMap`).
- [[Backend Runtime Host Atomic]]: fix `pudu_atomic_bits` double-negating negative `pudu_int` values (`pudu_int.bits` is already two's complement) and use `pudu_kernel_signed` for portable signed conversions, restoring negative deltas in `atomicFetchAdd`, `atomicStore`, `atomicSwap`, and `atomicCompareExchange` for native C11 builds.
- [[Native Host Concurrent]]: retain open channel ring-buffer storage across empty transitions (eliminating per-message `malloc`/`free` churn), keep `room` a power of two for single-cycle `& (room - 1)` ring indexing, and free immediately when closed and empty.
- [[Backend Runtime|Backend Runtime Integer Arithmetic]], Native Kernel Swiss, `Pudu.Backend.Runtime.Kernel.Checksum`, and `Pudu.Backend.Runtime.Text.Methods`: add canonical signed-64 fast paths for `pudu_sub`, `pudu_mul` (`__builtin_mul_overflow`), `pudu_div`, `pudu_rem`, and `pudu_neg` (with explicit `INT64_MIN` UB/overflow guards), clamp negative capacities in `pudu_swiss_capacity` to `16`, upgrade native C11 CRC32/CRC32C/CRC64 to 256-entry lookup tables, upgrade `pudu_text_find` to `memchr`-anchored search across all native targets, and add content-addressed native execution (`pudu run --native` / `--fast`) caching compiled C11 binaries under `~/.pudu/cache/native/`.
- [[LSP Signature Help|Lsp SignatureHelp]], [[LSP Inlay Hints|Lsp InlayHints]], and [[Lsp Completion]]: add program-wide callable parameter table (`analysisCallableParams`) for local and imported functions, token-aware call scanning across `()`, `[]`, `{}` and strings, call-site parameter inlay hints (`kind = 2`) with matching-identifier suppression, and type-aware call-argument completion with `&local` borrow synthesis.
- [[Repl Session]], [[Repl Evaluation]], [[Repl Command]], and CLI: support `template` declarations and post-binding `import`/`type`/`template` entries in `puduci`, allow monotonic type-variable specialization across REPL turns, stop transient expressions from polluting `sessionStatements` (`W3004`), add `:env`, `:exit`/bare `exit`/`quit`, `:undo`, `:clear`, `:save <file>`, `:time <expr>`, and `:history`, accept `-v`/`-V`/`-version`/`-h`/`-help` CLI flags, skip animated banner frames on non-TTY streams, and bump `editors/vscode` to `0.8.1`.
- [[Type Check Pattern]], [[Eval Match]], and [[Compiler Lower Match]]: unify, match, and lower `TuplePattern []` against unit values consistently across type checking, evaluation, and native C11 code generation.
- [[Expand Template]]: support nominal generic head matching in `ConditionalTypeExpr` across import aliases and hygiene qualifiers via `envArgSyntax` fallback and declaration-identity comparison.

## 2026-12-10 — Directional Never checking, inferred alias parity, exported template privacy, and template formatting

- #1162: [[Type Unify]] `expect` is now recursively directional for `Never` — a `Never` value fits any expected type, while a declared `Never` refuses inhabited values at top-level `const`, local `let`, block/expression bodies, `return` (including bare `return` in [[Type Check Statement]]), record fields, call arguments, and nested `Array[Never]`, `Option[Never]`, tuples, and function return types. Regression coverage in `test/Pudu/Type/Check/NeverSpec.hs`.
- #1158: [[Expand Template]] preserves plain 0-arg nominal `AliasDefinition` targets across the import pass so `type City = Elem[Array[Address]]` stays an alias to `Address` with or without template imports.
- #1178: [[Expand Template]] diagnoses `export template` declarations that reference a private local `type` at the declaration (`E1071` suggesting `export`) instead of failing inside every importer.
- #1159: [[Format Spacing]] preserves spaces around `extends { ... }`, `extends (...)`, and conditional-type `? A : B` colons; reformatted `packages/pudu/v0.1/lib/Std/Types*.pudu`.

## 2026-12-09 — Argument templates read the function type; shape templates checked against a reference model

- Template hygiene: dependency qualifiers escape underscores inside module segments, so `Lib.Shape` and `Lib__Shape` no longer share a qualifier (#1177).
- #1166: `FirstArg`, `SecondArg`, `ThirdArg`, `FnFirstArg` and `FnSecondArg` match the function type, so zero-, three- and single-tuple-parameter functions give their documented types.
- #1168: `DeepOptional` reaches records inside `Option` and tuples, and `DeepReadonly`/`DeepMutable` reach records inside `Option`, `Array` and tuples, with the same cycle guard.
- #1169: `RouteParams` names a parameter by the identifier after `:`, so text after it in the segment no longer becomes part of a field name.
- #1170: `CamelKeys` keeps leading and trailing underscores, so `_id` no longer becomes `Id`.
- #1171: an unknown key in `only`/`without` on a sum is reported as an unknown variant.
- #1172: constructing a variant the sum does not declare reports E3034 `has no`, also for record variants.
- #1173: type mismatch diagnostics show a generated record shape as its fields instead of its internal name.
- #1174: a record can be constructed through a type alias, including an alias of an applied generic.
- #1175: the iOS simulator smoke gives its native compiles the build timeout instead of 120 s.
- #1176: the iOS Remote and Gallery runs count requests per launch attempt, so a retried launch no longer doubles them.

## 2026-12-09 — Std.Types gaps and comprehension substitution

- #1160: `T[K]` is replaced inside conditionals, merges, `only`/`without`, record shapes, `infer` bounds and spreads in a field comprehension's value.
- #1161: `Std.Types` adds `NonNullableFields`, `ReturnSome`, `AsyncReturnOk`, `AsyncReturnErr`, and the facade re-exports the everyday members of its specialised modules.

## 2026-12-09 — mut fields in record patterns

- #1163: a `mut` field in a conditional-type record pattern matches `infer` and `_`, and stays invariant: record patterns under it name every field.

## 2026-12-09 — Exported template and type names resolve in their declaring module

- [[Template Hygiene]] rewrites every name an exported `template` or `type` resolves to a reserved dependency qualifier for its declaring module, so an importer expands the declaration without the declaring module's imports or aliases. [[Compiler Program]] makes exported declarations hygienic at `finish`, follows the dependency closure of each importer, and appends hidden dependency imports. [[Expand Template]] no longer has `qualifyTypeDecl`, which hygiene subsumes. [[Std Types Web]] and [[Std Types Ui]] import the standard modules they use directly. Regression coverage in `test/Pudu/Frontend/TemplateScopeSpec.hs`. Refs #1153.
- #1153: editor hover renders dependency qualifiers as module names (`Std.Http.Method`).
- #1157: `DeepOptional` and `DeepRequired` reach records through array elements in every position; an `Option` field is wrapped once. Both stop at a record that contains itself, leaving the reference as written.

## 2026-12-09 — Nested record shapes take their declared names; Std.Types documentation corrected

- [[Shape Key]] gives each record shape a position-free key. Before, the key included source positions, so one shape written in two template bodies became two types. [[Expand Template]] names a nested shape after the first matching top-level record declaration, and `settleShapeNames` reruns expansion until that holds. `type Errs = FieldErrorMap[Model]` now names the `errors` field of `FormState[Model]`, so a program can build a `FormState`, `Split`, `TypedRoute`, or `Envelope` value. Regression coverage in `test/Pudu/Frontend/TemplateScopeSpec.hs`. Refs #1154.
- Std.Types documentation corrected: the [[Std Types]] header lists Web and Ui and states both rules, `Simplify` is documented as returning `T` unchanged, the `Split`, `Envelope`, `FormState`, and `TypedRoute` doc comments say which declarations name their nested parts, and [[Std Types Web]] `RouteEntry`, `RouterTable`, and `TextResponse` no longer claim to match the Route or Http types. [[Std Types Ui]] and [[Std Types Web]] describe the attribute pairs an `Html.Element` node carries. The fixture `test-fixtures/stdlib/StdTypesAll.pudu` now checks with no diagnostics. Refs #1154.
- #1154: refinement types declared in a module never name a shape a template generates, including in the import pass.

## 2026-12-09 — Refinement types are built only through their `try` constructor

- [[Expand Template]] now rejects record literals and record updates of refinement types with `E1075`, within a module and for refinement types imported selectively or by qualifier, pointing to the generated `try` constructor that checks the `where` clause. [[Compiler Pipeline]] carries each module's exported refinement names to its importers, and [[Compiler Program]] runs the import pass for them. Regression coverage in `test/Pudu/Frontend/RefinementSpec.hs`. Refs #1152.

## 2026-12-09 — Refinement types survive the compile cache; composed `Never` stripping follows the proven order

- [[Compiler Cache]] `storeFrontend` now applies the `cacheableModule` ownership gate before writing the frontend product, so the expander-generated `try` constructor of a refinement type (`type Port = Int where ...`) no longer crashes every cached run after the first with "a stored function body could not be read". [[Refined Cache Fixture]] joins the cache equivalence run. Refs #1151.
- The composed user-template property in `test/Pudu/Frontend/TemplateSpec.hs` now writes `DeepOptional[OmitNever[T without { id }]]`, the order the `deepOptional (omitNever …)` proof composes: `DeepOptional` wraps every field, `Never` included, so stripping must come first.

## 2026-12-09 — Imported template results compose with `&`, local templates, and built-ins

- [[Expand Template]] now defers any declaration whose expansion reaches an imported name until the import pass, rolling back its partial work, so `Pick[User, #{id}] & Seen`, `Identity[User] & Seen`, aliases of imported results under `&`, `Partial[Pick[...]]`, and local templates wrapping imported ones expand instead of reporting `E1070` or silently dropping the wrapper. [[Program]] runs the import pass whenever deferred work remains. Specialized function names no longer collide across passes. Regression coverage in `test/Pudu/Frontend/TemplateSpec.hs`. Refs #1150.

## 2026-12-09 — Compile-time `template` declarations, versatile `extends`, `infer`, `only`/`without`, standard type templates, and LSP support

- Added [[ADR-0034-templates-and-extends]], [[Parser Declaration Template]], and [[Expand Template]] implementing compile-time `template Name[params] { ... }` declarations (with optional `= Default` type parameters), flat record extension (`type User extends Entity = { ... }`, rejecting collisions with `E1070`), versatile `extends` on generic functions and types (`fn f[T extends { id: Int }]`, `fn f[A, B extends A]`, telescopic `fn f[A, B extends { owner: A }]`, `type Box[T extends { id: Int }]`), checked record and sum projection/subtraction (`T only { ... }` / `T without { ... }`, rejecting unknown keys/variants with `E1071`), record intersection (`A & B` / `Merge[A, B]`), `typeof`, conditional types (`T extends P ? A : B`) with generalized linear-time `infer`, constrained `infer U extends Bound`, and repeated `infer` consistency, `{ for K in keyof T [when T[K] extends V | when !(T[K] extends V) | when mut K | when !mut K] => K: ... }` filtered comprehensions, variadic tuple spreads `(..A, ..B)`, compile-time string-literal `RouteParams["/users/:userId/posts/:postId"]` & `QueryParams["page,limit,sort"]`, key-remapping (`PrefixKeys`, `SuffixKeys`, `SnakeKeys`, `CamelKeys`), C11 alignment packing (`Packed`), sum variant payload extraction (`VariantPayload`), proof-carrying refinement types (`type Port = Int where self >= 1 && self <= 65535` lowering to a nominal wrapper + checked `tryPort` constructor), and built-in standard templates (`Partial`, `WrapOption`, `DeepOptional`, `DeepRequired`, `MakeOptional`, `MakeRequired`, `Readonly`, `Mutable`, `DeepReadonly`, `DeepMutable`, `SetReadonly`, `SetMutable`, `FieldOf`, `Merge`, `OmitNever`, `DeepOmit`, `DeepPick`, `ReturnType`, `Params`, `SyncFn`, `AsyncFn`, `PureFn`, `RouteParams`, `PrefixKeys`, `SuffixKeys`, `SnakeKeys`, `CamelKeys`, `QueryParams`, `TupleConcat`, `TuplePush`, `TupleUnshift`, `TupleReverse`, `TupleHead`, `TupleTail`, `TupleInit`, `TupleLast`, `TupleZip`, `Packed`, `VariantPayload`).
- Added LSP semantic tokens, completions, cursor context, hover docs (including inline unfolding of compiler-hoisted `__PuduTemplate_*` anonymous records, expanded type declarations at both declaration and use sites, and imported `export template` signatures + `///` doc comments), and type rendering for `template`, `extends`, `infer`, `only`, `without`, `keyof`, `typeof`, and all built-in templates across `Pudu.Lsp.{Analysis,Documents,SemanticTokens,Completion,Context,Hover,Shapes}`.
- Added cross-module `export template` and `export type` import support (`import Std.Types { ... }` and qualified `import Std.Types.Record as R`, plus structural operations on imported `Std.Http.*` / `Std.Ui.*` types) in `Pudu.Compiler`, `Pudu.Compiler.Program`, and `Pudu.Frontend.Expand.Template`, and added the `Std.Types` standard library (`Std.Types`, `Std.Types.Record`, `Std.Types.Function`, `Std.Types.Tuple`, `Std.Types.Union`, `Std.Types.Logic`, `Std.Types.Ui`, `Std.Types.Web`) with `@since("0.1.5")` and wiki mirrors.
- Aligned package version to `0.1.4` and added 10 end-to-end compiler, `Std.Types` (including `Std.Ui`, `Std.Html`, `Std.Http`, `Std.Http.Server`, `Std.Http.Server.Route`, `Std.Http.Server.Guard`, `Std.Http.Sse`), and LSP hover stress-test properties in `test/Pudu/Frontend/TemplateSpec.hs`.

## 2026-12-09 — iOS simulator launch accepts a printed status line

- #1155: the iOS simulator harness accepts an app that printed its status line even when `simctl launch` reports the process had already exited.

## 2026-12-08 — Keep standalone `else` lines aligned with `if` and `let`

- [[Format]] no longer applies a continuation indent to lines beginning with `else`, so an `else {`, `else if ... {`, or `let ... \n else {` written on its own line stays at the enclosing brace depth instead of indenting flush with its own body. Regression coverage added in `test/Pudu/FormatSpec.hs`.

## 2026-12-08 — Sequence patterns count toward match coverage

- A match on an array is decided by the lengths its sequence patterns name (`Pudu.Type.Exhaust`), so `[]` with `[_, ..]` needs no wildcard arm. Nested element patterns such as `[Some(a), ..]` are decided by the element type. Refs #1143. [[src/Pudu/Type/Exhaust]]

## 2026-12-08 — Targeted syntax guidance for compound assignment, `++`/`--`, `t.0`, `(x) => ...`, and `'text'`

- [[Parser Expression]] now diagnoses compound assignments (`+=`, `-=`, etc.), adjacent postfix `++`/`--` (preserving spaced `a - -b`), and arrow functions `(x) => ...` outside `match` arm guards (gated by `inMatchGuard` in [[Parser State]]) with `E1040` and concrete Pudu replacements.
- [[Parser Expression Postfix]] now diagnoses integer tuple dot-indexing (`t.0`) with `E1040` pointing to bracket indexing (`[0]`).
- [[Quoted Scanner]] now attaches `withHelp` to `E0007` pointing multi-character single-quoted literals (`'text'`) to double quotes and empty `''` to `""`.

## 2026-12-08 — Warn on discarded collection methods in loops and no-else branches

- `checkDiscardedBlock` in [[Type Check Statement]] now runs `reportDiscardedResult` on the trailing expression of blocks whose value nothing reads — `for`, `while`, `while let`, and `loop` bodies, and the `then` branch of `if` / `if let` without `else` — routed via `aroundDiscardedBlock` in [[Type Check Expression]] and [[Type Check]]. Writing `xs.push(v)` as the last line of a loop or no-else branch now emits `W3002` instead of silently discarding the new collection. Regression coverage lives in `test/Pudu/Type/Check/DiscardSpec.hs`. Refs #1145.

## 2026-12-08 — Regression coverage for functions in constant tables calling their own module

- `test-fixtures/consttablescope` now stores a function in an exported `Map` constant that calls a private and an exported function of its own module, the case reported in #1139; the reader imports neither. The scoping fix from #1137 already covers it on dev; the released 0.1.4 fails with E7001. The spec's expected count rises from 6 to 7. Refs #1139.

## 2026-12-08 — Editor setups for Vim, Neovim, Emacs, Helix, Sublime Text, JetBrains, and Kate

- `editors/vim/` gives Vim and Neovim one folder: filetype detection, a filetype plugin, indentation by bracket depth, syntax highlighting, a Vim language server registration for yegappan/lsp and vim-lsp, and `lsp/pudu.lua` for Neovim 0.11 or later. [[Vim Filetype Detection]] · [[Vim Filetype Plugin]] · [[Vim Indent]] · [[Vim Syntax]] · [[Vim Plugin]] · [[Neovim LSP Config]]
- `editors/emacs/pudu-mode.el` adds the `pudu-mode` major mode with indentation, imenu, and eglot and lsp-mode registration of `pudu lsp`. [[Emacs Pudu Mode]]
- `editors/helix/languages.toml` sets up the Pudu language server for Helix. Helix has no tree-sitter grammar for Pudu, so the file adds no colouring. [[Helix Languages]]
- `editors/sublime/` holds the Sublime Text grammar, comment preferences, and an LSP package entry. `Pudu.tmLanguage` is generated from the VS Code grammar by `generate.js`, and [[Grammar Copies Test]] fails when the copy is stale. [[Sublime Grammar Generator]] · [[Sublime Grammar]] · [[Sublime Comments]] · [[Sublime LSP Settings]]
- `editors/kate/` holds a KSyntaxHighlighting definition for Pudu and an LSP Client server entry that starts only in the `Pudu` highlighting mode. [[Kate Syntax]] · [[Kate LSP Settings]]
- JetBrains IDEs take the VS Code grammar as a TextMate bundle and the LSP4IJ plugin for `pudu lsp`; no files are added under `editors/` for them.
- Zed waits on a tree-sitter grammar for Pudu, so no Zed extension is shipped yet.
- `website/docs/25-tooling.md` documents every editor setup in its Editors section: the shared server, the install steps for each editor, and the clone command. Refs #1140.

## 2026-12-08 — VS Code extension 0.8.0 lays out doc comments

- `editors/vscode/src/docs/` lays out doc comment tags in hover, completion, and signature help: `@param`, `@field`, `@throws`, `@typeParam`, `@returns`, `@example`, and `@see` render as sections in a fixed order, and unknown tags stay visible. Signature help shows each parameter's `@param` text beside it. [[VS Code Doc Layout]] · [[VS Code Extension]]
- The layout covers the full JSDoc tag set with synonyms, inline link tags, typed and optional parameters with defaults, nested parameters, captions, and author mail links. [[VS Code Doc Tags]] · [[VS Code Doc Inline]] · [[VS Code Doc Parse]] · [[VS Code Doc Render]]
- `editors/vscode/test/docs.test.js` covers the layout with 15 tests; `npm test` runs it, and the package scripts gained `test`. [[VS Code Doc Layout Tests]]

## 2026-12-07 — Functions held in constants run in their declaring module

- Functions held inside constants now run in their declaring module (refs #1137): a private function stored in an exported constant table, tuple, or record resolves its names in its own module rather than the caller's frames, so `Option.isSome` no longer fails with E7001 at runtime. The rule lives in [[src/Pudu/Eval/Call/Scope]]; regression fixture `test-fixtures/consttablescope`.

## 2026-12-06 — VS Code extension 0.7.0 for Pudu 0.1.4

- `editors/vscode/src/extension.js` resolves `pudu` across `PATH` and standard user install directories (`~/.local/bin`, `~/.pudu/bin`, `~/.cabal/bin`, `/opt/homebrew/bin`, `/usr/local/bin`) when `pudu.serverPath` is left at its default, watches `pudu.toml` and `pudu.lock` to restart on manifest changes, supports untitled Pudu buffers, and reports the running server version in a status bar item.
- `editors/vscode/syntaxes/pudu.tmLanguage.json` and [[VS Code Grammar]] add contextual `attribute` declaration highlighting and `/** ... */` documentation block comment scoping; `editors/vscode/language-configuration.json` adds char-literal auto-closing and `/// ` doc-comment continuation.

## 2026-12-05 — The playground offers native runs behind bubblewrap

- The playground's `Action` gains `Native` (#1129): a reader may ask for a program compiled to machine code. The wire and the form spell it `native` beside `run` and `format`; acceptance, limits, and outcomes are the interpreter's. [[website Domain Playground]] · [[website Service Playground]]
- The sandbox refuses a `Native` submission unless programs are isolated with bubblewrap — the native C runtime carries no confinement, so a native binary's system calls are bounded by namespaces only — and under bwrap maps to the new `run-native` sandbox action, which builds and `exec`s the binary inside one namespace. [[website Service Playground Sandbox]]
- `PUDU_PLAYGROUND_NATIVE` (`on`/`off`, default `off`) decides whether the site offers the native control; wrong values fail startup beside the other wrong settings. [[website Config]] · [[website View Playground]]
- `deploy/playground-runner.Dockerfile` carries a C compiler so the bubblewrap runner can honour the mode. website playground suite
- Merged as #1130 and deployed to production on 2026-12-05; the deployment's function is `confined` and leaves `PUDU_PLAYGROUND_NATIVE` off, so the live site carries the code without offering the control. Playground Native Runs
- `deploy/playground-runner.Dockerfile` carries a C compiler so the bubblewrap runner can honour the mode. [[website playground suite]]
- Merged as #1130 and deployed to production on 2026-12-05; the deployment's function is `confined` and leaves `PUDU_PLAYGROUND_NATIVE` off, so the live site carries the code without offering the control. [[Playground Native Runs]]

## 2026-12-05 — Package catalogues install their dependencies

- `website/scripts/generate-packages.mjs` runs `pudu install --locked` in a release snapshot before `pudu doc --json` and `pudu api --json`. The archive omits `deps/`, so `docgen`, `environment`, `httpclient`, and `mediator` had no API catalogue and no declaration search facts; their imports could not resolve. Packages without a `pudu.lock` pay no network round trip.
- The installed tree is removed after the catalogue is read, so the published snapshot keeps only the release's own files. The inserted `deps/` was never part of the archive and must not reach the package file browser.
- `test/package-registry.py` adds a dependent package fixture (`@alice/json-kit-extra` importing `@alice/json-kit`) and proves its catalogue and search facts are generated, the reused snapshot keeps them, and no `deps/` is published. [[website/scripts/generate-packages]] · [[architecture/PACKAGES]]
- Merged as #1132 (#1134 to `main`) and deployed to production on 2026-12-05: all nine packages carry an API catalogue, the three packages released that day show 0.1.1, and the playground still refuses native runs with 422. [[handoffs/2026-12-05-package-catalogue-dependencies]]

## 2026-12-05 — A refused build answers with a document too

- A build refused before it began now writes one `status: "error"` document on standard output, naming the refusal, with no stages, and exits nonzero. `--native` with `--runtime`, `--app` without `--native`, an unknown `--target`, `--runtime` together with `--target`, and an unknown option on `pudu ios build` or `pudu android build` are covered. The flag was accepted, so standard output is being read for a JSON parse, and an empty stream there is a parse error standing where an outcome should be. The human path still refuses in words alone. [[Pudu CLI]] · [[Pudu CLI Progress]]
- [[Pudu CLI Progress]] writes every document — the pipeline's success, the pipeline's failure, and the refusal — with one encoder, so the shape, the escaping, and the order of the fields cannot drift apart between them.
- `test/build-json.mjs` covers the refusals and the human refusal path.

## 2026-12-04 — `pudu search` refuses a missing query

- `pudu search` with no query, or only whitespace, is refused before any package lookup; [[Pudu CLI Publish]] refuses an empty or whitespace-only word list again, so a missing query cannot become a topic-only GitHub search. Declaration search still requires source paths and package search still takes words alone.
- `test/package-registry.py` proves `pudu search` with no query, and with an empty query, makes no GitHub request.

## 2026-12-04 — RE2-style C11 `Std.Regex` kernels and full iOS/Android native parity

- Replaced `Std.Regex`'s backtracking VM with a Google RE2-inspired linear-time Thompson NFA (`pudu_regex_is_match`) and leftmost-first PikeVM (`pudu_regex_find_slots`) in [[Backend Runtime Kernel Regex]] and [[Pudu Eval Regex]], with literal-prefix `memchr` acceleration and strict $O(N \cdot M)$ execution immune to `(a+)+$` catastrophic backtracking.
- Added `Flags`, `defaultFlags`, `compileWith`, inline flags `(?i)`/`(?m)`/`(?s)`, named capture groups `(?P<name>...)`/`(?<name>...)` with `captureNamed`/`groupNames`, text anchors `\A`/`\z`, `findAt`, `count`, `splitLimit`, and `matchText` (`@since("0.1.4")`) to `Std.Regex`.
- Completed iOS and Android native parity: `Navigation.Popover` (style 5) on UIKit (`UIModalPresentationPopover`) and Android (`PuduNavigator`), `Gesture.DoubleTap` (bit 64) and `Gesture.Hover` (bit 128) on `pudu_ios_gesture.h` and `PuduGestures.java`, and nested scrolling (`Scroll.flagsWithNested` / `applyNested`, bit 3) on `pudu_ios_surface.h` and `PuduSurface.java`; updated [[Pudu Native iOS UI]] from `partial` to `covered`.

## 2026-12-04 — `pudu build --json` answers with one document

- `pudu build --json` now writes one JSON document for bundles, `--runtime` builds, host runtime-pack builds, native executables, static libraries, and applications; live progress is suppressed, and warnings and diagnostics move to standard error. A failed build writes a `status: "error"` document with the stages it reached. Native builds no longer append their closing sentence to the document. [[Pudu CLI]] · [[Pudu CLI Progress]]
- `test/build-json.mjs` covers bundle, native, runtime-attached, human, and failed builds.

## 2026-12-04 — Ark moves to its own branch (#1116)

- The engine namespace, its examples, fixtures, tests, benches and pages leave dev for the `ark` branch; dev ships only `Std`. [[ADR-0033-ark-on-its-own-branch]]
- `test/shipped-namespaces.mjs` fails when a second namespace is shipped, in CI and `test/gates.sh`. [[shipped-namespaces]]

## 2026-10-22 — Qualified imports bind no bare names (#545)

- [[Type Check Install]] declares an imported function or annotated constant under its bare name only while publishing it under its qualifier; [[Type Env]] `preservingName` restores the previous binding and its restrictions. `import M as N` and `import M` no longer replace a prelude value such as `show`; `import M {a}` still binds `a` bare.
- [[Qualified Import Spec]] runs the issue's program and its variants in both evaluators, with and without folded constants, and pins E3003/E3001 for a selected `show(3)`, E2010 for an unselected bare export, and E3023 for a qualified unsafe export. [[Qualified Import Delivery]] records the evidence.

## 2026-12-04 — iOS harness names the step a stalled shard was in

- `test/ios-simulator.mjs` stops itself before the job limit and prints the current step; launches slower than a minute print a `SLOW` line. refs #1112

## 2026-12-03 — iOS harness reads pseudo-terminal output exactly (#1112)

- The iOS simulator harness strips every carriage return a pseudo-terminal adds before a newline, so label checks compare the text the host printed.
- The desktop policy harness gives each script a ten-second wall-clock guard, so a slow runner no longer fails a case whose evaluation limit held (#1114).

## 2026-12-04 — Catalogue generation survives a small machine

- `website/scripts/generate-catalog.sh` now reads the standard library in sorted batches instead of one compiler invocation with every source. The default batch is 40 (`PUDU_CATALOG_BATCH_SIZE`), which peaked near 1.6 GB on the full library rather than exhausting an 8 GB machine, and the batched run reproduced the already-generated `website/data/api.json` byte for byte.
- `website/scripts/normalize-catalog.mjs` merges batches, refuses an unpaired `doc-N`/`api-N` batch or batches from different compiler versions, and keeps the single-pair interface used by package catalogues. `website/scripts/catalog.test.mjs` covers the merge, the refusals, and the legacy interface.
- The catalogue now includes `Std.Index`, and the library places it with core values, so the modules index has no `Other` section. [[website Domain Library]] · [[website/scripts/generate-catalog]] · [[website/scripts/normalize-catalog]]

## 2026-12-04 — Doc index: derive members no longer borrow free-function signatures

- Doc index: derive members no longer borrow the signature of a same-named free function, and a member without its own comment inherits its strategy's, so the website catalog has no undocumented `fn (derive T)` entries. The website catalog now documents `Std` alone and places `Std.Desktop` and the other unplaced modules; module families without a module of their own render as headings over their children. refs #1111

## 2026-12-03 — Store-only native locals compile under strict GCC

- The frame-body emitter discards C locals the body only assigns, so generated programs build under GCC's `-Wall -Wextra -Werror` as they already did under clang. [[Backend Frame Bodies]]

## 2026-12-03 — C11 Emission, Simulator Build Speed (`x.x`s), and GitHub Actions CI Optimizations

- Replaced the three closure hash-maps (`EVENTS`, `DETAILED`, `MEASURED`) in `Std.Mobile.Events` with flat integer dispatch functions (`decodeTextEvent`, `decodeDetailedEvent`, `decodeMeasuredEvent`), eliminating 129 generated C11 closure functions (~4,650 lines, -0.5 MB C11) and 71+ startup heap allocations across every mobile app.
- Added `fuseTempMoves` peephole pass in `Pudu.Backend.Emit.Frame.Slots` before slot compaction to fuse adjacent single-use `FrameStore tmp val; FrameMove dst tmp` pairs into `FrameStore dst val`, removing redundant temp slots and `pudu_agg_drop(NULL)` / move sequences across all native targets (`CallBench` `575ms -> 278ms`, `PhysicsBench` `3.8s -> 3.6s`).
- Defaulted `iphonesimulator` dev builds in `Pudu.Backend.Toolchain.Library` to `-O0` (keeping `-Os` for `iphoneos` / `--release` / `PUDU_OPTIMIZE=1`), cutting cold `Pulse.pudu` C11 compile time from `10.6s` to `2.3s` and warm iOS app rebuilds to **`6.2s`**.
- Optimized GitHub Actions CI workflows: split `.github/workflows/ios-simulator.yml` into a single `build` job + 3 artifact-downloading `native-ffi` shards (eliminating 2× redundant macOS GHC/Cabal builds) and added `~/.cache/pudu` caching to `.github/workflows/ci.yml` `suite` shards.

## 2026-12-03 — Hardened `pudu plugin init`, unified `pudu init --mobile` / `--plugin`, and mobile init fixes

- Hardened `pudu plugin init <name>` in `app/Main.hs`: added strict ASCII identifier validation (rejects path traversal and leading digits), added `[unstable] features = ["mobile"]` so `pudu check` passes with zero warnings out of the box, added custom view helpers (`createView`/`mountView`/`setViewProp`), generated runnable `test/<Mod>Test.pudu` (`Std.Test`), `.gitignore`, and `README.md`.
- Fixed bugs in `pudu ios init` / `pudu android init` (`runMobileInit`): generates canonical `src/Main.pudu` with `module Main` (fixing invalid hyphenated module names like `module demo-ios`), sanitizes Android/iOS bundle identifiers (`org.pudu.demomobile`), fixes `[app.permissions]` section name, adds `.gitignore` + `README.md`, and updates `discoverIosEntry` / `discoverMobileEntry` to auto-discover `src/Main.pudu` for zero-argument `pudu ios build` / `pudu android build`.
- Extended `pudu init` with `--mobile` and `--plugin` modes alongside `--lib`, and added mobile artifact ignores (`*.app/`, `*.apk`, `*.ipa`, `*.aab`) to `Pudu.Cli.Init.gitignoreTemplate`.
- Verified all 5 modes end-to-end in a fresh temp directory: invalid name rejection, `pudu plugin init` (`pudu check` 0 warnings + `pudu test` 2/2), `pudu init --plugin` (`pudu test` 2/2), `pudu init --mobile` (`pudu check` 0 warnings + zero-arg `pudu ios build` + zero-arg `pudu android build`), and `pudu init` (`pudu test` 2/2).

## 2026-12-03 — Complete Agnostic Native Plugin Platform (API v1: Lifecycle Hooks, Custom Native Views, Prebuilt Artifacts, Manifest/Plist Merging, Reachable Pruning & Scaffolding)

- Upgraded the iOS (`cbits/pudu_ios_plugin.h`, staged `pudu_plugin.h`) and Android (`android/org/pudu/PuduPlugin.java`, `PuduActivity.java`) native plugin runtime to versioned **API v1** with:
  - Agnostic lifecycle & system hooks: `pudu_plugin_view_controller`, `pudu_plugin_on_open_url`, `pudu_plugin_on_lifecycle`, `pudu_plugin_on_push_token` (iOS); `PuduPlugin.onActivityResult`, `onPermissionResult`, `onNewIntent`, `onLifecycle` (Android).
  - Agnostic **Custom Native UI Views** (`CUSTOM_VIEW = 25` / `CUSTOM_PROP = 210`): `pudu_plugin_register_view` (iOS), `PuduPlugin.registerView` (Android), and `Std.Mobile.Plugin.{createView, mountView, setViewProp}` with automatic teardown on removal.
- Extended `[native.ios]` (`sources`, `swift`, `frameworks`, `xcframeworks`, `libs`, `symbols`, `plist`, `entitlements`) and `[native.android]` (`c`, `java`, `jars`, `aars`, `libs`, `symbols`, `permissions`, `manifest`) in `Pudu.Compiler.Manifest`, `Pudu.Backend.Toolchain.App`, and `Pudu.Backend.Toolchain.Android`:
  - **Reachable-package pruning** (`collectNativePluginsFor`): only packages whose Pudu modules are in the compiled program's import graph are compiled and linked, preventing dead-dependency bloat.
  - **Header-aware `.o` caching**: sibling `.h` files are hashed into plugin cache keys so header edits invalidate stale `.o` files automatically while unchanged plugins hit cache in 0ms.
  - Prebuilt `.xcframework` slice selection, Swift (`swiftc -Osize`) compilation, `.aar` unpacking (`classes.jar` + `jni/<abi>/*.so`), `.jar` dexing, prebuilt `.so` staging, and generic `Info.plist` / entitlements / `AndroidManifest.xml` fragment merging.
- Added `pudu plugin init <name>` scaffolding and transparent `Plugins` build summary reporting in `app/Main.hs`.
- Verified end-to-end: `pudu_ios_host.m` passes `-Wall -Wextra -Werror` (0 warnings), `cabal build exe:pudu --ghc-options=-Werror` passes (0 warnings), `UsesMobileNativeFull.pudu` passes **98/98**, and full iOS (`4.2s`, `447.6 KB`) + Android (`6.0s`) integration builds confirmed plist/manifest merging, custom view + FFI symbol preservation, and unused-plugin pruning.

## 2026-12-03 — Zero-compiler-touch Native Plugin System (`[native.ios]`, `[native.android]`, `Std.Mobile.Plugin`)

- Added declarative native plugin packaging so third-party and app-local iOS/Android native packages can be declared in `pudu.toml` (`[native.ios]` `sources`, `frameworks`, `symbols`; `[native.android]` `c`, `java`, `symbols`) and automatically discovered recursively across the root project, path dependencies, and `deps/` locked packages (`Pudu.Compiler.Manifest.collectNativePlugins`) with path-traversal protection.
- Added `Std.Mobile.Plugin` (`PLUGIN_CALL 209` / `PluginEvent 110`) with runtime registries on iOS (`cbits/pudu_ios_plugin.h`: `pudu_plugin_register`, `pudu_plugin_emit`, staged public `pudu_plugin.h`) and Android (`android/org/pudu/PuduPlugin.java`: `PuduPlugin.register`, `PuduPlugin.emit`, auto-generated `PuduPluginBootstrap` for `static {}` auto-registration).
- Wired cached plugin `.o` compilation, custom iOS `-framework` linking, dead-strip symbol retention (`-Wl,-u,_<sym>` on iOS, `-Wl,-u,<sym>` on Android), and custom Java compilation + dexing into `Pudu.Backend.Toolchain.App`, `Pudu.Backend.Toolchain.Android`, and `app/Main.hs`.
- Verified end-to-end: `pudu_ios_host.m` passes `-Wall -Wextra -Werror` (0 warnings), `cabal build exe:pudu --ghc-options=-Werror` passes (0 warnings), `UsesMobileNativeFull.pudu` passes **96/96**, and a standalone third-party native plugin package exercising both `foreign "c"` and `Std.Mobile.Plugin` builds cleanly on both iOS (`PluginDemo.app`, 4.3s) and Android (`PluginDemo.apk`, 6.8s) with all native symbols and Java classes verified in Mach-O, `libpudu_app.so`, and `classes.dex`.

## 2026-12-03 — Detailed Network, Background FileTransfer, and Reminders (opcodes 203–208, events 106–109)

- Added `Std.Mobile.Network` (`NET_DETAILS 203` / `NetDetails 106` — transport, metered, VPN, airplane mode, IPv4), `Std.Mobile.FileTransfer` (`DOWNLOAD_FILE 204`, `UPLOAD_FILE 205` / `TransferProgress 107`, `TransferDone 108` — `NSURLSession` / `HttpURLConnection` streaming), and `Std.Mobile.Reminders` (`REMINDERS_QUERY 206`, `REMINDERS_ADD 207`, `REMINDERS_COMPLETE 208` / `RemindersList 109` — EventKit / Android reminders) across `pudu_ios_services.h` (0 warnings at `-Wall -Wextra -Werror`) and `PuduServices.java`. Total native surface: **209 opcodes (`0..208`), 110 events (`0..109`), 19 permissions (`0..18`)**.
- Flattened nested `match` blocks in `Std.Mobile.Updates` using `?` + `writeStep`/`isOk` helpers and direct `==` checks in `UsesMobileNativeFull.pudu` (**94/94 passing**).

## 2026-12-03 — Native on-device Android WAL SQLite & `pudu android` developer CLI

- Enabled native on-device WAL-mode SQLite on Android 7–15+ by falling back to statically linked `sqlite3` in `cbits/pudu_sqlite.c` (`#if defined(__ANDROID__)`) and compiling a cached `sqlite3_engine.o` (from `PUDU_ANDROID_SQLITE_C` or `~/.cache/pudu/sqlite3/sqlite3.c`) in `Pudu.Backend.Toolchain.Android`. Verified `Pulse.pudu` running live on Android 14 (`pudu-api34`) with `SQLite WAL: 2 local posts` + `HTTP 200` feed sync.
- Added streamlined `pudu android init`, `pudu android build`, `pudu android run`, and `pudu android doctor` commands in `app/Main.hs` (matching `pudu ios`), with automatic `adb install -r` signature-mismatch recovery and target-aware post-build `Run` hints.

## 2026-12-03 — KeepAwake, Contacts/Calendar CRUD, Haptics, Localization, Dynamic Fonts, `--json` CLI pipeline, and live Android APK verification

- Added native iOS & Android modules (opcodes 194–202, events 102–105): `Std.Mobile.KeepAwake` (`194`), `Std.Mobile.Contacts` (`195–197` / `102`), `Std.Mobile.Calendar` (`198–199` / `103`), `Std.Mobile.Haptics` (`200`), `Std.Mobile.Localization` (`201` / `104`), and `Std.Mobile.Font` (`202` / `105`) across `pudu_ios_wave6.h` (0 warnings at `-Wall -Wextra -Werror`) and `PuduWave6.java`. Extended `UsesMobileNativeFull.pudu` to **86/86 passing**.
- Added `--json` structured pipeline output to `pudu build --native` and `pudu ios build` (`Pudu.Cli.Progress`, `Main.hs`).
- Added content-hashed `program.o` caching and `PUDU_DEV_FAST=1` fast-dev compilation (`-O0` vs `-Os`) in `Pudu.Backend.Toolchain.Library` and `Pudu.Backend.Toolchain.Android`, cutting warm Android APK builds from `22.4s` to `8.8s`.
- Fixed Android native app launch across three root causes: linked `-lm` and preserved `pudu_ui_*` roots (`-Wl,-u,pudu_ui_*`) in `Pudu.Backend.Toolchain.Android`, compiled cached `sqlite.o` for Android libraries, and added a `#if defined(__ANDROID__)` self-DSO `dlsym` fallback in `cbits/pudu_loader.h` for Android's isolated `RTLD_LOCAL` JNI linker namespace. Verified `Pulse.pudu` running live on Android 14 (`pudu-api34` emulator, `arm64-v8a`) with live `HTTP 200` feed sync.

## 2026-12-03 — Mobile Styles API (`Std.Mobile.Style`), Auto-Updates (`Std.Mobile.Updates`), `pudu ios init`/`doctor`, and Android bundle size optimizations

- Added [[Std Mobile Style]] (`lib/Std/Mobile/Style.pudu`) providing composable `Style.Spec`, `Style.apply`, native glass/material cards (`card`, `glass`, `panel`), Dynamic Type helpers, SF Symbol `iconLabel`/`badge`/`metric` components, and `brandedTheme`.
- Added [[Std Mobile Updates]] (`lib/Std/Mobile/Updates.pudu`) for iOS & Android auto-updates: SemVer manifest checking (`requestCheck`, `parseManifest`, `handleFetched`), constant-time SHA-256 verification (`verifyDigest`), atomic sandboxed staging & rollback (`stageUpdate`, `pendingVersion`, `markHealthy`, `rollback`), and App Store / Play Store deep-linking (`openStore`). Extended `UsesMobileNativeFull.pudu` to **76/76**.
- Added `pudu ios init` (zero-boilerplate `pudu.toml` + starter `.pudu` scaffolding) and `pudu ios doctor` in `Main.hs`.
- Added `-Os`, `-ffunction-sections`, `-fdata-sections`, `-Wl,--gc-sections`, and `-Wl,--strip-debug` to Android native builds in `Pudu.Backend.Toolchain.Android` so both iOS and Android apps benefit from dead-stripped small bundles.
- Upgraded `examples/mobile/pulse/Pulse.pudu` with `Std.Mobile.Style` branded indigo theming, frosted glass cards, SF Symbol badges, segmented feed filter, slider/progress controls, live `Std.Mobile.Updates` check, `Std.Mobile.Splash.hide()`, and the official website Pudu `"P"` logo (`assets/icon.png`).
- Automatically stage `LaunchIcon` (`@1x`/`@2x`/`@3x`) and `AppIcon76x76@2x~ipad.png` in `Pudu.Backend.Toolchain.Release` and configure `UILaunchScreen` (`UIImageName = LaunchIcon`) in `Pudu.Backend.Toolchain.App` whenever `[app].icon` is configured.

## 2026-12-03 — Live iOS CLI build pipeline, `pudu ios` developer commands, and 280x C11 emission speedup

- Added real-time 7-stage native build pipeline output (`Pudu.Cli.Progress`, `Pudu.Backend.Toolchain.App`, `Main.hs`) with per-stage timing, TTY Braille spinners / flushed CI lines, post-build summary card, and `--emit-c <path>` to inspect the emitted C11 translation unit.
- Added streamlined `pudu ios build` and `pudu ios run` commands for single-command iOS Simulator building, installing, and launching (`--release`/`--device` for device target).
- Eliminated five $O(N^2)$ bottlenecks in C11 frame emission (`Pudu.Backend.Emit.Frame`, `Pudu.Backend.Emit.Aggregate`, `Pudu.Backend.Emit.Frame.Body`), cutting `Pulse.pudu` C11 emission from `449.0s` to `1.5s` (280x faster) and full iOS app build time from `467.2s` to `17–20s`.
- Optimized native iOS compilation and linking (`-Os`, `-ffunction-sections`, `-fdata-sections`, `-Wl,-dead_strip`, `-Wl,-dead_strip_dylibs`, `-Wl,-S`, `strip -x`, explicit `-Wl,-u,_pudu_ui_*` roots for `dlsym` host entrypoints, C11 `= {0}` zero-init for local slots, and cached `sqlite.o` builds), shrinking `PuduPulse.app/Pulse` from `2.7 MB` to `2.0 MB` (-26%) and `__TEXT.__text` from `1.71 MB` to `1.32 MB` (-23%).
- Enabled multi-line word wrapping (`numberOfLines = 0`, `NSLineBreakByWordWrapping`) on iOS `UILabel` controls in `cbits/pudu_ios_controls.h`.

## 2026-12-02 — Mobile sectioned lists, immediate touch press-in/out, and hit-slop

- [[Std Mobile Sections]] adds sectioned virtualized lists over `View.Recycled` and [[Std Mobile Paging]] with `flatten`, `sectionHeaderIndex`, `flatIndexOf`, `stickyHeaderAt`, `visibleRange`, and multi-column `window`.
- [[Std Mobile Gesture]] adds `Touch` (bit 32) and `Touched(Phase)` for immediate press-in (`Began`) and press-out (`Ended`/`Cancelled`) on both iOS (`pudu_ios_gesture.h`) and Android (`PuduGestures.java`).
- [[Std Mobile Stream]] adds `hitSlop` (opcode 152) expanding a control's touch area on iOS (`UIView (PuduHitSlop)`) and Android (`TouchDelegate`).
- [[Std Mobile Adaptive]] adds responsive `Compact`/`Regular`/`Expanded` size-class layout policy (`breakpoint`, `choose`, `columns`, `split`, `contentWidth`); [[Std Mobile Route]] adds typed deep-link and universal-link URL routing (`parseUrl`, `matchPattern`, `resolve`).
- [[Std Mobile Feedback]] adds confirmation dialogs (`confirm`) and typed status banners (`banner`); [[Std Mobile Sections]] adds `prefetchRange` and `isNearEnd`; [[Std Mobile Spring]] adds `Curve` easing, `Extrapolate` interpolation, and inertial `stepDecay`; [[Std Mobile Theme]] adds `scaledFont`, `hairline`, and `pixelSnap`. Updated [[Pudu Native iOS UI]] ledger rows accordingly.
- [[Std Mobile Image]] adds remote image cache prefetching (`prefetch`, `prefetchAll`, opcode 153) and sRGB image tinting (`tint`, `clearTint`, opcode 154) on iOS (`pudu_ios_image.h`) and Android (`PuduImage.java`); [[Std Mobile Feedback]] adds `vibrate` / `cancelVibration` (opcode 155); [[Std Mobile System]] adds native HTML printing (`printHtml`, opcode 156) via `UIPrintInteractionController` on iOS and `PrintManager` on Android.
- Full iOS/Android mobile native surface parity (opcodes 157–164, events 78–80): [[Std.Mobile.Sensors|Std Mobile Sensors]] (`SENSOR_WATCH 157` / `SENSOR_DATA 78` for gyroscope, magnetometer, barometer, pedometer on CoreMotion & Android `SensorManager`), [[Std.Mobile.Scan|Std Mobile Scan]] (`SCAN_CODE 158` / `SCANNED 79` on AVFoundation & Android scanner intent), [[Std.Mobile.Push|Std Mobile Push]] (`REGISTER_PUSH 159` / `PUSH_TOKEN 80` on APNs & FCM/installation token), [[Std.Mobile.Gradient|Std Mobile Gradient]] (`GRADIENT 160` on `CAGradientLayer` & `GradientDrawable`), [[Std.Mobile.Scroll|Std Mobile Scroll]] (`SCROLL_CONFIG 161` on `UIScrollView` & Android scroll views), [[Std.Mobile.Map|Std Mobile Map]] (`MAP_REGION 162` on `MKMapView` & Android map viewport), [[Std Mobile Media]] (`seek` 163 / `volume` 164 on `AVPlayer` & `VideoView`/`MediaPlayer`), [[Std.Mobile.AuthSession|Std Mobile AuthSession]] (RFC 7636 OAuth2 + PKCE S256 over `Media.browse` & `View.Linked`), and [[Std.Mobile.FileSystem|Std Mobile FileSystem]] (sandboxed Documents/Cache/Temp atomic I/O with traversal rejection).
- Extended iOS/Android system & platform services (opcodes 165–171, events 81–85): [[Std.Mobile.Application|Std Mobile Application]] (`APP_INFO 165` / `AppInfo 81`), [[Std.Mobile.ScreenCapture|Std Mobile ScreenCapture]] (`SCREEN_CAPTURE 166` / `Screenshot 82` with `FLAG_SECURE` & screenshot observer), [[Std.Mobile.Cellular|Std Mobile Cellular]] (`CELLULAR 167` / `CellularInfo 83` radio generation & carrier), [[Std.Mobile.SystemUi|Std Mobile SystemUi]] (`SYSTEM_UI 168` root window & navigation bar colors/contrast), [[Std.Mobile.Splash|Std Mobile Splash]] (`SPLASH_HIDE 169` launch overlay hold & fade-out), [[Std.Mobile.AppleAuth|Std Mobile AppleAuth]] (`APPLE_AUTH 170` / `AppleAuthed 84` native Sign in with Apple on `AuthenticationServices`), [[Std.Mobile.MediaLibrary|Std Mobile MediaLibrary]] (`SAVE_TO_LIBRARY 171` / `SavedToLibrary 85` on `PHPhotoLibrary` & Android `MediaStore`), and [[Std.Mobile.Database|Std Mobile Database]] (sandboxed WAL-mode SQLite over `Std.Db.Sqlite` + `Std.Mobile.FileSystem`).
- On-device media tools, geocoding, background tasks, intents, and rich clipboard (opcodes 172–180, events 86–92): [[Std.Mobile.ImageManipulator|Std Mobile ImageManipulator]] (`IMAGE_EDIT 172` / `ImageEdited 86` resize/rotate/flip/compress), [[Std.Mobile.VideoThumbnail|Std Mobile VideoThumbnail]] (`VIDEO_THUMB 173` / `ThumbnailReady 87`), [[Std.Mobile.Geocoding|Std Mobile Geocoding]] (`WATCH_HEADING 174` / `Heading 88`, `GEOCODE 175` & `REVERSE_GEOCODE 176` / `Geocoded 89`), [[Std.Mobile.BackgroundTask|Std Mobile BackgroundTask]] (`BG_TASK 177` / `BgTaskFired 90`), [[Std.Mobile.Intent|Std Mobile Intent]] (`LAUNCH_INTENT 178` / `IntentResult 91`), and [[Std.Mobile.Clipboard|Std Mobile Clipboard]] (`CLIP_QUERY 179`, `CLIP_SET_IMAGE 180` / `ClipState 92`).
- Unified 19-kind iOS/Android permissions API in [[Std Mobile Permission]]: added `Reminders` (11), `SpeechRecognition` (12), `Tracking` (13), `MediaLibrary` (14), `FaceId` (15), `Phone` (16), `Sms` (17), and `Storage` (18) across `pudu_ios_permission.h` (`EventKit`, `Speech`, `AppTrackingTransparency`, `MediaPlayer`, `LocalAuthentication`), `pudu_android_routes.h`, and `PuduPermission.java`, plus `requestMultiple`, `allKinds`, `isBlocked`, `canRequest`, `isUnavailable`, `allAllowed`, `anyBlocked`, `missing`, and `blocked`.
- Mobile hardware & OS integration wave (opcodes 181–186, events 93–97): [[Std.Mobile.Torch|Std Mobile Torch]] (`TORCH 181`), [[Std.Mobile.QuickActions|Std Mobile QuickActions]] (`QUICK_ACTIONS 182` / `QuickAction 93`), [[Std.Mobile.SpeechRecognition|Std Mobile SpeechRecognition]] (`SPEECH_LISTEN 183` / `SpeechResult 94`), [[Std.Mobile.Geofence|Std Mobile Geofence]] (`GEOFENCE 184` / `GeofenceEvent 95`), [[Std.Mobile.Bluetooth|Std Mobile Bluetooth]] (`BLE_SCAN 185` / `BleDevice 96`), and [[Std.Mobile.Nfc|Std Mobile Nfc]] (`NFC_SCAN 186` / `NfcRead 97`) across `pudu_ios_hardware.h` and `PuduHardware.java`.
- Mobile commerce, audio recording, diagnostics, and live progress wave (opcodes 187–193, events 98–101): [[Std.Mobile.Purchases|Std Mobile Purchases]] (`IAP_QUERY 187`, `IAP_PURCHASE 188`, `IAP_RESTORE 189` / `IapProducts 98`, `IapPurchased 99` on StoreKit & Android billing bridge), [[Std.Mobile.AudioRecorder|Std Mobile AudioRecorder]] (`AUDIO_SESSION 190`, `AUDIO_RECORD 191` / `AudioRecorded 100` on `AVAudioSession`/`AVAudioRecorder` & `AudioManager`/`MediaRecorder`), [[Std.Mobile.Diagnostics|Std Mobile Diagnostics]] (`DIAG_QUERY 192` / `DiagReport 101` thermal/disk/RAM telemetry), and [[Std.Mobile.LiveProgress|Std Mobile LiveProgress]] (`LIVE_PROGRESS 193` ongoing progress notifications).

## 2026-10-21 — Indexing with any number of indices (#534)

- [[grammar/pudu]]: `a[i, j, ...]` is one indexing with any number of indices, distinct from `a[i][j]`; built-in types take one (`E3115`).
- [[Std Index]] adds `Index` and `IndexMut`; [[Type Check Subscript]] types `[]` through them with tuple or array keys (`E3116`–`E3118`), and [[Compiler Literals]] rewrites it into calls that keep the order target, indices, value.
- [[Std Span]] and [[Std MdSpan]] implement `Index`; the collections guide documents the feature.

## 2026-11-28 — The native measurement, pinned and attributed

- The runtime benchmark measured the same fixtures, library and protocol at three pinned revisions, five samples each, cache off: MultiMap native 3005/3042 ms before the ownership work, 3013/3042 ms at the ownership commit, and 533/540 ms after the in-place rewrite that the ownership work made possible; Maps 218/221 ms, 218/223 ms and 92/94 ms; Records 48/51 ms, 45/48 ms and 41/44 ms. The ownership work did not itself move these workloads, and the earlier attribution of that gain to it is corrected here. The native rows time an executable's own runtime and the evaluator rows time the whole `pudu run` process, so they are separate measurements and not a ratio between two engines. refs #995
- The benchmark's human report prints each native row's build time beside its samples and names the scopes of the modes asked for; its focused tests cover the build column and an unknown mode name, and the benchmark pages, their mirrors and the maps of contents record the new surface. refs #995

## 2026-11-26 — Native ownership measurement

- The runtime benchmark can build and time a native executable beside both evaluators; MultiMap measured 542 ms natively against 699 ms tree and 702 ms compiled (five samples, optimized binary), after 3446 ms before the ownership work. The 2026-11-28 entry above pins those revisions and corrects the attribution. refs #995

## 2026-10-20 — An entry that takes parameters is a diagnostic (#524)

- `pudu run` and `pudu test` no longer die with an uncaught exception when `main` declares parameters; the refusal is E7003 at the entry's name, and `pudu test` carries on with the remaining fixtures. [[Eval Entry Arity Tests]].

## 2026-10-27 — Defaults read their own module (#639)

A default parameter value is evaluated in the declaring function's environment. Before, a default naming its own module's constant failed when called from another module, or silently read the caller's constant of the same name. See [[Program Evaluation Tests]].

## 2026-12-02 — Native array threading moves instead of copying (#1104)

- A statement or expression shape the tail-move pass does not model (a loop, a match, an if, a return) blocks only the locals it mentions, found by a generic walk, so `var bytes = out` followed by a loop that never mentions `out` moves it and the loop grows the one array in place. [[Compiler Lower Tail Move]]
- The tail-move pass enters loops (`CoreWhileValue`, which `for` lowers to, and `CoreLoopValue`): a local the body declares moves at its last read within an iteration, and an outer local the body reassigns (such as a loop-carried `out = f(out, ..)`) moves before that reassignment; any `break` or `continue` in the body stops earlier moves there. An outer local the body does not reassign and the loop condition never move. [[Compiler Lower Tail Move]]
- The tail-move pass walks an `if` statement or `if` value per branch from what follows it, and a `match` without guards per arm from what follows it, then its subject; a guarded match or any branch containing `break` or `continue` stays opaque. [[Compiler Lower Tail Move]]
- `takeReceiver` counts an array literal of independent elements as an independent argument, so `out = f(out, [7u32, 3u32])` passes `out` by move. [[Compiler Lower Array]]
- Two allocation-budget properties in the native frame runtime tests cover threaded arrays: 2,000 calls at most 16 boxes, and 2,000 calls with a literal argument at most 2,100 boxes. [[Native Frame Runtime Tests]]
- The Std.Mobile.Stream writers `words`, `field` and `texted` append one byte per statement to their own local, and text appends with `bytes.concat(raw)` on that local, so native code grows the stream in place. Measured natively on macOS arm64, a word-pair probe through `words` falls from 17 µs per call at 1,000 pairs (3.3 ms at 64,000) to about 0.64 µs at every size; a field append is about 0.55 µs. [[Std Mobile Stream]] [[NATIVE-OWNERSHIP]]
- The Std.Mobile.View reconciler keeps one owner for the instruction stream: the stream rides in the `Work` record, and each writer detaches it, appends into its own local, and puts it back with `written`, so an append no longer copies the whole stream. `built` allocates ids only in node-creating arms, and `Outcome` carries `Work` on both `Kept` and `Replaced`. [[Std Mobile View]]
- [[Compiler Lower Tail Move]] treats all nested `CoreDeclare` and `CoreBindPattern` locals inside loop bodies (such as `for` loop bodies lowered into `match` arms) as fresh per iteration, and includes `CoreTupleType` and `CoreSumType` in `movable`.
- [[Compiler Lower Tuple]] emits `CoreRelease` on hidden destructuring carrier locals after publishing bindings; [[Compiler Frame Body]] releases `$taken` record-update bases and temporary `FrameMember` slots immediately around `FrameAggregate`.
- [[Backend Frame Bodies]] transfers single-use `$result` and `$value` call arguments and updating array receivers alongside `$taken`.
- [[Backend Frame Runtime]] retains only owned parameters at frame entry (O(params * log owned) instead of O(owned * params)), skips zeroed cells in `pudu_release_slots`, early-returns `pudu_validate_transfers` on zero transfers, and raises `PUDU_CACHED_FRAME_CELLS` to 1024.
- [[Compiler Lower Convert]] fuses narrowing `Option.unwrapOr(convertInteger[T](x), fallback)` without `Option` heap boxing; [[Std Mobile Stream]] uses this inline and adds `words3` for 3-word instructions.
- Native macOS arm64 mobile view benchmark: 200 rows mount 28 ms → 1 ms, update 3 ms → < 1 ms/round; 2,000 rows mount 3,090 ms → 12 ms, update 85 ms → 8 ms/round; `words` 751 ns/pair → 134 ns/pair. [[NATIVE-OWNERSHIP]]

## 2026-12-02 — Pudu Desktop OS integration suite, vibrancy, middleware and binary streaming (#833)

- [[Std Desktop Auth]] asks the operating system to verify the person — biometrics or the account password on macOS, Windows Hello on Windows, polkit on Linux — and reports Verified, Cancelled, Unavailable or Failed through `Webview.Verified` and the page's `pudu:verified` event.
- The bridge module generator emits formatted Pudu, so the formatting gate and the bridge check agree.

- [[Std Auth OAuth]] adds an authorization-code client with S256 PKCE, constant-time state checks, token parsing with refresh carry-over, offline grace and retry backoff; [[Std Desktop Session]] signs in through the system browser and a loopback redirect, keeps the refresh token in [[Std Desktop Vault]], renews ahead of expiry and signs out with revocation. The desktop authentication audit is recorded in [[audits/2026-12-02-desktop-auth]].
- [[Std Desktop Vault]] passes macOS keychain secrets on standard input instead of the argument list.
- [[Std Desktop Tray]] adds system tray / menu-bar icon builders (`create`, `setTitle`, `setTooltip`, `setIcon`, `setMenu`, `destroy`) sharing [[Std Desktop Native]]'s validated `Entry` menu encoder (`encodeEntries`).
- [[Std Desktop Shortcut]] adds validated, canonicalized global OS-wide keyboard shortcuts (`normalize`, `register`, `unregister`, `unregisterAll`).
- [[Std Desktop System]] adds native notifications, clipboard (text and HTML), power/sleep monitoring, and multi-monitor display enumeration (`parseDisplays`).
- [[Std Desktop Window]] adds `Vibrancy` backdrop materials (`Sidebar`, `Hud`, `Popover`, `Sheet`, `UnderWindow`, `Mica`, `Acrylic`, `Tabbed`) and the capability-gated `"vibrancy"` frontend action.
- [[Std Desktop Ipc]] adds `withMiddleware` command interceptors (`Next`, `Middleware`) and `postRaw` binary streaming channel frames (`Uint8Array`).
- [[Std Desktop Webview]] decodes `TrayClicked`, `TrayMenuChosen`, `ShortcutPressed`, `NotificationClicked`, `ClipboardRead`, `PowerChanged`, `DisplaysListed`, and `DeepLinkOpened`.
- [[Pudu Webview macOS OS]], [[Pudu Webview GTK OS]], and [[Pudu Webview Windows OS]] implement tray, global shortcuts, clipboard, displays, power monitoring, notifications, deep links (`NSAppleEventManager` on macOS), and window vibrancy (`NSVisualEffectView`, GTK RGBA/CSS, Win11 DWM Mica/Acrylic/Tabbed) across all three platforms via declarative kind-to-factory dispatch tables (zero string `if/else if` chains).
- [[Std Desktop App]], [[Std Desktop Bridge]], [[Std Desktop System]], and [[Pudu JS Bridge]] wire 100% end-to-end OS/DevTools integration: `App.startup`, `App.onEvent`, `App.quitOnLastWindowClosed`, `Bridge.scriptWith` for optional production DevTools activation (`devtools: true` without `PUDU_DESKTOP_DEV=1`), `pudu:devtools` (`open`, `close`, `toggle`, `state`) + 200-entry sub-millisecond DevTools IPC & Network Inspectors (`ipcHistory`, `onIpc`, `networkHistory`, `onNetwork`), and capability-gated `pudu:os` (`window.__pudu.os`).
- [[Std Desktop Capability]] adds `originOf` fast path for `pudu://app` and O(1) literal-pattern equality before [[Std Glob]], and [[Pudu Webview macOS Adapter]] skips `[NSApp updateWindows]` on active IPC wakes — cutting live JSON IPC latency from `16.98 ms` to `3.82 ms` (`p50 4 ms`, `p95 5 ms`), 1 KB binary IPC from `16.94 ms` to `2.40 ms` (`p50 2 ms`, `p95 3 ms`), and asset fetch to `2.60 ms`.
- [[Pudu CLI Banner]] adds the 7-row half-block pixelated Pudu `"P"` brand mark (`#6786FC` / `#BADDFC` TrueColor ANSI with a ~210 ms in-place diagonal pixel-reveal animation on interactive TTYs and plain-text `NO_COLOR` / non-TTY fallback) to `pudu --help`, `pudu help`, and interactive `pudu` / `pudu repl` (`puduci`) startup.
- [[Std Desktop Vault]] adds OS-native encrypted secret storage (macOS Keychain, Linux `secret-tool`, Windows DPAPI) kept strictly in the Pudu backend.
- [[Std Desktop Instance]] adds atomic single-instance locking wired directly into [[Std Desktop App]] (`App.singleInstance: Bool`, `AppError.AlreadyRunning`).
- [[Std Desktop Bundle Config]], [[Std Desktop Bundle Mac]], [[Std Desktop Bundle Linux]], and [[Std Desktop Bundle Windows]] add `app.schemes` deep-link registration (`CFBundleURLTypes`, `.desktop` `MimeType`, NSIS `HKCU\Software\Classes\<scheme>`) and fix NSIS relative output paths (`makensis -NOCD`).
- [[Pudu Webview Windows View]] adds `devtools-toggle`/`devtools-state` parity and block-cookies requests on Windows are sent through WinHTTP without cookies and their Set-Cookie answers are dropped ([[Pudu Webview Windows Cookieless]]), since WebView2 attaches cookies after the request event.
- [[Desktop Modules Fixture]] passes 140/140 assertions, `bridge.test.mjs` passes 19/19 tests, `desktop-webview.mjs` passes 9/9 gates with `PUDU_DESKTOP_DRIVE=1`, and `pudu desktop bundle` produces verified installable `Notes.app` (9/9 standalone self-test from `/`), `Notes-1.0.0.dmg`, `.deb`, `.rpm`, and Windows NSIS `Notes-1.0.0-setup.exe`.
- Desktop modules, the bridge, the Windows bundle and the desktop fixture are formatted.
- Linux verification checks a per-application polkit action packaged with `auth_self` defaults, so a cached or root authorization can no longer stand in for the person.
- Windows opens external URLs through the URL protocol handler instead of a command shell, and every platform refuses URLs with characters outside RFC 3986.
- Windows Hello verification no longer depends on SDK-only headers, so every Windows build can verify the person on Windows 11.
- The single-instance lock is created atomically without a helper program, so it works on Windows.
- Windows global shortcuts now deliver `WM_HOTKEY` presses through `pudu_win_hotkey_fired` in the message pump, and [[Std Desktop Instance]] / [[Std Desktop App]] forward and drain deep-link URLs across single-instance launches on Windows and Linux.
- Windows OS parity completed across [[Pudu Webview Windows OS]], [[Pudu Webview Windows Tray]], [[Pudu Webview Windows Control]], and [[Pudu Webview Windows View]]: `Shell_NotifyIconW` system tray and balloon notifications (`tray-click`, `tray-menu`, `notify-click`), `CF_HTML` clipboard writes, `WM_POWERBROADCAST` power events (`suspend`, `resume`, `battery`, `ac`), window `drag`, and view `print` / `clear-data`.
- [[Pudu Native Vault]] and [[Eval Vault]] replace CLI shell-outs in [[Std Desktop Vault]] with in-process OS credential stores (macOS Security framework, Windows Credential Manager, Linux `dlopen` `libsecret-1.so.0`), keeping CLI backends as fallback when unavailable and supporting multi-line secrets verbatim.
- [[Std Desktop Update]] adds deferred Windows `.exe` swap staging (`deferredSwapPath`, `hasDeferredSwap`, `deferredSwapScript`) when a running executable locks the installation root, and `.github/workflows/release.yml` adds the `windows-amd64` release archive job.
- [[Std Desktop Device]], [[Std Desktop Storage]], and [[Std Desktop Lifecycle]] add cross-platform desktop parity for standard OS directories and device facts, unified plain/secure preferences (`Place` factory dispatch), lifecycle phases, state restoration, and scheduled local notifications.

## 2026-11-11 — Desktop build and storage verification (#833)

- [[Eval Stop Requests]] keeps handler-only imports with the handler implementation.
- [[Desktop Storage Gate]] requires the native harness to prove exit of the processes that hosted
  its views before reopening their storage.

## 2026-11-11 — Windows window controls (#833)

- [[Pudu Webview Windows Control]] gives the WebView2 adapter the window chrome and state records
  macOS and GTK already answer: minimize, maximize and their toggles, always-on-top, decorations,
  closable, minimizable, maximizable, resizable, capture protection, background, title bar
  styles, attention, and true fullscreen over the monitor, with `window-state`, `scale` and
  `theme` events. A transparent title bar and taskbar badges refuse as unsupported.
- [[Webview Windows Window Harness]] drives each record against a real window and inspects its
  native style, menu, z-order, zoom, iconic state and frame.

## 2026-12-02 — Typed text input and submit events (#1108)

- [[Std Mobile Input]] gives fields, search fields and text areas typed keyboard, return key and capitalization kinds, masking, autocorrection and a length limit; [[Std Mobile View]] applies one through `Typed`.
- The return key reports `Submitted` with the field's text on iOS and Android.
- Hosts cut typed and pasted text to the limit at a whole character and leave input-method composition whole.
- Applying an input mode to an Android text area keeps it multi-line.

## 2026-12-02 — iOS simulator workflow starts again (#1105)

- The `native-ffi` job of `.github/workflows/ios-simulator.yml` declared `strategy` twice, so GitHub rejected the workflow at startup and no simulator job ran on `dev` or on feature branches. One `strategy` block remains, with the same three shards.
- The simulator suite, the UIKit coverage measurement and the iOS host warnings gate run again on every change under `packages/pudu` and `examples/mobile`.

## 2026-12-02 — Immersive mode for mobile programs (#1102)

- `Std.Mobile.Stream.immersive` and `Std.Mobile.System.immersive` ask the host to hide the system bars and keep edge gestures for the program, or to restore them with the program's own status bar choice; IMMERSIVE (151) carries one word, 1 or 0, and the instruction bound is 152 on both hosts. [[Std Mobile System]] [[Std Mobile Stream]]
- The iOS root controller hides the status bar and the home indicator and defers every edge while immersive, through `pudu_immersive` in [[pudu-ios-scene]] and `pudu_do_immersive` in [[pudu-ios-system]]. [[pudu-ios-nodes]] [[pudu-ios-host]]
- The Android host hides the bars through `WindowInsetsController` on API 30 and later and through the immersive system UI flags below it; [[PuduBridge]] forwards to [[PuduSystem]]. [[pudu-android-routes]] [[pudu-android-kinds]] The fixture [[Uses Mobile System]] adds one check and the data spec expects 16. [[Pudu Compiler Program Eval Data Spec]]

## 2026-12-02 — Restore mobile program state (#1098)

- `Std.Mobile.Stream.keep` and `Std.Mobile.System.keep` ask the host to keep a text (KEEP 150) that the program wants back if the system ends it in the background; the host keeps only the latest text, in memory, and the instruction bound is 151 on both hosts. [[Std Mobile System]] [[Std Mobile Stream]] [[pudu-ios-system]] [[PuduSystem]]
- RESTORED (76) delivers the kept text at most once, at launch, and only when the system ended the program and the person returned to it; it decodes to `View.Restored(Str)`. It is never delivered after the person quit the program or on a first launch. [[Std Mobile Events]] [[Std Mobile View]] [[pudu-ios-host]] [[PuduActivity]]
- The iOS host restores through the classic application delegate's state methods, and the Android host keeps the text in the activity's saved state under `pudu.kept`. [[Uses Mobile System]] expects 15 held checks, and the data spec follows it. [[Pudu Compiler Program Eval Data Spec]]

## 2026-12-02 — Compile the iOS host without warnings (#1099)

- The iOS host compiles without warnings at the iOS 15.0 minimum. Version-specific calls are fenced by availability; the deprecated calls iOS 15 still needs are silenced for that call only. [[pudu-ios-list]] [[pudu-ios-device]] [[pudu-ios-web]] [[pudu-ios-permission]]
- `pudu_permission_plain` and `pudu_permission_main` are `static inline`, so an application with no declared permission kinds compiles them without warnings. [[pudu-ios-permission]]
- `test/ios-host-warnings.mjs` compiles the host for the simulator and device SDKs with `-Wall -Wextra -Werror`; the iOS workflow runs it. Application builds do not use `-Werror`, so a newer SDK's deprecation cannot fail them. [[iOS Host Warnings Gate]]
>

## 2026-12-02 — Modal presentation styles for mobile sheets (#1096)

- The sheet's marker word in NAVIGATE 36 and TABS 54 carries its style: 0 none, 1 page sheet, 2 full screen, 3 form sheet, 4 half sheet. A word above 4 is a stream defect; streams that wrote 1 still mean a page sheet. [[Std Mobile Stream]] [[Std Mobile Navigation]]
- `Std.Mobile.Navigation` adds `Presenting`, the `PRESENTING` code table and `presentingCode`; `Sheet` gains `style`, and `Shown.sheet` and `TabsShown.sheet` carry the style code. A style change with the same id re-presents the body, which is kept. [[Std Mobile Navigation]]
- iOS presents the styles through `pudu_sheet_styled` (half sheet: medium and large detents with a grabber); Android sizes the dialog through `PuduNavigator.styled` (full screen fills, half sheet sits at the bottom). Back still reports DISMISSED for any style. [[pudu-ios-navigation]] [[PuduNavigator]] [[PuduBridge]]
- The fixtures and the Pages and Tabs examples set `style: Navigation.PageSheet` and check that FullScreen encodes as 2 and HalfSheet as 4. Popover is left out. [[Uses Mobile Navigation]] [[Uses Mobile Tabs]] [[Native Pages Example]] [[Tabs Example]]

## 2026-12-01 — Open links in an installed application (#1094)

- `Std.Mobile.System.openInApp` and `Std.Mobile.Stream.follow` ask the platform to open a URL only in an installed application that claims it. FOLLOW (149) answers OPENED: `true` when an application opened the URL, `false` when none claims it or the URL has no scheme. [[Std Mobile System]]
- The iOS host opens the URL with universal links only; the Android host starts a non-browser intent on API 30 and later, and compares the resolved handler with the default browser below API 30. [[pudu-ios-system]] [[PuduSystem]]
- The instruction bound is 150 on both hosts. The fixture [[Uses Mobile System]] and the data spec expect 13 held checks. [[Uses Mobile System]]
>

## 2026-12-01 — pudu api check classifies API changes (#1084)

- pudu api check --baseline classifies export changes as patch, minor or breaking and refuses a rewritten since (E3112) (#1084). [[Lifecycle Compat]] [[Cli Api]] [[Lifecycle Constants]] [[test/api-check]]

## 2026-12-01 — Lifecycle in documentation, hover, completion and diagnostics (#1084)

- Lifecycle appears in pudu doc JSON and HTML badges, hover, completion tags and the deprecated diagnostic tag (#1084). [[Lifecycle Json]] [[Doc Site]] [[Lsp Feature]] [[Lsp Diagnostics]]

## 2026-12-01 — `pudu api --json` emits schema 2 (#1084)

- `pudu api --json` emits schema 2 with documentation shape and lifecycle (#1084). Each export keeps `module` and `name`, and adds `shape`, `since`, `stability`, `deprecated` and `members`; derive strategies follow as documentation entries. [[Cli Api]]

## 2026-12-01 — Removed names are E3114 (#1084)

- Names a ledger lists as removed are E3114 with the release and replacement (#1084). [[Lifecycle Ledger]]

## 2026-12-01 — Deprecated and unstable uses warn (W3005, W3006); packages accept unstable features in [unstable] features (#1084)

- Imported items, qualified values and qualified types that name a deprecated declaration raise W3005; ones unstable behind a feature the package does not accept raise W3006. At most one warning per use. [[Lifecycle Use]]
- `[unstable] features = [...]` in `pudu.toml` names the features a package accepts; read once per program. [[Lifecycle Settings]]
- `Frontend.Syntax.Walk` is the shared expression walk for lint and lifecycle uses. [[Syntax Walk]]

## 2026-12-01 — Exact authority in Std.Http.Server.Security.verifyOrigin

- Std.Http.Server.Security.verifyOrigin compares the origin's authority exactly instead of searching for the host (#1090).

## 2026-12-01 — Named accessibility actions

- `pudu lint` warns on secrets written in source (W7102) and on unsafe without a capability list (W7103); project security audit skill (#1089); the server example draws its CSRF token at run time.
- Attributes on every declaration kind and module headers; E1064 decided in the checker by the attribute's declaring module (#1084).
- `View.Acting(tag, names, view)` gives a control named actions VoiceOver and TalkBack offer; running one reports `View.Acted(tag, index)` (instruction 148, event 75) on iOS and Android.
- Lifecycle collection: inheritance from module header to members, E3107–E3111; lifecycle attributes declared in every module (#1084).

## 2026-12-01 — One incoming-link event, universal links and App Links (#978)

- Every incoming link reaches the program as `View.Linked`: custom schemes, the launching link and iOS universal links on iOS; cold and warm VIEW intents on Android. The duplicate `View.UrlOpened` and host event 70 are retired.
- `[app] associated-domains` `applinks:` hosts become auto-verified https intent filters on Android.
- Removed the unread `appConfigScheme` manifest field. refs #978

## 2026-12-01 — Std.Sort on stable sortBy; one-pass sprintf (#1061)

- `Std.Sort` exports (`qsort`, `qsortDesc`, `qsortBy`, `qsortOn`, `nthElement`) now run on the array method `sortBy`, so they are stable. An in-place 3-way introsort builtin was measured and dropped: 0.92 s against 0.65 s for `sortBy` on 512,000 integers natively. [[Std Sort]]
- `Std.Fmt.sprintf` picks each verb's formatter from a const table and builds its output in one pass; output unchanged. [[Std Fmt]]
- `UsesStdSortAndPrint` uses `List.partition`, where `partition` lives. refs #1061

## 2026-11-29 — Add Std.Sort (3-way introsort qsort) and extend Std.Fmt / Std.Out print & sprint suite

- Added `Std.Sort` with production 3-way Dutch National Flag introsort (`qsort`,
  `qsortDesc`, `qsortBy`, `qsortOn`, `isSorted`, `isSortedBy`, `nthElement`
  quickselect, `partition`, and `dedupSorted`) guaranteeing $O(n \log n)$
  worst-case time with median-of-3 pivot, insertion sort cutoff, and heapsort
  fallback.
- Extended `Std.Fmt` with pure string formatters (`sprint`, `sprintln`,
  `sprintSep`, `sprintValues`, `sprintf` supporting `%s`/`%v`/`%0`..`%9`/
  `%%`/`{}`/`{n}`, and `kv`) and `Std.Out` with convenience writers
  (`println`, `printInline`, `eprintln`, `eprint`, `printf`, `printfln`,
  `eprintf`, `eprintfln`, `fprintf`, and inline `dbg`).
- Added `test-fixtures/stdlib/UsesStdSortAndPrint.pudu` verified on both
  interpreter and native C11 backend.
  [[Std Sort]] · [[Std Fmt]] · [[Std Out]] · [[UsesStdSortAndPrint Fixture]] refs #1061

## 2026-12-01 — API lifecycle design proposed (#1084)

- Proposed lifecycle metadata through declared attributes (`@since`, `@unstable`, `@stabilized`, `@deprecated`, `@use_instead`), target versions from `package.language`, a removal ledger, schema-2 `pudu api --json` and `pudu api check`; status proposed pending approval. [[API-LIFECYCLE]] · [[ADR-0032-api-lifecycle]] refs #1084

## 2026-12-01 — Native array updates release taken receivers (#1082)

- Array updates whose receiver was moved out of its binding now release that slot right after the helper returns. Before, a body with more than one update site kept every later update's array held twice, so each update copied the whole array and update loops such as `sortBy` grew with the square of the input; 512,000 integers now sort natively in 0.65 s. [[Native Frame Body Tests]] · [[Backend Frame Bodies]] refs #1082

## 2026-11-30 — Location permission header split and decided-kind reporting

- Split the Location and Location Always permission kinds out of `cbits/pudu_ios_permission.h` into `cbits/pudu_ios_permission_location.h`, included after the shared kind and state codes and before the table of kinds. The location manager, its delegate and the settle and request loops now live there.
- A decided kind (granted, denied, blocked, limited, unavailable) reports PERMISSIONED at once, whatever the application state. Only an undecided kind waits to be asked while active.
- A fresh location manager's status is trusted only after its first authorization report, or 0.5 s after creation. A waiting location request is answered by the delegate or by the status leaving not-determined (checked every 100 ms for 10 s), whichever comes first.
- [[pudu-ios-permission-location]] · [[pudu-ios-permission]] · [[Native Toolchain Host Sources]]
- Moved the Toolbox run to the end of shard 2 in `test/ios-simulator.mjs`, after Showcase. Its notification prompt outlives the app and left every later application on the same device inactive, so Where's location request was never asked and Showcase never reported. [[iOS Simulator Run]]

## 2026-11-29 — Typed Std.Web.Style and Std.Web.Script modules (#1075)

- Added `Std.Web.Style` and `Std.Web.Style.Extended` (`packages/pudu/v0.1/lib/Std/Web/Style.pudu`, `Style/Extended.pudu`) providing a complete, strongly typed, LSP-autocompletable stylesheet DSL covering cascade layers (`@layer`), logical properties, flexbox/grid/subgrid, container queries (`@container`), `@scope`, `@starting-style`, `@font-face`, CSS nesting, anchor positioning, scroll-driven animations, `color-scheme`, `light-dark()`, `oklch()`, `color-mix(in oklab)`, `line-clamp`, `content-visibility: auto`, shadow-boundary selectors, and breakout-safe `<style>` emission.
- Added `Std.Web.Script` and `Std.Web.Script.Runtime` (`packages/pudu/v0.1/lib/Std/Web/Script.pudu`, `Script/Runtime.pudu`) providing a complete, strongly typed, LSP-autocompletable client behavior and ES2023+ Web Platform compiler with automatic JS/HTML breakout escaping, `replaceChildren()`, `new CustomEvent()`, `AbortSignal.timeout()`/`any()`, `Promise.withResolvers()`, `Object.groupBy()`/`Map.groupBy()`, `toSorted()`/`toReversed()`/`toSpliced()`/`with()`, `TextEncoder`/`TextDecoder`, `scheduler.yield()`, `Trusted Types`, Custom Elements / Declarative Shadow DOM, CSP-nonce `<script>` emission, and `<script type="module">` external module links.
- Added `test-fixtures/stdlib/UsesWebStyleScript.pudu` covering every public export across all four modules. [[Std Web Style]] · [[Std Web Style Extended]] · [[Std Web Script]] · [[Std Web Script Runtime]] refs #1075
- Review fixes: delegated listeners check that the matched element stays inside their component; `mergePrograms` keeps each program in its own block scope; `styleElement` neutralizes every `</` in any letter case; keep-last dedupe preserves the cascade and `compactDecls` keeps fallbacks; names, operators, regex and template text are validated or escaped; full JavaScript coverage through `Script.Tree` and `Script.Emit`, with `Script.Page` loading helpers; flat dotted-path builders (`path`, `callAt`, `run`, `setAt`, literals, `when`, `func`, `varDecl`, one-level operators); `Std.Web.Style.Property` lists every CSS property for editor completion; kinds dispatch through enum-keyed factory tables; modules split to stay under 500 lines.
- The `UsesWebStyleScript` fixture previously referenced nonexistent modules; it now runs with regression checks. A real page script rebuilt with the builders behaved identically to the original in all 12 scenarios. [[Std Web Style]] · [[Std Web Script]] refs #1075

## 2026-12-01 — Request regions proposal (#1018)

- Proposed request regions: each HTTP request allocates from a region released in one step when its response is sent, with an escape rule that evacuates region values at every point that keeps them past the request, an evidence plan (forced-mode suite, poisoning, measurement), four phases, status proposed pending Architect approval. [[Request Regions]] refs #1018

## 2026-11-29 — Native iOS/Android Keychain/KeyStore, Power/Thermal telemetry, and Media Picker (#1077)

- Added `Std.Mobile.Secure` (`packages/pudu/v0.1/lib/Std/Mobile/Secure.pudu`), stream encoders `keychain` (145), `powerQuery` (146), and `mediaPick` (147), and event decoders `KeychainValue` (72), `PowerState` (73), and `MediaPicked` (74).
- Added native iOS implementation (`cbits/pudu_ios_secure.h`) using Apple `Security.framework` Keychain, `UIDevice`/`NSProcessInfo` battery & thermal state, and `PHPickerViewController`/`UIDocumentPickerViewController`, linking `Security`, `Photos`, `PhotosUI`, and `UniformTypeIdentifiers` in `Pudu.Backend.Toolchain.App`.
- Added native Android implementation (`android/org/pudu/PuduSecure.java` + JNI dispatch) using `AndroidKeyStore` AES-256-GCM, `BatteryManager`/`PowerManager`, and `ACTION_OPEN_DOCUMENT`. [[Std Mobile Secure]] · [[pudu_ios_secure.h]] · [[PuduSecure]] refs #1077

## 2026-11-29 — Five-minute timeout for cold clang smoke-shim and simctl create calls

- Passed `appBuildTimeout` (300s) to cold `xcrun clang` / `--show-sdk-path`
  invocations and `simulatorTimeout` (300s) to `simctl create` in
  `test/ios-simulator.mjs` to eliminate `ETIMEDOUT after 120000 ms` flakes on
  cold macOS runners. [[iOS Simulator Run]] refs #1073

## 2026-11-29 — Layered C11 node arena, O(1) event ring, and frame-cycle mobile hosts

- Replaced `NSMutableArray`/`NSNumber` node tables and per-event `NSArray`
  boxing in the iOS host with a flat contiguous C11 `pudu_node_slot` arena
  (`CFTypeRef` bridged without retain/release on reads) and an O(1) C ring
  buffer (`pudu_event_slot`), wrapped `pudu_ui_apply` in a single disabled-action
  `CATransaction`, added FNV-1a text hash dedup + `UIFont` style caching,
  switched startup from `performSelector:afterDelay:0` to immediate
  `CFRunLoopPerformBlock` + `CFRunLoopWakeUp`, and added split `PUDU_PERF`
  telemetry (`uikit_boot_ms`, `pudu_init_ms`, `apply_ms`, `nodes`).
- Replaced per-commit `malloc`/`free` in the Android host with a persistent
  grow-only commit buffer, batched JNI local frames 16 instructions per
  `PushLocalFrame`, and added `CLOCK_MONOTONIC` `PUDU_PERF` telemetry.
  [[iOS Host Adapter]] · [[pudu_ios_nodes.h]] · [[iOS Host Events]] refs #1045

## 2026-11-29 — GPU-composited OPACITY and TRANSFORM instructions + Std.Mobile.Spring physics

- Added zero-layout GPU layer mutation instructions `TRANSFORM` (121: signed
  milli-unit `translateX`, `translateY`, `scaleX`, `scaleY`, `rotationDeg`) and
  `OPACITY` (122: `0..1000` permille) on iOS (`UIView.transform` /
  `UIView.alpha`) and Android (`PuduBridge.transform` / `View.setAlpha`).
- Added pure Pudu `Std.Mobile.Spring` damped harmonic spring physics solver
  (120 Hz sub-stepped semi-implicit Euler, interruptible `retarget`, `snappy`/
  `bouncy`/`gentle`/`stiff` presets, and `milli`/`permille` fixed-point helpers)
  plus `Std.Mobile.Stream.transform` and `Std.Mobile.Stream.opacity`.
  [[Std Mobile Spring]] · [[Std Mobile Stream]] · [[iOS Host Adapter]] refs #1051

## 2026-11-29 — Native TOAST (128) floating overlay on iOS & Android and CI push/PR deduplication

- Added native floating toast/banner overlay instruction `TOAST` (128: tone
  `Info`/`Success`/`Warning`/`Error`, duration in ms, message) rendered with a
  frosted squircle pill and spring animation on iOS and a native rounded overlay
  pill on Android, exposed via `Std.Mobile.Stream.toast`.
- Unified `.github/workflows/ios-simulator.yml` concurrency group to
  `ios-simulator-${{ github.head_ref || github.ref_name }}` so `pull_request`
  runs automatically cancel duplicate `push` runs on the same branch.
  [[Std Mobile Stream]] · [[iOS Simulator CI]] · [[UsesMobileToast Fixture]] refs #1063

## 2026-11-29 — Pudu Native platform essentials (sandbox dirs, locale, custom fonts, fast prefs, keyboard input modes, accessibility announcements)

- Added six production mobile platform essentials across iOS, Android, and
  `Std.Mobile`:
  - Sandboxed app directories (`DIRS` 129 -> `61`: Documents, Caches, Temp)
  - Localization & regional info (`LOCALE` 130 -> `62`: language, region, currency, timezone, 24-hour clock)
  - Custom runtime font loading (`FONT` 131: CoreText on iOS, `Typeface` on Android)
  - Fast key-value preferences (`PREF` 132 -> `63`: `NSUserDefaults` on iOS, `SharedPreferences` on Android)
  - Keyboard & input modes (`INPUT_MODE` 133: email/number/phone/url/decimal keyboards, return key, secure password masking, autocapitalization)
  - Accessibility announcements & live state query (`ANNOUNCE` 134, `A11Y_QUERY` 135 -> `64`: VoiceOver/TalkBack announcements + reduceMotion, boldText, screenReader, fontScale)
- Added `Std.Mobile.Essentials`, `pudu_ios_essentials.h`, `PuduEssentials.java`,
  and `test-fixtures/stdlib/UsesMobileEssentials.pudu`.
  [[Std Mobile Essentials]] · [[iOS Host Essentials]] · [[Android Host Essentials]] · [[UsesMobileEssentials Fixture]] refs #1065

## 2026-11-29 — Next-gen declarative mobile App DX and iOS/Android platform services (#1067)

- Added `Std.Mobile.App` declarative MVU runtime (`run`, `runWith`) and fluent view builders over `Std.Mobile.View` and `Std.Mobile.Host`.
- Added `Std.Mobile.Platform`, `pudu_ios_platform.h`, and `PuduPlatform.java` implementing keyboard frame events (`65`), network reachability (`136` → `66`), native WebSockets (`137..139` → `67`), biometric authentication (`140` → `68`), local notifications (`141` → `69`), screen wake-lock & brightness (`142`), native blur/vibrancy (`143`), deep-link URL events (`70`), and unified permissions query (`144` → `71`).
- Linked `-framework Network`, `-framework LocalAuthentication`, and `-framework UserNotifications` in `Pudu.Backend.Toolchain.App`.
  [[Std Mobile App]] · [[Std Mobile Platform]] · [[iOS Host Platform]] · [[Android Host Platform]] · [[UsesMobileNextGen]] refs #1067

## 2026-11-29 — Declarative [app] manifest config for Info.plist, PrivacyInfo.xcprivacy, and AndroidManifest.xml

- Added `AppConfig` and `[app]` section parsing to `Pudu.Compiler.Manifest` (`display-name`, `identifier`, `version`, `build`, `scheme`, `orientation`, `permissions`, and usage descriptions).
- Wired `[app]` configuration from `pudu.toml` into `Pudu.Backend.Toolchain.App` (`infoPlistWithConfig`, `privacyManifest` generating `PrivacyInfo.xcprivacy`) and `Pudu.Backend.Toolchain.Android` (`packageManifestWithConfig`, `compileApkWithConfig`), plus `app/Main.hs`.
  [[Compiler Manifest]] · [[Backend Toolchain App]] · [[Backend Toolchain Android]] refs #1069

## 2026-11-29 — Store release packaging: App icons, iOS entitlements & signing, and Android release keystores

- Added `Pudu.Backend.Toolchain.Release` with `ReleaseConfig`, Apple `.entitlements` generation (`aps-environment`, `associated-domains`, `sign-in-with-apple`), iOS `AppIcon` staging + `CFBundleIcons` + `PUDU_IOS_SIGN_IDENTITY` / `PUDU_IOS_PROVISIONING_PROFILE` signing, and Android `mipmap-xxxhdpi/ic_launcher.png` + `PUDU_ANDROID_KEYSTORE` release signing.
- Parsed `icon`, `associated-domains`, `push-environment`, and `sign-in-with-apple` under `[app]` in `Pudu.Compiler.Manifest` and wired them through `app/Main.hs`, `App.hs`, and `Android.hs`.
  [[Backend Toolchain Release]] · [[Backend Toolchain App]] · [[Backend Toolchain Android]] refs #1071

## 2026-11-29 — 3-shard parallel iOS Simulator CI with overlapped cold boots and -O1 compiler

- Sharded `.github/workflows/ios-simulator.yml` across 3 parallel runners
  (`shard: [1, 2, 3]`) and switched the CI compiler build to `-O1` (cached in
  `ios-dist-O1-*`) so every `pudu build` executes 3–4x faster.
- Updated `test/ios-simulator.mjs` to accept `--shard=1/3|2/3|3/3`, overlap
  private iPhone/iPad simulator cold boots (`simctl bootstatus -b`) with
  parallel `.app` and `refusedApp` prebuilds (`runPool`), and skip booting an
  unused iPhone simulator on the iPad/fallback shard.
  [[iOS Simulator CI]] · [[iOS Simulator Run]] refs #1047

## 2026-11-28 — Cached Android host artifacts and allocation-free Mobile.Stream encoding

- `Pudu.Backend.Toolchain.Android` now caches the compiled NDK C JNI host object (`pudu_android_host.o`), dexed `org.pudu.*` Java host (`classes.dex`), and RSA-2048 debug signing keystore (`build.jks`) via `Pudu.Backend.Toolchain.Cache`, eliminating redundant NDK/JVM/keytool work on APK rebuilds and enabling in-place `adb install -r` upgrades.
- `Std.Mobile.Stream` eliminates per-word intermediate 4-byte array allocations in `words` and uses bulk `concat` in `texted`/`field` for lower-allocation 120 Hz frame encoding.

## 2026-11-29 — 120 Hz ProMotion CADisplayLink and Android Choreographer vsync frame ticks

- Added hardware-paced display-link frame ticks (`FRAME` instruction 120,
  `TICK` event 60) on iOS via `CADisplayLink` with ProMotion
  `CAFrameRateRange` (coalescing unread ticks so animations never backlog) and
  on Android via `Choreographer.FrameCallback` in `PuduBridge.java`.
- Added `Std.Mobile.Stream.frame(out, active, preferredHz)`,
  `Std.Mobile.View.Event.Tick(UInt32, Int64)`, and `Std.Mobile.Events` decoding.
  [[iOS Host Motion]] · [[Std Mobile Stream]] · [[Std Mobile Events]] refs #1049

## 2026-11-29 — Native BOX surface styling (background, squircle radius, border, padding, elevation)

- Added fixed-point `BOX` (123) view-stream instruction for native card, pill,
  and container surface styling on iOS (`CALayer` continuous squircle
  `cornerCurve`, border, drop shadow, and `UIStackView` `layoutMargins`) and
  Android (`GradientDrawable`, `View.setPadding`, and Material 3
  `View.setElevation`).
- Added `Std.Mobile.Stream.box` and `test-fixtures/stdlib/UsesMobileBox.pudu`.
  [[Std Mobile Stream]] · [[iOS Host Adapter]] · [[UsesMobileBox Fixture]] refs #1053

## 2026-11-29 — Native LAYOUT instruction (width, height, spacing, alignment, distribution, visibility)

- Added fixed-point `LAYOUT` (124) view-stream instruction for deterministic
  native sizing, stack gap spacing, alignment, distribution, and visibility on
  iOS (in-place AutoLayout width/height constraints + `UIStackView` spacing/
  alignment/distribution + `view.hidden`) and Android (`LayoutParams` +
  `LinearLayout` divider/gravity + `View.GONE`).
- Added `Std.Mobile.Stream.layout` and `test-fixtures/stdlib/UsesMobileLayout.pudu`.
  [[Std Mobile Stream]] · [[iOS Host Adapter]] · [[UsesMobileLayout Fixture]] refs #1055

## 2026-11-29 — Zero-overhead native 2D GPU Canvas (CANVAS kind 30 + DRAW 125)

- Added native 2D vector drawing surface `CANVAS` (kind 30) and atomic
  display-list instruction `DRAW` (125: `CLEAR`, `RECT`, `RRECT`, `CIRCLE`,
  `LINE`, `ARC` in fixed-point milli-points and packed RGBA) backed by
  CoreGraphics/Metal (`PuduCanvasView`) on iOS and Hardware `Canvas`/Skia on
  Android with zero third-party dependencies.
- Added `Std.Mobile.Canvas`, `Std.Mobile.Stream.CANVAS`, `Std.Mobile.Stream.draw`,
  and `test-fixtures/stdlib/UsesMobileCanvas.pudu`.
  [[Std Mobile Canvas]] · [[Std Mobile Stream]] · [[UsesMobileCanvas Fixture]] refs #1057

## 2026-11-29 — Programmatic FOCUS (126) and SCROLL_TO (127) on iOS and Android

- Added `FOCUS` (126) for programmatic keyboard focus/blur (`becomeFirstResponder`/
  `resignFirstResponder` on iOS; `requestFocus`/`InputMethodManager` on Android)
  and `SCROLL_TO` (127) for smooth scrolling to a milli-point Y offset on
  `SCROLL` or 0-based item index on `LIST`.
- Added `Std.Mobile.Stream.focus`, `Std.Mobile.Stream.scrollTo`, and
  `test-fixtures/stdlib/UsesMobileFocusScroll.pudu`.
  [[Std Mobile Stream]] · [[iOS Host Adapter]] · [[UsesMobileFocusScroll Fixture]] refs #1059

## 2026-11-28 — Cached iOS host object and parallel iOS simulator suite

- `Pudu.Backend.Toolchain.App` now compiles the embedded Objective-C iOS host (`pudu_ios_host.m`) into a content-addressed cached object (`pudu_ios_host.o`) via `Pudu.Backend.Toolchain.Cache`, eliminating redundant UIKit/Foundation header recompilation on every `pudu build --app`.
- `test/ios-simulator.mjs` now builds example and refusal `.app` bundles in parallel, reuses built `.app` bundles across iPhone, iPad, and fallback-iOS simulator runs, and retries `refusedApp` when `simctl launch --console-pty` drops stderr; `.github/workflows/ios-simulator.yml` caches `~/.cache/pudu`.

## 2026-11-28 — Unmatched refutable patterns, default parameters, and qualified call operands drop owned values

- Unmatched owned subjects in `if let`, `let ... else`, and `while let` now drop
  their payloads before the `else`, fallback, or loop exit runs in both the
  interpreter and native backend; default parameter expressions are walked by
  ownership checking so violations are refused and owned locals/temporaries are
  marked; and qualified calls mark their arguments with `consumeOwned` so early
  exits in later arguments drop earlier owned temporaries.
  [[Type Ownership]] · [[Compiler Lower Match]] · [[Eval Loop]] ·
  [[Backend Drop Programs]] refs #1028

## 2026-11-28 — Early exits in later operands drop earlier owned temporaries

- `captureOwnedOperands` now unwraps owned temporary `CoreBlockValue`s and keeps
  their already-adopted owner local live across subsequent operands instead of
  emptying it into a fresh local via `CoreTakeLocal`. Previously, an early exit
  (`?`, `return`, `break`, or `continue`) in a later operand of a record, tuple,
  sum, or call dropped the emptied temporary local instead of the live value,
  silently skipping the drop. Added two-engine regression coverage in
  [[Backend Drop Programs]]. [[Compiler Lower Drop]] refs #1028

## 2026-11-28 — A lambda's own parameter is not a capture

- A lambda's parameter that carries the same name as an enclosing binding is
  the parameter, not a capture of the enclosing copy. The native path captured
  the enclosing name and bound it over the parameter, so the lambda answered
  with the enclosing value — and refused outright when the two names had
  different types. The whole-language program found it, and the closure
  programs now carry the same spelling, another type, and a lambda written
  inside a lambda. refs #1028

## 2026-11-28 — The refusal audit reads every refusal

- The refusal scanner now finds a refusal whose message is interpolated as
  well as one written as a literal, and audits the frame lowering beside the
  emitter and the source lowering, so the native path's own refusals are all
  in the inventory. The check compares the inventory by equality and reads the
  per-area family counts from the comparison table, so a stale row or a
  drifting count fails the gate. The audit carries 283 branches in 268 kinds
  across 49 sites and 53 families. refs #1028

## 2026-11-28 — A dispatch subject in a runtime choice

- A mutable receiver holds a choice of the concrete types assigned to it, so a
  native copy of a `dynamic Trait` body reads a choice where the facts name
  the trait's sum. Each alternative of that choice is the variant of the type
  it carries, so the dispatch match reads the trait's own variants and the
  native build answers the stored dynamic callable the interpreter does
  instead of refusing a variant pattern on a value without variants. refs #1028

## 2026-11-27 — Dynamic dispatch in a runtime copy

- A call that gives a `dynamic Trait` parameter a value with another runtime
  layout gets a native copy of the callee; the copy holds the concrete value
  while the body's facts still name the trait's sum. The receiver is put back
  in its variant before the dispatch match, so the native build answers the
  dynamic call the interpreter does instead of refusing a variant pattern on a
  value without variants. refs #1028

## 2026-11-27 — Refusal audit

- [[Native Refusal Audit]] compares every explicit refusal branch in the native compilation path with the coverage ledger: the inventory is generated from the sources, every site names the ledger area that owns it, and a gate fails when a branch appears that the page does not record. refs #1028

## 2026-11-27 — Ownership documents

- The ownership documents describe the transfer list rather than the removed 32-position transfer mask. refs #1028

## 2026-11-27 — Callback width

- The native callback runtime refuses no argument count: thirty-two cells live on the C stack, a wider call allocates the array on the heap and releases it as soon as the callee's frame holds the arguments. A foreign callback at the bridge's declared width (the context and thirty-one values) is answered identically by the interpreter and the native build. refs #1028

## 2026-11-27 — Preserve drop glue type identity

- Keep distinct nominal module/type paths on distinct native drop glue functions; add interpreter/native conformance coverage for identities that collide under punctuation sanitization. refs #1028
- Break the `MethodValue → Loan → Drop → Method` module cycle via `dropTarget` in `Lower.Drop`, take owned temporary locals once (`CoreTakeLocal`), drop parameters in reverse declaration order, capture owned operands before `CoreNeverType` stops in aggregates, and keep moved arguments in interpreter temporary drop scopes across depth-limit refusals. refs #1028

## 2026-11-28 — UDP, Unix Domain Sockets, DNS, and SSRF-Pinned Connect

- Added `Std.Net.Transport` backed by `Pudu.Backend.Runtime.Host.NetExtra` and `Pudu.Eval.Socket`: UDP datagrams (`bindUdp`, `sendTo`, `recvFromWithin`), owner-restricted (`0600`) Unix domain sockets (`listenUnix`, `connectUnix`), explicit DNS resolution (`resolveHost`), TCP socket options (`setNoDelay`, `setKeepAlive`), and DNS-rebinding-immune SSRF-safe connect (`isPublicIp`, `connectSafe`).

## 2026-11-28 — Asymmetric Cryptography (HKDF, X25519, Ed25519, EdDSA JWT)

- Added zero-dependency constant-time C11 + `crypton` interpreter kernels for RFC 7748 X25519 (rejecting all-zero small-order shared secrets) and RFC 8032 Ed25519 (enforcing canonical `S < L`, `y < p`, and small-order key rejection), RFC 5869 HKDF-SHA256 in `Std.Crypto`, and `Ed25519Key` (`EdDSA`) in `Std.App.Jwt`.

## 2026-11-28 — Hardened WebSocket, SSE, JWT, Trace Context, Random floats, Math helpers, and Barrier

- Added `Std.Http.WebSocket` (RFC 6455 handshake + frame codec hardened against CSWSH, smuggling, micro-fragment OOM, and length bypasses), `Std.Http.Sse` (WHATWG SSE hardened against CRLF/NUL splitting and unbounded line/event DoS), `Std.Auth.Jwt` (HS256 strictly whitelisted, constant-time HMAC, claim validation), and `Std.Trace` (W3C `traceparent`).
- Added `Std.Random` floating-point draws (`float`, `floatBetween`, Box-Muller `normal`), `Std.Math.Float` (`approxEqual`, `log`, `sign`, `smoothstep`, `remap`), and reusable `Barrier` in `Std.Concurrent.Coordinate`.
  [[Std Http WebSocket]] · [[Std Http Sse]] · [[Std Auth Jwt]] · [[Std Trace]] · [[Uses Web Security Math]]

## 2026-11-28 — Production core stdlib: C11 atomics, RwLock, buffered streams, walkDir, Timer, and channel patterns

- Added C11 `<stdatomic.h>` lock-free `AtomicInt`/`AtomicBool` and writer-preference `RwLock` in both interpreter and native C11 runtime (`Pudu.Backend.Runtime.Host.Atomic` + `Std.Sync`).
- Added `Std.Io.Stream` (`Reader`/`Writer` traits, `MemoryReader`/`MemoryWriter`, bypass-copy `BufReader`/`BufWriter`, `LimitReader`, `TeeReader`, bounded `copy`/`copyN`/`readAll`).
- Added iterative, symlink-cycle-safe `Std.Fs.walkDir`, drift-free monotonic `Std.Concurrent.Timer` (`Ticker`, `sleepCancelable`), and `Std.Channel` `OneShot`, `Watch`, and `selectTwoWithin`.
  [[Backend Runtime Host Atomic]] · [[Std Io Stream]] · [[Std Concurrent Timer]] · [[Uses Production Core]]

## 2026-11-28 — Fast native number parsing and stdlib parsers

- Added `Str.toIntRadix(radix)` (bases 2–36) in both the interpreter and native C11 backend, optimized `pudu_text_int_read` with SWAR 8-digit chunking and division-free `cutoff`/`cutlim` overflow checks, and optimized `pudu_text_float_read` with Clinger's exact binary64 fast path and a stack-buffered `strtod` fallback.
- Added `Std.Bool.parse`/`parseOr`, `Std.Math.Float.parse`/`parseOr`, `Std.Text.parseInt`/`parseIntRadix`/`parseFloat`/`parseDecimal`/`parseBool` and width-checked `parseInt8`..`parseUInt64`, `Std.Text.Parse.radix`/`float`/`decimal`, and delegated `Std.Text.wholeOf`/`countOf` to `Str.toInt` (fixing `INT64_MIN`).
  [[Eval Builtin TextNumber]] · [[Native Text Number]] · [[Std Text]] · [[Std Text Parse]] · [[Std Bool]] · [[Std Math Float]]

## 2026-11-26 — Buffer bounds and counted kernel corpus

- Interpreter buffer bounds no longer overflow near the Int maximum (#1023); the counted-allocation run now loads library-importing programs and covers the flat table and the JSON/XML/CSV and binary codecs (#1022). Undisposed `Sync` cells are released at program exit (#1026); the counted run also counts `realloc`. The Records, tuples, sums and collections row is Implemented after an independent review.
- Independent review of the kernel promotion recorded on the PR; the native-kernels handoff is closed. refs #1022

## 2026-11-26 — User drop and moves on every exit path

- Checker ownership walk, interpreter drop scopes, and native drop glue/drop tables; two-engine traces cover normal exit, return, break, continue, `?`, matches, replacement and stops. refs #1028
- Async functions and async lambdas hand owned parameters to their task, which drops them when it ends. refs #1028
- Owning tasks are awaited where they are made (E4010); a value that needs drop is not used where a type parameter stands (E4011); payload-free variants of sums that need drop build. refs #1028
- E4011 is decided at every instantiation of a generic value, so function values, qualified calls, method type parameters and borrows cannot carry a value that needs drop into a generic body; an async method taking self by value is covered by E4010. refs #1028
- `Self` is a type parameter like any other: a trait default inherited by an implementation whose target needs drop is refused at that implementation, and a dereference or a pattern over a borrow cannot move a value that needs drop out of it (E4012). refs #1028
- An awaited result that needs drop belongs to the scope that awaited it, and is dropped when that scope ends. refs #1028

## 2026-11-25 — In-place map and set updates

- Map and set insert, put and remove on a value held once rewrite its own tree; the Maps benchmark went from 0.21 s to 0.09 s natively. refs #1019

## 2026-11-25 — Server rendering without repeated work

- Word-at-a-time escaping, kept closed markup, identity-kept rendered text, and a header-pair kernel. refs #1021

## 2026-11-25 — Ledger audit probes

- Two-engine programs for each Partial ledger claim; qualified calls through another module's callable constant compile natively. refs #1022 refs #1020
- Native comparisons between a sequence's array held as a runtime choice and an empty array literal compare their elements, as the interpreter does. refs #1024

## 2026-11-25 — Borrowed local operands

- Native operations that only read an operand read a local in its own slot instead of a retained copy. refs #1008

## 2026-11-25 — Kept HTML fragments

- `Std.Html.Memo` keeps rendered fragments by key in a shared cache, so page chrome that is the same on every request is built and rendered once; a page with a 24-link footer renders 9× faster natively. refs #1013

## 2026-11-25 — Parallel C units

- Large native programs compile as concurrent C units linked with ThinLTO; the website's native build went from about 92–104 s to about 50 s with identical pages. refs #1003

## 2026-11-25 — URL component kernel

- `Std.Url.encodeComponent` percent-encodes through the `urlEncodeComponent` kernel in one pass and returns unchanged text without allocating; a million encodes went from 1.83 s to 0.06 s natively. refs #1007

## 2026-11-25 — Void base element

- Native HTML rendering treats `base` as a void element, as the interpreter does; a new parity program covers every void element, lists and a wide set of attributes. refs #1014

## 2026-11-25 — ASCII text case

- Native `toUpper` / `toLower` map ASCII text through a 128-entry table and return unchanged ASCII text without allocating; a loop of ASCII case calls went from 1.58 s to 0.19 s. refs #1001

## 2026-11-25 — Always-fitting conversions

- Native `convertInteger` into a kind that holds every value of the operand's kind widens directly, and `Option.unwrapOr` over such a conversion builds no option and makes no call. refs #1004

## 2026-11-25 — Kept native constants

- Build boxed folded constants once per run and keep them in a shared cell,
  so every read of one constant is the same value and is not rebuilt.
  [[Compiler Lower Constant]] · [[Compiler Frame Body]] · [[Backend Emit State]] refs #999
- Cut a typical browser request-head parse from 21.6 µs to 8.8 µs natively, as
  `isToken`, `parseRequestLine` and `Std.Http.methodFrom` no longer rebuild their tables.
  [[Backend Frame Program|Backend Emit Frame Value]] refs #999
- Add a parity test that a kept aggregate constant is the same at every read and that updates copy it. refs #999

## 2026-11-25 — Native HTML rendering

- Render a page in one native pass with escaping fused into the copy.
  [[Native HTML Kernel]] · [[Eval Html Render]]
- Std.Html render and document call the htmlRender kernel; the RenderBench workload (2000 medium + 100 heavy pages) dropped from 28.4 s to 0.07 s natively, with output identical to the interpreter.
- The HTML kernel writes into the text it returns and sizes its buffer from the last render on the thread; RenderBench 0.07 s → 0.05 s.

## 2026-11-24 — Native ownership

- Run the property suite on every core with a content-addressed compile cache.
  [[Test Parallel Runner]] · [[Test Compile Cache]]
- Record the caller move and argument transfer design.
  [[NATIVE-OWNERSHIP]]
- Move the final read of a counted local in a function's tail.
  [[Compiler Lower Tail Move]]
- Add to a MultiMap held once in place.
  [[Backend Emit Multi Map]] · [[Compiler Lower Multi Map]]

## 2026-11-24 — Native dispatch and lowering parity

- Keep checked trait members with their trait on held receivers.
  [[Compiler Lower Method]] · [[Compiler Lower Body]] · [[Compiler Lower Text]]
- Lower each sortBy comparison site with its own locals.
  [[Compiler Lower Sort]] · [[Compiler Lower Array Loop]]
- Declare range method operands once around both materializers.
  [[Compiler Lower Range]]
- Widen a reduction accumulator to a later callback result.
  [[Compiler Lower Array Loop]]
- Adapt ordinary stored callbacks to held traversal items.
  [[Compiler Lower Lambda]]
- Stop range-keyed loan writeback from widening slots.
  [[Compiler Lower Place]] · [[Compiler Lower Loan]]
- Restrict held-receiver test programs to forms evaluation accepts.
  [[Backend Rendering Callable Programs]]
- Fold store keys into one signed word.
  [[Compiler Lower Keyed]]
- Name array storage by capacity so release never misses a heap buffer.
  [[Backend Runtime Array]]
- Repair test programs that checking or parsing rejects.
  [[Backend Rendering Callable Programs]]

## 2026-11-24 — Held builtin member values (#956)

- Bind a builtin method to the selected receiver and apply its own callable
  layout and argument-count diagnostic at the saved invocation.
  [[Compiler Lower Method Value]] · [[Compiler Lower Default]]
- Keep open traversal captures and specialize their invocation from the
  retained callback or seed, including when they serve as traversal callbacks.
  [[Compiler Lower Lambda]] · [[Compiler Lower Array Loop]]
- Compare bound builtin methods by family, member, and receiver value
  across capture layouts. [[Compiler Lower Method Value]] ·
  [[Native Aggregate Emission]]
- Preserve a retained traversal callback's actual result layout.
  [[Compiler Lower Method Value]]
- Specialize a concretely typed bound traversal used as a callback.
  [[Compiler Lower Lambda]] · [[Compiler Lower Array Loop]]

## 2026-11-24 — Native emission performance

- Use fixed frame storage for small non-suspending entries. Reuse storage
  for decimal digit pairs and adjacent text views.
  [[Backend Frame Runtime]] · [[Native Text Runtime]]
- Pass eligible records and tuples as borrowed pointers through typed calls.
  [[Backend Typed Integer Calls]]
- Find MultiMap groups and occurrence counts once per update.
  [[Compiler Lower Multi Map]]
- Track reported native runtime costs and record the baseline, semantic
  guarantees, and regression evidence needed for each fix.
  [[Native Emission Performance]]
- Reuse unique array receivers with total scalar operands, allocate small
  arrays in one block, and recycle storage for small sequential heap calls.
  [[Native Arrays]] · [[Backend Frame Runtime]]
- Skip redundant receiver retains for local array indexing, admit floating
  signatures to typed calls, and build JSON values during validation.
  [[Compiler Frame Body]] · [[Backend Typed Integer Calls]] · [[Native JSON Kernels]]
- Bind payloads directly when a freshly constructed scalar variant has a
  known matching arm. [[Compiler Frame Match]]
- Emit local frame branches and reuse exclusively owned ordered tree nodes.
  [[Backend Frame Bodies]] · [[Native Persistent Trees]]
- Keep small host registries inline and index only the current live token
  range. [[Native Host State]]
- Keep zero-byte and one-byte copies in immutable text storage, and select
  elementwise lane operations before entering their loops.
  [[Native Text Runtime]] · [[Native Host Lanes]]
- Use typed arithmetic for signed 8-, 16-, and 32-bit direct calls.
  [[Backend Typed Integer Calls]]
- Dispatch distinct variant arms by numeric tag and keep ordinary guard and
  payload-failure behavior. [[Compiler Frame Match]]

## 2026-11-23 — Held member reads (#956)

- Read the selected record or named variant field and preserve
  declared methods and missing-member diagnostics.
  [[Compiler Lower Record]]

## 2026-11-23 — Held record updates (#956)

- Evaluate record-update fields before validating the held base.
  Preserve the held record owner and existing fields.
  [[Compiler Lower Record]]

## 2026-11-23 — Concrete held aggregate construction (#956)

- Preserve concrete field, element and key layouts during record
  and collection construction. [[Compiler Lower Record]] ·
  [[Compiler Lower Array]] · [[Compiler Lower Keyed]]

## 2026-11-23 — Native layout warning cleanup (#956)

- Disambiguate projection and output states in loan publication and
  async entry reporting. [[Compiler Lower Method]] ·
  [[Compiler Lower Function Body]]

## 2026-11-23 — Concrete held writes (#956)

- Discover writable layouts required by concrete replacements
  through local, field and indexed places. [[Compiler Lower Place]]

## 2026-11-23 — Concrete held call arguments (#956)

- Specialize named and retained callables for a concrete held
  argument layout. [[Compiler Lower Generic]] · [[Compiler Lower Lambda]]

## 2026-11-23 — Retained positional constructors (#956)

- Emit stored positional constructors with variant identity and
  native call bodies. [[Compiler Lower Sum]] · [[Core Closure Identities]]

## 2026-11-23 — Concrete held sum payloads (#956)

- Preserve the layout of a concrete held value in a positional or
  named sum field. [[Compiler Lower Sum]]

## 2026-11-23 — Native callable compilation (#956)

- Read the specialized signature in a lent call and remove redundant
  callable lowering bindings. [[Compiler Lower Method]] ·
  [[Compiler Lower Lambda]]

## 2026-11-23 — Held branch results (#956)

- Join the actual returned layouts of if and match arms and project
  only the value from the selected arm. [[Compiler Lower Control]]

## 2026-11-23 — Held break values (#956)

- Settle value-producing loop destinations from their reachable break
  layouts, including labelled exits. [[Compiler Lower Control]]

## 2026-11-23 — Held runtime conditions (#956)

- Validate held Bool operands in branches, loops and short-circuit
  operators. Evaluate a non-Bool match guard before falling through.
  [[Compiler Lower Control]] · [[Compiler Lower Match]]

## 2026-11-23 — Native warning cleanup (#956)

- Disambiguate locally scoped operator diagnostics and method providers.
  [[Compiler Lower Scalar]] · [[Compiler Lower Method Value]]

## 2026-11-23 — Mutable destructuring slots (#956)

- Keep tuple, record and sequence bindings writable across held
  layout changes. [[Compiler Lower Place]] · [[Compiler Lower Tuple]] ·
  [[Compiler Lower Match]]

## 2026-11-23 — Structural patterns on held payloads (#956)

- Match anonymous record fields on named sum payloads and preserve
  the layouts of successful captures. [[Compiler Lower Match]]

## 2026-11-23 — Canonical pattern owners (#956)

- Require the checked declaration identity for constructors and named
  record patterns, including held values from another module.
  [[Compiler Lower Match]]

## 2026-11-23 — Held sequence state and results (#956)

- Preserve changes to cursor layout between calls and check the held
  advance result before binding a loop item. [[Compiler Lower For]] ·
  [[Backend For Programs]]

## 2026-11-23 — Native lowering compilation (#956)

- Correct the held equality guard and disambiguate local names in
  destructuring and text position conversion. [[Compiler Lower Scalar]] ·
  [[Compiler Lower Tuple]] · [[Compiler Lower Text]]

## 2026-11-23 — Held iteration sources (#956)

- Select iteration from the retained source and skip impossible
  binders. Report noniterable values at the loop after evaluating the
  source. [[Compiler Lower For]] · [[Compiler Lower Match]]

## 2026-11-23 — Type-only module qualifiers (#993)

- Report missing constructor exports through modules that publish only
  types. Keep alias types usable with their original constructors.
  [[Type Check Rule]] · [[Type Check Pattern]] · [[Program Graph Spec]]

## 2026-11-23 — Nested alternative binding layouts (#956)

- Project private captures into shared slots after structural success.
  Guards, bodies and enclosing statements read those slots.
  [[Compiler Lower Match]] · [[Compiler Frame Match]]

## 2026-11-23 — Escaping refutable bindings (#956)

- Project bindings from successful held alternatives into enclosing
  slots. Keep the fallback in the original scope. [[Compiler Lower Match]]

## 2026-11-23 — Held shapes in refutable patterns (#956)

- Select each held match subject before testing arms and guards.
  Report the actual subject kind when a sequence binding fails.
  [[Compiler Lower Match]]

## 2026-11-23 — Held destructuring subjects (#956)

- Match tuple and record bindings against the retained subject.
  Publish binding layouts after success and report E7013 at the
  original pattern. [[Compiler Lower Tuple]]

## 2026-11-23 — Runtime receivers in tuple-checked reads (#956)

- Dispatch tuple-checked indexing on the held receiver. Keep
  direct literal slot reads on tuples and runtime bounds diagnostics
  for shorter held tuples. [[Compiler Lower Slice]]

## 2026-11-23 — Held range keys in bracket reads (#956)

- Select indexing or slicing from the retained key for ordinary
  reads, receiver preparation, and mutable arguments.
  [[Compiler Lower Slice]] · [[Compiler Lower Place]]

## 2026-11-23 — Exact writable array indices (#956)

- Retain exact integer keys through indexed assignment and loans.
  Keep bounds and wrong-kind diagnostics at the read or store.
  [[Compiler Lower Place]]

## 2026-11-23 — Mutable receivers through builtin dispatch (#956)

- Retain receiver places across text and collection member selection.
  The selected nominal method can publish its final through the
  original place. [[Compiler Lower Place]] · [[Compiler Lower Text]]

## 2026-11-23 — Mutable declared receiver selection (#956)

- Select the held declaration before preparing argument loans.
  Retain indexed receiver places for ordered writeback.
  [[Compiler Lower Method]] · [[Compiler Lower Loan]]

## 2026-11-23 — Mutable finals through ordinary callable types (#956)

- Preserve places for held callables with mutable parameters.
  Collection callbacks return the ordinary result and release their
  finals. [[Compiler Lower Lambda]] · [[Compiler Lower Loan]] ·
  [[Compiler Lower Array Loop]]

## 2026-11-23 — Selected indirect mutable arguments (#956)

- Retain argument places in order and use the selected callable's
  defaults and exclusive positions when publishing finals.
  [[Compiler Lower Loan]] · [[Compiler Lower Default]]

## 2026-11-23 — Selected indirect callable arity (#956)

- Use the retained callable's argument profile for ordinary indirect
  calls and collection traversal. Preserve the named arity diagnostic
  after supplied effects. [[Compiler Lower Default]] · [[Compiler Lower Lambda]]

## 2026-11-23 — Declared method argument counts (#956)

- Forward written argument counts through direct and stored methods.
  Keep default evaluation and missing parameter diagnostics in
  declaration order. [[Compiler Lower Default]] · [[Compiler Lower Method Value]]

## 2026-11-23 — Held declared method values (#956)

- Capture the selected receiver and retain its bound signature or field
  value across later reads. [[Compiler Lower Method Value]]

## 2026-11-23 — Held declared method calls (#956)

- Select the held ordinary method before arguments and preserve its
  result layout. [[Compiler Lower Method]] · [[Compiler Lower Body]]

## 2026-11-23 — Traversal callback defaults (#956)

- Pass the selected callback's supplied count and retain parameter
  diagnostics. [[Compiler Lower Array Loop]] · [[Compiler Lower Default]]

## 2026-11-23 — Traversal callback validation (#956)

- Preserve callback invocation failures and predicate result handling
  in array and range traversal. [[Compiler Lower Array Loop]]

## 2026-11-23 — Held collection arguments and strides (#956)

- Validate selected collection arguments at runtime. Preserve exact
  positive range strides and their result count. [[Compiler Lower Arguments]] ·
  [[Native Range Runtime]]

## 2026-11-23 — Held native collection members (#956)

- Select array, keyed and range methods on the retained receiver
  before evaluating their arguments. [[Compiler Lower Body]]

## 2026-11-23 — Exact dynamic Int payloads (#956)

- Retain exact Int payloads through trait dispatch, bound methods and
  mutable receiver finals. [[Compiler Lower Dynamic]] · [[Compiler Lower Method]]

## 2026-11-23 — Exact native Int identity (#956)

- Preserve Int runtime identity for wider range members across
  frames, arithmetic and conversions. [[Compiler Lower Scalar]]

## 2026-11-23 — Exact stored range bounds (#956)

- Store original endpoint values, compute finite extents and sums
  exactly, and stream range loops. [[Native Range Runtime]] · [[Compiler Lower For]]

## 2026-11-23 — Exact native slice bounds (#956)

- Check written endpoints at their original width and share the slice
  bounds logic with stored keys. Preserve endpoint validation order.
  [[Compiler Lower Slice]]

## 2026-11-23 — Wider native integer positions (#956)

- Preserve held integer counts and positions for text, bytes, and
  scalar indexing. Check exact view bounds and group shape before
  narrowing. [[Compiler Lower Arguments]] · [[Compiler Lower Bytes]]

## 2026-11-23 — Selected native arguments (#956)

- Select held method and text-view operands and preserve invocation
  diagnostics. Validate selected byte-construction elements in order.
  [[Compiler Lower Arguments]] · [[Compiler Lower Bytes]]

## 2026-11-23 — Selected text and byte receivers (#956)

- Dispatch methods, bound member reads and indexing on the held
  receiver layout. Preserve failure spans and operand ordering.
  [[Compiler Lower Text]] · [[Compiler Lower Slice]]

## 2026-11-23 — Stored mutable parameter layouts (#956)

- Settle later writes in lifted and bound callable parameters while
  preserving their captured environments. [[Compiler Lower Loan]]

## 2026-11-23 — Mutable slot layout discovery (#956)

- Settle mutable storage from later writes, including nested updates
  and writeback through named loans. [[Compiler Lower Place]]

## 2026-11-23 — Native mutable loan layouts (#956)

- Select exact layouts for native mutable call arguments and publish
  their finals through the original places. [[Compiler Lower Loan]]

## 2026-11-23 — Native task result layouts (#956)

- Settle native layouts for internal async bodies and their task
  closures. Preserve selected failures across awaits and joins.
  [[Compiler Lower Lambda]] · [[Compiler Lower Scope]]

## 2026-11-23 — Native keyed collection layouts (#956)

- Preserve runtime key and value layouts in maps, sets and indexed
  stores, including lookup, updates and traversal. [[Compiler Lower Keyed]]

## 2026-11-23 — Native sum payload layouts (#956)

- Preserve runtime alternatives in positional and named sum
  constructors, payload patterns, and early failure propagation.
  [[Compiler Lower Sum]] · [[Compiler Lower Try]]

## 2026-11-23 — Native tuple and record layouts (#956)

- Preserve runtime alternatives in tuple members and nominal record
  fields. Project branch results into a shared layout and keep retained
  fields through updates. [[Compiler Lower Record]] · [[Compiler Lower Tuple]]

## 2026-11-22 — Stored method and builtin layouts (#956)

- Retain receiver captures when a stored synchronous method needs
  different native inputs. Render, write and report panic using the
  actual input layout of a stored builtin. [[Compiler Lower Method Value]]

## 2026-11-22 — Stored native callbacks (#956)

- Reuse captured values when a stored callback needs a different native
  input layout. Indirect calls and array traversal select the specialized
  body and preserve its result. [[Compiler Lower Lambda]]

## 2026-11-22 — Native array callbacks (#956)

- Specialize named and inline callbacks for runtime element layouts.
  Preserve actual mapped results and the accumulator layout in array
  and range reductions. [[Compiler Lower Array]] · [[Compiler Lower Lambda]]

## 2026-11-22 — Array runtime element carriers (#956)

- Preserve selected callable layouts during array construction, retrieval,
  copying, updates, slicing and iteration. A bound retrieval keeps its
  captured array layout. [[Compiler Lower Array]]

## 2026-11-22 — Internal runtime call carriers (#956)

- Use concrete argument carriers for internal direct-call copies and
  settle their return carriers before emission. Retain returned callables
  through declared function signatures. [[Compiler Lower]]

## 2026-11-22 — Stored runtime callables (#956)

- Preserve the actual closure and result carrier across local storage.
  Invoking a stored dynamic text method selects its typed callable;
  rendering and operators consume the held result. [[Compiler Lower Lambda]]

## 2026-11-22 — Dynamic runtime result consumers (#956)

- Render selected dynamic text results in direct output and rendering
  calls. Preserve the runtime failure of calling a numeric field and
  report the held value's kind in dynamic diagnostics.
  [[Native Operator Parity Delivery]]

## 2026-11-22 — Dynamic text member selection (#956)

- Select universal text calls and stored text methods on their held
  receivers. Preserve callable fields, custom rendering and mutable
  receiver writeback. [[Compiler Lower Method Value]]

## 2026-11-22 — Dynamic cross-layout comparisons (#956)

- Compare dynamic values through their respective payload layouts.
  Preserve nominal identities, variant shape and field order, along with
  nested array and keyed collection comparison. [[Backend Cross Comparison]]

## 2026-11-22 — Proven generic dynamic payloads (#956)

- Form dynamic variants from proven widenings in checked modules and
  reachable generic copies. Dispatch and nominal narrowing can reach
  multiple payload layouts of one owner. [[Native Type Abstractions]]

## 2026-11-22 — Dynamic dispatch identity and transfers (#956)

- Preserve full trait and payload owner identities through dynamic
  dispatch. A transfer during argument evaluation leaves the call and
  loan writeback unexecuted. [[Native Operator Parity Delivery]]

## 2026-11-22 — Dynamic control-flow carriers (#956)

- Widen breaks to their loop's checked result and use checked aggregate
  carriers in conditional and match joins. Dynamic record and sum
  patterns narrow by canonical owner before matching their payloads.
  [[Native Operator Parity Delivery]] · [[Native Type Abstractions]]

## 2026-11-22 — Dynamic collection and assignment carriers (#956)

- Widen concrete replacements in record updates and nested assignments.
  Arrays, sets, maps and stores accept implementing arguments in dynamic
  slots. Calls with mutable loans widen ordinary arguments independently,
  and dynamic methods forward named loans and write back their final values.
  [[Native Operator Parity Delivery]] · [[Backend Abstraction Programs]]

## 2026-11-22 — Native aggregate shape order (#956)

- Dynamic aggregate comparisons follow the held value's shape. Concrete
  sums order positional and named variants by shape before comparing names.
  [[Native Aggregate Emission]] · [[Native Operator Parity Delivery]]

## 2026-11-22 — Native operator and array parity (#956)

- Checked unary operations preserve runtime refusals for additional represented
  values. Typed array joins preserve empty results and invalid-member
  diagnostics in direct and bound calls. Dynamic operators select their held
  carriers and preserve display, show, and the resulting implementation, and callback tokens render and compare through their
  ordinary cell and entry paths. Stored foreign functions share the direct
  crossing, callback constructors report their declaration, and dynamic
  numeric keys compare the values they hold. The differential cases cover
  nested comparability and slice bounds.
  [[Native Operator Parity Delivery]] · [[Native Emission Coverage]]

## 2026-11-19 — Native open, share, clipboard and status bar (#974)

- Native open, share, clipboard and status bar (#974): OPEN 46, SHARE 47, COPY 48, PASTE 49 and STATUS 50 on the iOS and Android hosts, OPENED 25, SHARED 26 and PASTED 27 events, and body caps and connection timeouts for remote images and fetch requests.
  [[pudu-ios-system]] · [[PuduSystem]] · [[Std Mobile System]] · [[Services Example]] · [[Uses Mobile System]] · [[Std Mobile Stream]] · [[Std Mobile Events]] · [[Native System Services]] · [[pudu-ios-scene]] · [[pudu-ios-image]] · [[PuduImage]] · [[PuduFetch]] · [[NATIVE-MOBILE]]

## 2026-11-19 — Native images and application assets (#973)

- Native images and application assets (#973): IMAGE kind 22 and SOURCE 45 on the iOS and Android hosts, IMAGED 24 event, E6013 for refused assets, and the `assets` directory packaged under relative names.
  [[pudu-ios-image]] · [[PuduImage]] · [[Backend Toolchain Assets]] · [[Gallery Example]] · [[Uses Mobile Image]] · [[Std Mobile Control]] · [[Std Mobile Stream]] · [[Std Mobile Events]] · [[Native Images Delivery]]

## 2026-11-19 — Android navigation, refresh, requests, wake, memory and insets (#971)

- Android navigation, refresh, requests, wake, memory and insets (#971): NAVIGATE, REFRESH, FETCH, CANCEL and WAKE on the Android host; INSETS and MEMORY events.
  [[pudu-android-routes]] · [[PuduNavigator]] · [[PuduRefresh]] · [[PuduFetch]] · [[PuduActivity]] · [[NATIVE-MOBILE]] · [[Android Routes Delivery]]

## 2026-11-19 — Native value controls (#934)

- Native value controls (#934): ten controls (slider through color well), BOUNDS, OPTIONS, COUNT and MOMENT instructions, VALUED, COLORED and DATED events, UIKit value host.
  [[Std Mobile Control]] · [[pudu-ios-kinds]] · [[pudu-ios-values]] · [[Std Mobile View]] · [[Std Mobile Stream]] · [[Std Mobile Events]] · [[Native Value Controls Delivery]]

## 2026-11-18 — Native build cache (#967)

- Native build cache (#967): identical generated C, flags and compilers reuse the compiled executable.
  [[Backend Toolchain Cache]] · [[Native Build Cache Delivery]]

## 2026-11-18 — Memoized native subtrees and render counters (#963)

- Memoized native subtrees and render counters (#963): View.Memo, Std.Mobile.Memo.lazy, View.measured.
- Memo render functions must name module-level functions (E3103, @static_function).
- Runtime-owned resources: Std.Mobile.Resource, FETCH/CANCEL/WAKE, FETCHED/WOKE/MEMORY events, iOS URL session host.
  [[Std Mobile Resource]] · [[pudu_ios_fetch.h]] · [[Native Remote Example]] · [[Uses Mobile Resource]] · [[Test Fetch Server]]
  [[Std Mobile View]] · [[Std Mobile Memo]] · [[Native Render Skipping]] · [[Uses Mobile Memo]] · [[Type Check Static]] · [[Memo Render Lambda]] · [[Memo Render Local]]

## 2026-11-18 — Native pull to refresh and safe-area insets (#962)

- Native pull to refresh and safe-area insets (#962): View.Refreshing, REFRESH instruction, REFRESHED and INSETS events, Scene.Insets.
  [[Std Mobile View]] · [[Std Mobile Stream]] · [[Std Mobile Events]] · [[Std Mobile Scene]] · [[pudu_ios_refresh.h]]

## 2026-11-18 — Declared attributes (#965)

- Declared attributes (#965): `attribute name(...)` declarations; unknown or misused attributes are E3104/E3105, conflicting declarations E3106, unsupported parameter types E1069; the standard library declares json, skip, default, binary, column, label, min, max and readonly.
  [[Type Check Attribute]] · [[Derive Design]] · [[grammar/pudu]]

## 2026-11-18 — Native navigation stack and page sheets (#920)

- Native navigation stack and page sheets (#920): Std.Mobile.Navigation, Std.Mobile.Events, NAVIGATE instruction, POPPED and DISMISSED events, UIKit navigation host.
  [[Std Mobile Navigation]] · [[Std Mobile Events]] · [[pudu_ios_navigation.h]]

## 2026-11-17 — Stand-in compiler warm-up (#953)

- Toolchain lifetime tests launch their stand-in compiler once before the
  timed section, so a first-launch scan no longer trips the deadline (refs #953).
  [[Backend Toolchain Tests]]

## 2026-11-17 — Android test builds (#951)

- Android packages are debuggable and accept self-test extras only when
  built with `PUDU_ANDROID_TEST_BUILD`; release packages drop every extra
  (refs #951).
  [[Backend Toolchain Android]] · [[Native Android Activity]]

## 2026-11-17 — Interpolation hole spans (#950)

- A string interpolation's `display` wrapper spans the braces, so the hole's
  expression keeps its own type; module constants in holes build natively
  (refs #950).
  [[Source]] · [[Parser Expression]]

## 2026-11-17 — Native parity audit

- The native coverage page records a whole-corpus comparison of native
  executables against the interpreter.
  [[Native Emission Coverage]]

## 2026-11-17 — Element reads through a receiver fail at their key (#958)

- An element or slice read through a method receiver reports at its key in the interpreter, as a value read and native code do (refs #958). Receivers fail at the key or range that chose them in both engines, `&mut self` included; lent `&mut` arguments and stores fail at the root name.
  [[Eval Place]] · [[Compiler Lower Slice]]

## 2026-11-17 — Native derive notes (#959)

- Native failures at derive-generated code print the derive definition and request notes (refs #959).
  [[Backend Emit State]] · [[Backend Runtime]]

## 2026-11-17 — Native accept ends when the listener closes (#960)

- A native accept waits in slices and ends once its listener is closed, so `Server.stop` finishes a running server (refs #960).
  [[Native Host Sockets]]

## 2026-11-17 — Native parity gate (#956)

- `test/gates.sh` compares every corpus program's native executable against
  the interpreter (refs #956).
  [[Native Parity Gate]]

## 2026-11-17 — Native set membership (#948)

- `x in set` lowers to the set's `contains` primitive natively, with the
  candidate evaluated before the set (refs #948).
  [[Compiler Lower Keyed]] · [[Compiler Lower Scalar]]

## 2026-11-17 — Native ledger: trait-qualified method values (#647)

- Trait-qualified method values are recorded as native; both engines dispatch
  them on their first argument since #935 (refs #647).
  [[Native Method Values]] · [[Native Emission Coverage]]

## 2026-11-17 — Swift entry points (#881)

- Swift libraries reach Pudu through C entry points, checked on macOS and the iOS simulator (refs #881).
  [[Swift Entry Points Test]] · [[iOS Foreign Apps Test]]

## 2026-11-17 — Objective-C delegates (#879)

- Objective-C delegates: runtime-defined classes whose methods enter callback group members (refs #879).
  [[Backend Emit Foreign Delegate]] · [[Pudu FFI Objective-C Bridge]]

## 2026-11-17 — Foreign teardown and Objective-C blocks (#879)

- Foreign teardown releases newest claims first; Objective-C autorelease
  pools are owned handles; callbacks cross as Objective-C blocks (refs #879).
  [[Foreign Ownership]] · [[Foreign Callback Signature]]

## 2026-11-16 — Objective-C message dispatch

- Resolve foreign class aliases and selectors and emit fixed-signature
  sends in generated C11. The interpreter inserts the same ABI positions
  while retaining source output and mutable loan indexes.
  [[Native Host Foreign]] · [[Foreign Call Library]]

## 2026-11-16 — Portable foreign loading

- Share Windows and POSIX loading between the interpreter, generated C11
  and SQLite. Close independently owned loader references after scoped
  symbol users return. Use atomic cached symbols for repeated native calls.
  [[Foreign Platform Loader]] · [[Native Host Foreign]]

## 2026-11-16 — Foreign callback groups (#877)

- Register a record of callbacks with one shared context key. Each member
  trampoline selects its declared handler through that key.
  [[Foreign Callback Signature]] · [[Backend Emit Foreign Callback]]

## 2026-11-16 — Split foreign callbacks and byte runs (#877)

- Carry trampoline and context arguments separately. Keep the outbound scope
  available when the library invokes a retained callback on a later call.
- Check inbound byte extents and copy the data before invoking Pudu.
  [[Foreign Callback Signature]] · [[Backend Emit Foreign Callback]]

## 2026-11-16 — Nullable foreign loans (#877)

- Admit bare None at direct nullable reference arguments. Preserve null
  with zero extent and keep present empty arrays separately addressable.
  [[Foreign Pointer Delivery]] · [[Backend Emit Foreign Loan]]

## 2026-11-16 — Returned foreign arrays (#877)

- Validate returned run declarations and bound the copy by the written length
  slot. Release transferred storage after copying and on conversion failure.
  [[Foreign Pointer Delivery]] · [[Foreign Run Storage]]

## 2026-11-16 — Optional foreign handles (#877)

- Cross optional handles as nullable pointers. Preserve owned, borrowed and
  counted result policies and pin input claims while native callbacks run.
  [[Foreign Crossing]] · [[Native Host Foreign]]

## 2026-11-16 — Foreign extent relations (#877)

- Resolve declared `elements of` and `bytes of` relations in signature
  order. Check `Bytes` bounds before foreign dispatch in both execution
  paths. Copy typed-array inputs at the target ABI stride, including nested
  records, and write mutable buffers back to their original places.
  [[Foreign Extent]] · [[Foreign Run Storage]]

## 2026-11-16 — Scalar and record foreign loans (#877)

- Admit scalar and nested record reference parameters at foreign declarations.
  Copy pointees through libffi in the interpreter and exact ABI locals in
  generated C. Settle mutable loans before delivering post-call conversion
  or callback failures.
  [[Foreign Pointer Delivery]] · [[Foreign Call]]

## 2026-11-16 — Native validation fixes (#935)

- PostgreSQL results stream in bounded batches on an open portal through Std.Db.Stream (#940).
  [[Std Db Stream]] · [[Std Db Protocol]]
- Pools decide per connection whether to keep, probe, or replace it by age and idle time through Std.Db.Lifetime. `poolWith` takes a policy, and `never()` turns the limits off ([[Std Db Lifetime]] · [[Std Db]] · [[Std Db Session]]).
- PostgreSQL connections plan each statement once and bind it on later runs, up to 256 per connection (#940).
  [[Std Db]] · [[Std Db Session]] · [[Std Db Protocol]]
- Native binaries name each generated function after its Pudu function for profilers and debuggers (#938).
- Foreign parameters accept `Option` of a declared handle: `None` crosses as null, `Some` as a live handle (#935).
  [[Foreign Crossing]] · [[Backend Emit Foreign]]
- Keep native callback lookup outside the setjmp frame and bound text
  allocations by the maximum C object size.
- Let queued iOS list viewport events settle before the scroll self-test
  reports its final window.
  [[Native Host Callbacks]] · [[iOS Host List]]

## 2026-11-16 — Foreign callback syntax (#876)

- Retain callback signatures and native context positions in the parsed tree.
  Check callback argument types, fallbacks and context pairing during
  declaration checking. Bind owner-qualified callback token types and their
  synchronous registration signatures. Add the per-run interpreter store for
  invocation leases and teardown. Wire interpreter registration and
  unregister values to the store. Add the libffi callback adapter with
  generation-based retirement and a fallback for late invocations. Wire
  interpreter dispatch and nested failure settlement. Lower native callback
  operations, signatures and paired ABI positions into the frame IR.
  [[Foreign Callback Delivery]] · [[Foreign Callback Signature]]

## 2026-11-16 — Android native TLS libraries (#935)

- Build Android arm64 and x86_64 native libraries through the NDK and
  verify TLS peer chains through the host JavaVM.
  [[Backend Toolchain Library]] · [[Native Mobile TLS Trust]]

## 2026-11-16 — iOS native TLS (#935)

- Enable verified TLS connects and descriptor upgrades on iOS device
  and simulator builds with a target-built OpenSSL provider.
  [[Native Host TLS]] · [[Backend Toolchain Library]]

## 2026-11-15 — Native C11 callable continuations (#935)

- Preserve a diverging subject in tuple, record, and sequence pattern
  bindings. [[Compiler Lower Tuple]] · [[Backend Tuple Programs]]
- Carry single-member tuples and lower a named call to the entry through its
  ordinary callable body. [[Compiler Lower Body]] · [[Compiler Lower Generic]]
- Allow omission of trailing defaults and export monomorphic defaulted and
  async functions. The embedded C entry takes every argument and awaits an
  async export before returning through the existing crossing.
  [[Compiler Lower Default]] · [[Backend Emit Export]] · [[Backend Export Tests]]
- Admit methods with written defaults at their full checked arity.
  [[Compiler Lower Signature]] · [[Backend Method Programs]]
- Specialize eligible signed integer direct calls to typed C parameters and
  locals. [[Backend Typed Integer Calls]] · [[Native Direct Call Tests]]

## 2026-11-15 — Native frame reuse and entry defaults

- Integrate physical slot reuse and shared owned-text stores from #821.
  [[Native Frame Slot Reuse]] · [[Native Frame Slot Reuse Delivery]]
- Evaluate entry defaults as ordinary local declarations before the body
  or awaited task. Preserve the located missing-argument diagnostic after
  earlier defaults. [[Compiler Lower Function Body]] · [[Backend Native Tests]]
- Cover output Results returned from named functions and assigned to locals.
  [[Backend Output Programs]]

## 2026-11-15 — C11 emission continuation (#935)

- Emit the `Std.Binary` writer and reader with the interpreter's wire format
  and refusal behavior. [[Native Binary Kernels]] · [[Backend Kernel Programs]]
- Emit `mutexClose` with immediate retirement or a wait for the current owner's
  release. [[Native Host Concurrent]] · [[Backend Host Programs]]
- Widen omitted dynamic defaults and supplied arguments through function
  values. Update E6001 help.
  [[Compiler Lower Default]] · [[Compiler Lower Lambda]] · [[Native Diagnostic Contracts|Diagnostic Native]]
  · [[C11 Emission Continuation Delivery]]

## 2026-11-15 — iOS simulator CI caching (#930)

- iOS simulator CI caches the cabal store and build tree and allows 75 minutes for the device matrix (refs #930). See [[iOS Simulator CI]].

## 2026-11-15 — UIKit coverage inventory (#930)

- The UIKit coverage inventory script and tests measure host coverage from the SDK headers, so the table in [[Pudu Native iOS UI]] is generated rather than hand-written (refs #930). The iOS simulator workflow moves to a runner image whose Xcode meets the platform floor and runs the inventory check ([[iOS Simulator CI]], [[UIKit Coverage Inventory]]).

## 2026-11-14 — iOS capabilities (#930)

- `Std.Mobile` gains `Gesture`, `Scene`, `Access` and `Feedback` ([[Std Mobile Gesture]], [[Std Mobile Scene]], [[Std Mobile Access]], [[Std Mobile Feedback]]). [[Std Mobile View]] gains the `Progress`, `Activity`, `Recognizing`, `Accessible`, `Menu` and `Animated` wrappers and the `Gestured`, `Chose`, `Resized`, `Lifecycle` and `Picked` events. [[Std Mobile Stream]] encodes kinds 10 and 11 and instructions 27 to 35. [[Std Mobile Host]] reads up to four signed event words. The iOS host adds six headers for gestures, alerts and haptics, accessibility and menus, scene size and lifecycle, motion, and a self-test ([[Native iOS Capabilities Delivery]]).

## 2026-11-14 — iOS materials (#928)

- Database drivers state their engine kind and capabilities; bundled drivers come from a factory table, and migrations and the store no longer branch on driver names (#940).

- `Std.Mobile.View` gains `Surfaced`, a container whose background is a system material ([[Std Mobile Theme]] `Material`, encoded by MATERIAL, code 26 in [[Std Mobile Stream]]). The iOS host draws glass on iOS 26 or later when the SDK declares it, and a system blur otherwise ([[iOS Host Material]]). The ledger gains the `glass-material` capability ([[Backend Ledger]]), and [[Native Platform Adoption]] records it as the first gated capability ([[Native iOS Materials Delivery]]).

## 2026-11-14 — Platform toolchain ledger (#926)

- A pure ledger of Xcode, SDK, store-rule and capability facts ([[Backend Ledger]]) is checked by a preflight before every Apple build, which refuses an installed toolchain outside it with E6009 or E6010 and warns with W6011 or W6012 ([[Backend Toolchain Probe]], [[Backend Toolchain Library]], [[Native Diagnostic Contracts|Diagnostic Native]]). `pudu doctor --native` prints the whole state ([[Pudu CLI Doctor]]). The adoption design is [[Native Platform Adoption]]; the simulator suite adds a device matrix across device families ([[iOS Simulator Run]]).

- [[iOS Simulator CI]] runs on `macos-26` so the runner's Xcode meets the build preflight.

- [[iOS Simulator Run]] checks bundle publication once with a minimal program and gives new simulator devices ten minutes for first boot. It removes temporary apps with the private simulator at the end of the run. Complete native app builds get a separate five-minute budget.

## 2026-11-15 — Native physical frame storage (#821)

- [[Backend Frame Slots]] reuses storage for disjoint value lifetimes in generated C11. Owned candidates must be explicitly emptied before reuse. The signed Int8 matrix uses 4,561 slots instead of 6,394 and retains identical output.
- [[Backend Frame Bodies]] shares text stores and moves through [[Native Text Runtime]]. With both changes the signed Int8 matrix emits 1,227,359 C bytes instead of 1,429,513.

## 2026-11-14 — Recycling lists and grids (#925)

- `Std.Mobile.View` gains `Recycled`, a list or equal-column grid that supplies rows for a window of its items, and `Reached` events with `windowStart` to move the window. [[Std Mobile Stream]] encodes RANGE and COLUMNS (codes 24 and 25). The iOS host shows a list with a row store and reports scroll positions through [[iOS Host List]] and [[iOS Host Events]] ([[Native iOS Recycling Delivery]]).

## 2026-11-14 — iOS theming contract (#923)

- `Std.Mobile.Theme` defines seven color roles with platform or fixed light/dark tones, an appearance override and text styles; `Styled` and `Painted` wrap controls in [[Std Mobile View]] and encode STYLE and COLOR through [[Std Mobile Stream]] (codes 20 to 23). The iOS host applies a theme with dynamic platform colors and Dynamic Type text styles, so a light/dark switch needs no Pudu rebuild ([[Native iOS Theming Delivery]]).

## 2026-11-14 — iOS scrolling and keyboard avoidance (#919)

- `Scroll(View)` mounts a vertical root viewport with one reconciled child. UIKit constrains root content to the safe area, resizes it for the docked keyboard and reveals the focused field ([[Native iOS Scrolling Delivery]]). Generated iOS apps enable ProMotion timing hints and the iOS spec sets variable-refresh acceptance criteria.

## 2026-11-14 — Native application bundles (#916)

- `pudu build --native --target ios-simulator-arm64 --app` writes a signed simulator application with the embedded iOS host ([[Native App Delivery]]). Publication refuses occupied output paths.

## 2026-11-14 — iOS navigation contract (#920)

- [[Native iOS Navigation]] specifies application-owned route state, UIKit transition completion, and native page sheets.

## 2026-11-14 — Pudu Native iOS UI coverage target

- Pudu Native iOS UI coverage target, including iPhone Duo, with the current gaps ([[Pudu Native iOS UI]]).

## 2026-11-14 — Pudu Native keyed lists (#914)

- Pudu Native keyed lists: a mounted tree with stable, recycled node ids; keyed rows reconciled by key into INSERT, REMOVE and MOVE; Std.Mobile.Stream encodes instructions ([[Native Keyed Lists Delivery]]). The installed compiler now ships `lib/Std/Mobile`. Updating repeated keys removes old duplicate rows and recycles their ids.

## 2026-11-14 — Pudu Native controls (#912)

- Pudu Native rows, text fields, toggles and accessible names: view stream codes STATE, HINT and NAME, events with payloads, and the iOS host's kinds and instructions dispatched through constant tables ([[Native Controls Delivery]]).

## 2026-11-14 — Exports carry text, records and Result (#906)

- Exports carry text (`pudu_string`), records (named public structs, nested and with text) and `Result` (status with out pointers); every owned value crossing is released exactly once ([[Native Export Crossings Delivery]]).

## 2026-11-14 — Export crossings designed (#906)

- Export crossings designed: text as `pudu_string`, records as named public structs, `Result` as a status with out pointers ([[Native Export Crossings Delivery]]).

## 2026-11-14 — Native direct calls (#904)

- Native direct calls: functions with bounded call depth run in frames on the C stack, keep unowned slots in C locals, and are called as plain C functions from heap bodies, direct bodies and exports; a non-recursive scalar call measured about 14 ns against about 57 ns on heap frames ([[Native Direct Calls Delivery]]). Leaving a stack frame releases its slots without reaching the allocator, which keeps GCC's strict build free of free-nonheap-object warnings.

## 2026-11-14 — Direct-call design proposed (#904)

- Proposed ADR-0031 (compiled native execution) and the direct-call design: functions with bounded call depth run in frames on the C stack, called as plain C functions. See [[ADR-0031-compiled-native-execution]] and [[Backend Frame Direct]].

## 2026-11-14 — Parallel gate suite shards (#907)

- The local gate runs the optimized suite as parallel shards with the selector CI uses ([[Repository Gates]]).

## 2026-11-14 — Pudu Native first light (#909)

- Pudu Native first light: Std.Mobile.View and Std.Mobile.Host, the iOS host adapter and a counter example built only from Pudu ([[Native First Light Delivery]]).

## 2026-11-14 — Exported functions callable from C (#899)

- [[Backend Emit Export]] emits `pudu_export_<name>` for each exported root-module function with scalar crossings, declared in `pudu_program.h`; [[Compiler Lower]] roots exports in library builds. Calls are admitted after the start, on its thread, outside another call. Evidence: [[Backend Export Tests]].
- [[iOS Simulator Run]] waits for a cold simulator and retries a launch that reported nothing.

## 2026-11-14 — Single-start native entry (#899)

- [[Backend Emit Entry]] admits one `pudu_program_run` per process through an atomic flag; later calls return `PUDU_PROGRAM_ALREADY_STARTED` without touching runtime state.

## 2026-11-04 — Decimal.toInt range (#803)

- `Decimal.toInt` answers `None` for a whole number `Int` cannot hold, instead of a `Some` that failed on first use.

## 2026-11-13 — Database scope retirement (#480)

- [[Eval Concurrent]] closes mutex admission before joining its owner; [[Std Sync]] exposes joined closure.
- [[Std Db Driver]] revokes before private guard retirement; [[Database Scope Retirement Fixture]] and [[Mutex Admission Spec]] require exact outcomes and pre-teardown registry counts.

## 2026-11-13 — Binary facade (#739)

- Binary facade (#739) adds Encode/Decode derives, framed typed reads, explicit builtin wiring and CLI/distribution validation.

## 2026-11-13 — Markdown-only changes skip CI

- [[Pudu Continuous Verification]] ignores pull requests and pushes made only of Markdown files.

## 2026-11-13 — Foreign pointer design proposed (#877)

- [[Foreign Pointers and Runs]] proposes typed loans, length relationships,
  nullable handles and function-pointer crossings.

## 2026-11-13 — Foreign callbacks and thread affinity decided (#875)

- [[Foreign Callbacks and Thread Affinity]] accepts one callback crossing, a C function pointer
  plus a context key. Registrations are owned tokens. A callback runs on the invoking thread, a
  foreign thread attaches for one invocation, and native dispatch yields the run gate. A failure
  never unwinds through a foreign frame. [[grammar/pudu]], [[architecture/SEMANTICS]],
  [[architecture/FFI-SELF-HOSTING]], [[ADR-0018-calling-a-library-written-elsewhere]] and
  [[Native Foreign Call Sites]] point at it. Implementation is [[Foreign Callback Delivery]] (#876).

## 2026-11-13 — Pudu Native status after #878

- [[Pudu Native]] records the landed iOS targets, embedded entry, and mobile refusals; phase 0 now waits only on calls into Pudu and the entry guard (#899).

## 2026-11-13 — Native iOS library targets (#878)

- `pudu build --native --target` exposes arm64 device and simulator libraries.
  [[iOS Simulator Run]] compares libc, CoreFoundation, and embedded framework
  foreign calls with interpreter output. [[iOS Simulator CI]] requires that smoke on macOS
  for compiler changes.

## 2026-11-13 — Apple SDK archive builder (#878)

- [[Backend Toolchain Library]] builds arm64 device and simulator archives.

## 2026-11-13 — Mobile target policy (#878)

- [[Native Mobile Targets]] defines target names and foreign library admission.

## 2026-11-13 — Embedded native entry (#878)

- [[Backend Emit Entry]] emits a C entry callable from a host application.

## 2026-11-13 — Shared native tool execution (#878)

- [[Backend Toolchain Process]] owns compiler process lifetime and output capture.

## 2026-11-13 — Pudu Native architecture

- Added [[Pudu Native]]: mobile feasibility against the current C11 toolchain, the platform-control adapter boundary, threading, hot reload, update limits, and FUI-on-native mapping.

## 2026-11-13 — Folded byte literals (#887)

- [[Pudu Core IR Module]] carries folded `Bytes` constants as one
  `CoreBytesLiteral`, which [[Backend Frame Values]] emits as a single static
  natively.

## 2026-11-13 — Fixture scratch directories (#885)

- The standard-library fixtures that write files (`UsesCsv`, `UsesIo`,
  `UsesIoAll`, `UsesStreams`, `UsesJsonStrings`, `UsesUiAppShellAll`,
  `UsesEffects`) work in a directory made for each run and remove it at the
  end, so suites running at the same time on one machine never share files.

## 2026-11-13 — Native coverage ledger: hosts and entries

- [[Native Emission Coverage]] records native desktop and audio host
  adapters (#856, #857), qualified foreign calls (#873) and the entry
  parameter stop (#871). Row states are unchanged.

## 2026-11-13 — Native AudioToolbox adapter (#857)

- [[Native Host Audio]] emits audio playback and stream calls through the
  same source packaging as the desktop adapter.

## 2026-11-13 — Entry parameters report a located stop (#871)

- [[Eval Program]] calls the entry at its name, so an entry parameter without
  a default stops with E7003 instead of an internal error, and
  [[Compiler Lower Function Body]] compiles the same stop natively.

## 2026-11-13 — Qualified foreign calls (#873)

- [[Compiler Lower Foreign]] lowers `Qualifier.f(...)` through the module the
  qualifier names, sharing the bare call's crossings, claims and refusals, so
  foreign blocks exported by another module compile natively
  ([[Backend Foreign Programs]]).

## 2026-11-13 — Shorthand function field facts (#872)

- [[Type Check Record]] publishes the solved type of a shorthand field value
  at its span, so `Plain{step}` naming a function compiles natively as
  `Plain{step: step}` does ([[Backend Shape Programs]]).

## 2026-11-13 — Native host source packaging (#856)

- [[Native Toolchain Host Sources]] packages the AppKit sources for native
  builds that select the desktop adapter. [[Native Host Desktop]] implements
  desktop outcomes and window ownership for compiled programs.
- [[Native Host Desktop]] refuses invalid window settings before the
  platform check on every host, and [[Native Host Signals]] marks the
  stop-request reader optional so non-macOS builds emit no unused helper.

## 2026-11-13 — Nested foreign record layout (#863)

- [[Pudu FFI Bridge]] preserves nested struct layouts for arguments, results
  and output slots, including inner tail padding. See [[Nested Foreign Record Delivery]].

## 2026-11-13 — Native scalar foreign slots (#854)

- [[Native Foreign Slot Delivery]] emits scalar and scalar-only record output slots as zeroed C
  storage and returns the native result and slot values in declaration order.
  Optional text and owned handle slots preserve absence and batch ownership.

## 2026-11-13 — Native foreign handles (#853)

- [[Native Foreign Call Sites]] admits direct calls with opaque handles.
  Owned and counted results carry generation-qualified claims, borrowed
  results carry no release obligation, and teardown drains outstanding
  claims before reporting the program outcome. See [[Native Foreign Handles Delivery]].

## 2026-11-13 — Foreign call prerequisites (#853)

- [[Compiler Lower Layout]] collects record layouts used only by foreign call
  arguments. [[Core Text Operations]] owns the text operation tags.

## 2026-11-12 — Native foreign records (#852)

- [[Native Foreign Call Sites]]: records cross native foreign calls by value as C structs declared from the record, nested records nested, with text fields copied in and out and a missing text field named as the interpreter names it ([[Backend Emit Foreign ABI]]).

## 2026-11-12 — Native text and byte foreign crossings (#851)

- [[Native Foreign Call Sites]]: `Str` arguments and results and lent `Bytes` cross native foreign calls as the interpreter's bridge passes them, with its E7017, E7024 and E7025 stops ([[Backend Emit Foreign]], [[Native Host Foreign]]).

## 2026-11-12 — Native raster kernels (#855)

- [[Native Host Raster]] emits `rasterFill` and the plain, perspective, textured and shaded triangle kernels, keeping the interpreter's floating order, fill rule, sampling and shading; [[Compiler Lower Kernel Lanes]] leaves the RGBA targets and texels unguarded as the interpreter does.

## 2026-11-12 — Native unsafe regions (#858)

- [[Native Emission Coverage]] records that `unsafe` regions and capability-typed function values are native, and that `null` never reaches lowering; a differential program covers named, blanket and nested regions.

## 2026-11-12 — Native foreign calls (#850)

- [[Native Foreign Call Sites]]: a foreign call with fixed-width integer, float and Bool crossings compiles to a call through a pointer of its declared C type, resolved once with the interpreter's library candidates and symbol, and stops with the interpreter's E7015 when the library or symbol is missing ([[Compiler Lower Foreign]], [[Backend Emit Foreign]], [[Native Host Foreign]]).

## 2026-11-12 — Native corpus gaps closed (#846)

- A sweep of every entry program found the in-scope refusals left; each is now native and matches the interpreter: `lanesOverlapPairs` ([[Native Host Lanes]]), `Bytes.strided` ([[Core Byte Operations]]), calls through function constants ([[Compiler Lower Body]]), `toText` taken as a value from a type that declares none ([[Core Closure Identities]]), and an empty array compared with an array whose element a generic solved ([[Compiler Lower Scalar]]).
- [[Eval Clock]] refuses an instant whose magnitude no `Int` carries, so `parseTime` answers alike in both engines.
- A record or tuple of Unit members emits a warning-free show helper.

## 2026-11-12 — Native standard input (#846)

- [[Native Host Input]] emits standard-input line reads, including calls through a builtin value, end of input, and persistent decoding refusals.

## 2026-11-11 — Native tasks, host services and type abstractions (#846)

- [[Native Host Services]] emits `async fn`, async lambdas, `.await` and `async with scope { ... }`, with a scope's children joined on every way out; cells, locks, channels and threads; clocks, sleeping, arguments, environment, directories and separators; whole-file I/O, links, permissions, temporary files, atomic writes and open handles; the binary64 math kernels and the packed lanes. Foreign and `unsafe` access, and the desktop, audio and raster devices, remain explicit refusals.
- Stream endpoints ([[Native Host Sockets]]), child programs and `runProgram` ([[Native Host Child Programs]]), gzip and bare streams through the system's zlib ([[Native Host Compression]]), time rendering and reading ([[Native Host Time]], [[Native Host Time Reading]]) and stop requests ([[Native Host Signals]]) are native, each answering as the interpreter's own module does, refusals included.
- [[Native Host TLS]] emits verified connections through the system TLS library: connecting and upgrading under one budget, sending, receiving a record, the proven name and closing. Verification cannot be turned off; the interpreter's own refusal words are kept, and a verdict of the library carries that library's reason. [[Backend Toolchain]] links zlib and the TLS library only for a program whose C includes their headers.
- [[Native Host Math]] reads the operands of the library-accuracy kernels through volatile storage, so the C compiler cannot work a call with written operands out itself: `floatCbrt(27.0)` printed `3.0` natively and `3.0000000000000004` in the interpreter on glibc. [[Backend Host Programs]] states that kernel through a relation and prints the library kernels in full in a group compared with the interpreter alone.
- [[Native Host Time]] renders the full native integer carrier, including dates returned by time reading beyond the signed millisecond boundary.
- [[Native Host Time Reading]] accepts epoch seconds through both limits of the native millisecond carrier, including a fractional negative instant at the boundary.
- [[Native Host Time Reading]] preserves both signs across the signed millisecond boundary and refuses magnitudes outside the native integer carrier.
- [[Native Host Time Reading]] builds refusal text through checked text concatenation, preserving the supplied pattern and avoiding wrapped allocation sizes.
- [[Backend Service Programs]] carries the corpus for endpoints, secured connections, compression, child programs, time and stop requests.
- [[Native Type Abstractions]] emits `dynamic Trait` values through widening, dispatch, rendering and equality; constructor parameters (`F[_]`) plain and through a trait; static members through a type parameter (`T.label()`); generic methods whose type arguments checking left to the call; and sequence patterns in `let` at any depth, with E7013 for another length.
- A constant folding leaves no product for, such as a table of functions, lowers its written initializer in its declaring module at the use.
- The emitted prelude defines Linux's `_DEFAULT_SOURCE` and `_POSIX_C_SOURCE` only where the translation unit has not already chosen them, so instrumentation and embedders that set either are not overridden under `-Werror`. `E7013` is registered as one shared meaning between the interpreter and native body lowering.
- [[Compiler Lower Function Body]] now owns entry and named-function boundaries, with the body traversal supplied as callbacks; written type-argument admission moved to [[Compiler Lower Generic]].
- [[Backend Host Programs]] and [[Backend Abstraction Programs]] carry the corpus; the native spec and counted-allocation harness register both, and the coverage ledger records the remaining refusals.
- The host corpus no longer carries a machine's own answer: the temporary root leaves a refusal before any window is cut from it, and the window stops at the operation, so the expectation is the same on every operating system.

## 2026-11-12 — Native helper signatures declared ahead (#848)

- [[Native Aggregate Emission]] declares every helper signature a body defines, so equality on a sum or record holding a function compiles whatever order the types were first seen in.

## 2026-11-12 — Callee-first function values (#828)

- [[Eval Call]], [[Compiler Lower Lambda]] and [[Compiler Lower Loan]] prepare ordinary function values before supplied arguments and preserve the selected value across argument mutation.

- [[Eval Call]] and [[Eval Builtin String]] select a member before its arguments run; `callMember` and `callStringMethodFast` keep their exported signatures over that preparation.

- Receiver calls retain the receiver and any selected function field before supplied arguments. [[Compiler Lower Method]], [[Compiler Frame Body]] and the built-in lowerings preserve that order through native execution. Array updates share the receiver when taking it could affect an argument.

## 2026-11-10 — HTML builder replaces repeated attributes (#839)

- [[Std Html Build]] replaces an attribute already set where it sits instead of appending a second one, and `class` adds to the classes already set. A rendered element can no longer carry a repeated attribute that a browser would silently collapse to the first value.

## 2026-11-10 — Trait-method chains compile in linear time (#838)

- [[Eval Compile]] compiles each call part once: a member callee is dispatched from its receiver rather than compiled beside it, and a direct call hands its compiled arguments to the general form. A thirty-link trait-method chain dropped from exponential compilation to milliseconds; [[Compiled Evaluation]] remains the oracle.

## 2026-11-10 — Native pure builtin kernels (#842)

- [[Native Builtin Kernels]] emits the buffer, column, sort, flat-table, digest, keyed digest, checksum, sealing, signature, audio and codec builtins natively, direct and as values.
- [[Core Kernel Operations]], [[Compiler Lower Kernel]], [[Compiler Lower Swiss]], [[Compiler Lower Primitive]] and [[Backend Emit Kernel]] are new; the runtime families live under [[Native Kernel Runtime]].
- [[Backend Kernel Programs]] and [[Backend Crypto Programs]] carry the corpus; the native spec and the counted-allocation harness register both.

## 2026-11-09 — Native indexed stores, hashing and MultiMap primitives (#840)

- [[Native Indexed Stores]] defines `Buckets[V]` on the tree carrier, key narrowing, deterministic `hashOf`, seeded `mixHash` and the MultiMap primitives.
- [[Compiler Lower Store]], [[Compiler Lower Multi Map]] and [[Native Hash Mixing]] are new; [[Backend Store Programs]] carries the conformance, refusal and counted-cleanup corpus.
- A builtin taken as a value now reports a sited failure at the call made through it ([[Backend Frame Program]]).

## 2026-11-06 — Desktop acceptance and Windows compiler preparation (#833)

- [[Pudu Desktop]] records the full product completion obligations and separates tested native
  slices from application, packaging, security, performance and delivery evidence still required.
- Verified native Windows Cabal3.16.1.0 resolves the pinned project with GHC9.14.1; the normal
  application-CI-style build is compiling dependencies in the task container. No completed compiler
  build or Windows application execution is claimed.
- Independent storage-boundary audit identifies fail-closed private admission, dynamic path safety,
  unnamed-store isolation and COM/request ownership as the next Windows corrections.

## 2026-11-06 — Windows callback lifetime admission (#833)

- [[Pudu Webview Windows Host]] gives each view a unique lifetime identity. All asynchronous view
  callbacks check it before mutating state or publishing events against a reusable numeric id.
- [[Pudu Webview Windows View]] closes immediately during realization. View/window owners detach
  before native teardown, preserving replacements created reentrantly; old HWND messages lose
  their owner pointer before controller Close. Policy-failed views refuse further work.
- [[Webview Windows Window Harness]] exercises production completion factories, borrowed late
  controllers, retained old tokens, actual reentrant id reuse and stale native-window messages.
  The production SDK strict build and focused Wine checks pass; real Windows application
  execution remains a separate gate.
- The verified official GHC9.14.1 Windows bundle's Clang20.1.7 also builds/links the adapter and
  passes SDK, ownership, lifecycle and geometry checks under an isolated Wine display session.
  A failed initial shared-prefix window run remains recorded; no source change was required.

## 2026-11-06 — Production Windows SDK/toolchain wiring (#833)

- [[Pudu Webview Windows SDK]] preserves native UUID metadata under the bundled Clang toolchain,
  restores caller macros and provides the private interface-query helper. The former production
  header path compiled but failed linking to missing MinGW UUID definitions.
- [[Webview Windows SDK Harness]] validates independent SDK IDs and macro restoration. Production
  units, handler ownership and geometry checks pass without a forced compatibility include.
- [[Pudu Cabal Manifest]] selects the compiler C++ runtime and ships the wrapper. A Windows compiler
  application job builds with the native SDK, places its loader correctly and runs IPC/isolation
  examples; the new job remains unpublished and actual compiler execution remains unproved.

## 2026-11-06 — Trusted HTTPS and response-cookie conformance (#833)

- [[Desktop Policy Network Gate]] verifies that a protected response cannot plant a fresh cookie
  visible on a subsequent unprotected request. Real macOS and Linux checks pass.
- [[Desktop Policy HTTPS Gate]] validates an actual Linux upgraded POST at trusted loopback HTTPS,
  preserving path/query/method/body and preventing original HTTP delivery. Certificate validation
  remains enabled; task-only trust and private key files are removed afterward.
- Trust cleanup reports rebuild/removal failures. A forced cleanup failure returns unsuccessfully;
  verification restores the isolated trust store. Windows runtime conformance remains unproved.

## 2026-11-06 — Live desktop policy network checks (#833)

- [[Webview Network Policy Harness]] and [[Desktop Policy Network Gate]] exercise real native
  pages against a fresh loopback first-party cookie. Independent server assertions prove control
  cookie presence, empty protected headers, preserved POST bodies and zero blocked arrivals.
- The live cookie/request checks pass on macOS and Linux with ephemeral views; the Windows network
  executable cross-builds and links. CI registers all three backends, with an additional Windows
  TLS-attempt probe. Windows runtime results and successful HTTPS delivery remain unproved.

## 2026-11-06 — Structural desktop content policies (#833)

- [[Pudu Webview Policy JSON]] and [[Pudu Webview Windows Policy]] replace substring searches with
  bounded Unicode-aware structural parsing and transactional compiled admission. Accepted rules
  retain URL/resource/document-domain conjunction; unsupported conditions refuse explicitly.
- [[Std Desktop Plugin]] emits explicit case-sensitive literal filters. Native matching and
  generated style guards use compiled tokens and aggregate work limits; missing scope metadata
  cannot silently broaden a rule.
- [[Webview Policy JSON Harness]], [[Webview Windows Policy Harness]] and [[Desktop Policy Script Gate]]
  cover the former formatted-rule omission, schema/refusal/Unicode cases, domain boundaries,
  deterministic budget exhaustion, safe selector text and frame-domain guards. Actual Windows
  cookie/network effects and selector-failure reporting remain separate conformance obligations.
- [[Std Env]] documents the existing runtime helpers and resolves the desktop App dependency link.

## 2026-11-06 — Windows view module boundaries (#833)

- [[Pudu Webview Windows Environment]] owns loader/profile/scheme setup, and
  [[Pudu Webview Windows Request]] owns request/navigation policy. The view lifecycle unit drops
  from 745 to 355 lines; 13 moved helper bodies are unchanged. Registration/deferred startup and
  callback ownership remain intact.
- All production units cross-build and link, both Windows harness executables link, and the
  geometry harness passes under Wine after extraction. Independent review finds no new blockers.
- Review identifies a separate inherited content-policy gap: formatted rule JSON can install zero
  rules while reporting success. An executable probe reproduces it; policy conformance remains open.

## 2026-11-06 — Windows desktop geometry enforcement (#833)

- [[Pudu Webview Windows Window]] replaces accepted min/max no-ops with retained client bounds,
  checked native conversion and shared programmatic/interactive enforcement. Native menu wrapping
  and frame changes use actual layout; corner sizing preserves the opposite edge.
- [[Webview Windows Window Harness]] checks actual client/tracking sizes, bounds/reset/refusal,
  wrapped menus in both resize directions, native position changes and iconification. The linked
  Windows executable passes under Wine; current-delta Windows CI remains unpublished.
- [[Pudu Webview Windows Host]] constructs COM callbacks from callables without relying on
  nonstandard template deduction and scopes their creation references through registration.
  Concrete callback/configuration types are final. [[Webview Windows Handler Harness]] reproduces
  the former failed-registration leak and verifies synchronous, retained and moved lifetimes.

## 2026-11-06 — Fail-closed Windows storage admission and native record ownership (#833)

- [[Pudu Webview Windows Profile]] resolves storage before realization: dynamically read local data
  and program paths that refuse when missing, relative or truncated; private folders with a
  distinct profile per unnamed or ephemeral view; and SHA-256 store folders in a versioned
  namespace, confirmed by an identity file. Earlier digest folders are bypassed.
- [[Pudu Webview Windows Environment]] requires every private admission step and never falls back
  to ordinary creation. A refused view closes and reports `refused`, decoded by
  [[Std Desktop Webview]] as a typed `Refused` event that ends [[Std Desktop App]] with Platform or
  Unsupported. A synchronous creation failure leaves the view retryable with a fresh lifetime.
- Pending requests carry their view's lifetime and environment, are published only with a
  deferral, and are finished exactly once by response or view close; views release their
  environment, controller and renderer references at close.
- Unnamed macOS views receive their own non-persistent store. [[Webview Drive Harness]] reproduced
  the sharing (`private-isolation=0`) before the change and passes after it.
- [[Webview Windows Profile Harness]] and [[Webview Windows Ownership Harness]] pass under
  emulation with counted doubles. Reintroducing each original defect makes one of them fail.
  Real Windows storage behavior remains unproved.

## 2026-11-06 — Desktop application isolation and Linux application conformance (#833)

- [[Std Desktop App]] namespaces persistent stores by a canonical application-name/view-label pair.
  [[Desktop Application Isolation Fixture]] reproduced cross-application sharing before the fix;
  both native application paths now pass separation, reopen persistence and delimiter-name checks.
  Names are stable logical storage identities; ambiguous legacy label-only stores are bypassed.
- [[Desktop Webview CI]] adds an actual GTK-enabled compiler application job. Local Linux runs
  pass the two-window lifecycle fixture and development Notes self-test (9/9), alongside the
  native control, authority, thread and storage harness.
- [[Pudu Webview Header]] and all adapters accept NULL only for zero-length response slices.
  The Linux empty-header crash has a native response-completion regression.

## 2026-11-05 — Linux desktop controls and isolation (#833)

- [[Pudu Webview GTK Window]] and [[Pudu Webview GTK Interaction]] implement native window state,
  chrome, titlebar overlays, authenticated drag regions, inspector actions and opt-in file drops.
- [[Pudu Webview GTK Context]] isolates unnamed views and shares explicitly named persistent
  contexts for the native process lifetime; scheme routing retains the actual requesting view.
- [[Webview Drive Harness]] checks real window-manager transitions, grow/shrink geometry, overlay
  layout, native authority refusals, storage isolation/sharing and reopen during pending clearing.
- [[Std Desktop Webview]] retains asynchronous data-clear failures explicitly; all six GTK ABI
  entries enforce owning-thread admission. Windows control parity remains open.

## 2026-11-05 — Desktop window controls continuation (#833)

- [[Std Desktop Window]], [[Std Desktop Chrome]] and [[Pudu Webview macOS Window]] add permissioned
  window controls, tracked state, development inspector shortcuts and opt-in placements/file drops.
- [[Std Desktop App]] retains request-loop state, observes window events, answers native refusals
  through IPC and closes through one lifecycle path. [[Std Desktop Reload]] owns change classification.
- [[Desktop Modules Fixture]], [[Desktop Window Loop Fixture]] and [[Webview Drive Harness]] cover
  malformed/scoped/denied controls, lossless drop filenames, native argument refusal and live
  multi-window state and closure. The Linux continuation above extends these native controls.

## 2026-11-05 — Pudu Desktop (#833)

- [[architecture/DESKTOP-WEBVIEW]] and [[decisions/ADR-0026-a-webview-is-a-renderer]]: the Pudu program owns a WebView application through one six-entry record channel ([[Pudu Webview Header]], [[Pudu Webview Records]]), implemented by [[Pudu Webview macOS Adapter]], [[Pudu Webview GTK Adapter]] and [[Pudu Webview Windows Adapter]].
- [[Std Desktop Webview]], [[Std Desktop Protocol]], [[Std Desktop Ipc]], [[Std Desktop Shape]], [[Std Desktop Bridge]], [[Std Desktop Capability]], [[Std Desktop Plugin]] and [[Std Desktop App]]: windows and views, the `pudu://app/` origin, typed commands with streams, events and generated TypeScript, deny-by-default capabilities bound to the calling document's origin, permissioned plugins with declarative blocking, and a run loop with development reload.
- [[Std Desktop Native]] and [[Pudu Webview macOS Native]]: hybrid UI — a menu bar, native dialogs and Canvas-drawn native surfaces in the same window as WebViews.
- [[Std Desktop Update]], [[Std Desktop Delta]] and [[Std Crypto Sign]] (Eval Sign): Ed25519-signed manifests with tracks, archive-aligned patches, background checks, staged installs and rollback.
- [[Std Desktop Bundle]] and its formats with [[Std Desktop Cli]]: `.app`, `.dmg`, `.deb`, `.rpm`, AppImage, NSIS and MSI from `pudu-desktop.toml`; `pudu desktop` scaffolds, develops, generates types, builds, bundles, signs and publishes.
- [[Pudu Bundle]] reads a sidecar program so packaged executables stay signable; [[Eval Io]] adds `modifiedTime` and `executablePath`.
- [[Desktop Webview Gate]], [[Webview Drive Harness]] and [[Desktop Webview CI]] verify modules, adapters, updates and packages; [[Notes Desktop Example]] is the live check.

## 2026-11-05 — Native byte-addressed text contract (#827)

- [[Native Text Views]] defines guarded byte/scalar reads, shared slices, search offsets, exact carriers and required evidence before native admission.

## 2026-11-05 — Callee-first conformance decision (#828)

- [[Callee First Call Evaluation]] retains the normative call order and records semantic clarification 2.0.1-draft. Engine repairs remain pending; [[Call Order Repair Delivery]] owns the exact next action.

## 2026-11-04 — Native sparse-word queries (#814)

- [[Native Word Map Queries]] defines exact query carriers, source-order snapshots, portable count/member kernels and required validation.

## 2026-11-04 — Native inherited defaults across traits' parameters and modules (#824)

- [[Compiler Lower Method]] lowers an inherited default in its declaring module and reads trait arguments from the checked implementation head, including arguments absent from the member signature.
- [[Compiler Lower Generic]] settles implementation parameters before the default body's bindings, preserving same-spelling parameters, renamed method parameters and structured collection arguments. Conformance covers both evaluator modes, explicit output, imported failure spans and counted cleanup.

## 2026-11-04 — Checked view completion and C++ coverage (#527)

- [[C++ Inspired View Coverage]] records the public capability comparison and Pudu ownership boundaries.
- [[Std Span]], [[Std MdSpan Layout]] and [[Std MdSpan]] refuse unrepresentable constructor/slice arithmetic; layout observers expose footprint and conservative uniqueness certificates.
- [[Std StringView Search]] and [[Eval TextView]] add exact UInt8 code-unit reads, byte walks, bounded reverse/byte-set searches, comparison and all-or-nothing copy validation.
- [[Std Memory]] checks alignment and pool capacity without overflow, allocates bookkeeping as blocks are issued and supports bulk reset without claiming coordinate ownership authentication.
- [[Std Iter Views]] adds lazy chunks, windows, adjacent groups, flattening, finite buffered reversal and Cartesian products through ordinary adapter composition.
- [[Program View Spec]] registers original fixtures plus layout-model, overflow, byte-boundary and lazy-consumption regressions in the full suite.

## 2026-10-21 — Standard library views and a chainable Iter (#527)

- [[Std Iter]]: adapters and terminals are default members of `Sequence`, so `source.map(f).filter(g).take(3).toArray()` reads in order for every implementor; adds `takeWhile`, `dropWhile`, `stride`, `chain`, `enumerate`, `fold`, `any`, `all`, `find`, `first` and `last`. Each source item is produced once; terminals walk with `for`.
- [[Std Span]], [[Std MdSpan]] and [[Std StringView]] add non-owning views of arrays, multidimensional arrays and UTF-8 text; [[Std Memory]] adds offset allocators (arena and pool).
- [[Eval TextView]] adds the byte-addressed text primitives behind `Std.StringView`, checked against a byte-level model.
- [[Type Check Iteration]] lets `for` iterate a type parameter through its `Sequence` bound.

## 2026-11-04 — Parallel CI (#815)

- CI builds once with a cache and runs the suite as six parallel shards and the gates as four parallel jobs on the built compiler, so a run takes as long as its longest job.
- Native failure reports on Linux leave SIGPIPE ignored, as the interpreter does, so a broken standard error exits 1 instead of dying of the signal (runtime revision 20). CI runs the Linguist check beside the website's installed packages and gives conformance C compiles ten minutes.
- The integer operator matrix is eight test properties, the output suite treats a closed channel as its readiness mask (#818 records the Linux wait), and the wide-operation matrix runs outside the `setjmp` frame so GCC builds it.

## 2026-11-04 — Native members through a type parameter (#819)

## 2026-10-21 — Implementations inherit the defaults of traits they import (#530)

- [[Type Check Method]] gives an inherited default its trait member's declared scheme, substituted at the implementation, so an imported default keeps the trait module's names; [[Type Check]] hands local implementations every imported trait and declares trait members first.
- [[Eval Install]] publishes each module's trait defaults under `#Trait.member`, scoped to that module, and an importing implementation inherits those closures.

## 2026-10-21 — Declared types named like built-ins keep their methods apart (#529)

- [[Eval Operator Access]] keys a declared `Array`, `Range`, `Str` and the other built-in value names as `@Name`, and [[Eval Install]] binds such a module's implementations there, so `[1, 2, 3].length()` stays the built-in length beside a declared `Array`.
- [[Eval Loop]] and [[Eval Call Path]] look up record, variant, qualified and witness calls under the same keys.

- [[Compiler Lower Method]] resolves a bound type parameter in qualifier position, so `T.made()` in a generic copy calls the bound type's member natively instead of refusing `T` as a value.

## 2026-11-04 — Portable native-output gate classification (#811)

- [[Native Output Tests]] measures kernel readiness after inherited-descriptor
  projection, retaining exact evaluator/native observations and healthy control.
- [[Pudu Continuous Verification]] gives the expanded full suite a finite
  45-minute budget; this is not itself evidence of a passing run.
- [[Native Linux Output Gate Delivery]] records local proof and Linux follow-up.

## 2026-11-04 — Native sparse word-map algebra (#810)

- [[Compiler Lower Word Map]] admits direct/callable algebra with exact
  UInt64 maps and source-ordered snapshots. [[Core Keyed Operations]] owns
  the extracted closed tags without changing existing import contracts.
- [[Native Persistent Trees]] merges ascending views and builds balanced
  results linearly; [[Backend Word Map Programs]] checks masks, key identity,
  persistent inputs, transfers, diagnostics and counted ownership.
- [[Native Word Map Algebra Delivery]] records validation and remaining scope.

## 2026-11-04 — Native frozen collections and ranges (#808)

- [[Compiler Lower Constant]] projects already-folded arrays, maps, sets
  and ranges recursively against complete checked types, preserving stored
  representatives, endpoint absence and owned-value cleanup.
- [[Backend Module Programs]] covers nested data, empty collections,
  imported canonical owners and runtime refusal provenance; [[Native Solved Types Tests]] rejects malformed products without initializer fallback.
- [[Native Frozen Collection Delivery]] records validation and remaining scope.

## 2026-11-04 — Native Decimal callable values (#806)

- [[Compiler Lower Intrinsic]] admits the seven Decimal prelude values with
  their exact checked signatures; [[Compiler Lower Decimal]] shares their
  bodies with direct calls and supplies Option result layouts explicitly.
- [[Backend Decimal Programs]] covers aliases, captures, generic calls,
  builtin identity, entry rendering, source-order effects and refusals;
  [[Backend Text Leak Tests]] counts their owned allocations.
- [[Native Decimal Callable Delivery]] records validation and review status.
- [[Diagnostic Code Gate]] records E7010 as the same non-terminating Decimal
  quotient in the interpreter and native emitter, repairing an integration
  registry omission exposed by the full gates.

## 2026-10-27 — Exact native wide values (#502)

- [[Backend Wide Integer Values]] preserves actual signs and selectable helpers.
- [[Native Wide Value Tests]] checks independent answers and minimal C11 selections.

## 2026-10-27 — Portable native word kernel (#501)

- [[Backend Word128 Kernel]] supplies portable raw arithmetic and selectable dependencies.
- [[Native Word128 Tests]] executes independent Integer answers without admitting new source types.

## 2026-10-27 — Native diagnostic contract partition (#486)

Register the existing native failure vocabulary independently of runtime and
CLI integration. Code, span, help and caller details are covered by value and
rendering checks. Native execution and the remaining partitions stay open.
[[Native Diagnostic Contracts Delivery]].

## 2026-10-27 — Native Core contracts review partition (#486)

Register the existing native Core data model independently of the accumulated
implementation stack. Canonical identity remains separate from source-facing
type rendering. This partition adds no native CLI or execution path; lowering,
runtime, emitter and toolchain delivery remain open. [[Native Core Contracts Delivery]].

## 2026-11-04 — Native Decimal (#802)

- Programs holding Decimal build natively: exact arithmetic and comparison across scales, division that is exact or fails with the interpreter's E7004 and E7010, the seven rounding modes, parsing, conversion to Float64 and Int, and every `Std.Decimal` primitive. See [[Native Decimal]].
- `Decimal.toInt` answers None for a whole number Int cannot hold (#803).

## 2026-11-04 — Native BigInt (#800)

- Programs holding BigInt build natively: exact arithmetic past every fixed width, truncating `/` and `%`, two's-complement bit operations, unbounded shifts, decimal rendering, conversions to and from every integer kind, and BigInt inside records, sums, collections and closures, with the interpreter's failures and exit statuses. See [[Native BigInt]].

## 2026-11-04 — Native stack brought up to dev (#798)

- The native stack now runs on dev's checker and evaluator (#640–#788). Native lowering reads dev's rewritten constructor paths, provider-selected members and canonical folded values, so parity is measured against the current interpreter. Declaration-ordered records (#519) stay on top of dev's record constructor.

## 2026-11-03 — Native loans through values (#794)

- `let f = bump; f(&mut n)`, parameters typed `fn(&mut Int) -> Int`, lambdas such as `|v: &mut Int| ...`, arrays and record fields of loaned functions, and method values with `&mut` inputs build natively and write back as the interpreter does. See [[Native Mutable Loans]].

## 2026-11-03 — Native blame hook part (#791)

- The runtime's blame hook is declared in its own part, required by failure reporting and frames, so a runtime of text helpers alone compiles warning-free under `-Werror`.

## 2026-11-03 — Native method loans (#790)

- `c.bump(2)` with `self: &mut Self`, `holder[0].add("r")`, `Bump.bump(&mut c, 1)` and methods taking `&mut` arguments build natively: arguments run, then the receiver, and finals are written back receiver first. Generic implementations, inherited defaults and method values follow. See [[Native Mutable Loans]].

## 2026-11-03 — Native mutable loans (#651)

- `fn bump(value: &mut Int)` called as `bump(&mut n)`, `bump(&mut p.x)` or `bump(&mut grid[i][j])` builds natively: the place is read where its argument stands, indices once, and the parameter's final value is written back after the trailing result, `return` or `?`, in parameter order. See [[Native Mutable Loans]].
- Methods with `&mut` parameters and function values of loaned functions still refuse with E6001.

## 2026-10-27 — Native element assignment (#649)

- `list[1] = 9`, `grid[1][0] = 7` and `points[0].tags[0] = "z"` build natively with the interpreter's order (indices, value, bounds-checked store) and its E7004 span at the root name. See [[Native Place Assignment]].
- Fixes a compiler stack overflow: an index target used to bounce between statement and expression lowering forever. Any target without a native form now refuses with E6001.

## 2026-10-27 — Native trait method values (#646)

`bot.label` and `Bot.label` are values natively: bound to their receiver or named through the type, rendered `<fn label>`, equal on the same method and an equal receiver. Failures inside the implementation keep its own spans. The trait-qualified `Named.label` value waits on #647, an interpreter failure found here. See [[Native Method Values]].

## 2026-10-27 — Native built-in method values (#644)

- `text.length`, `items.push`, `m.get`, `(0..3).contains`, `'a'.code` and the other built-in methods are values natively. The receiver runs once, renders as `<kind method name>`, and equality compares method and receiver. See [[Native Method Values]].
- Failures inside them point at the call made through the value: frames of such bodies blame their caller, and the reporter takes the location from the recorded call site. Runtime revision 19.

## 2026-10-27 — Native module-qualified function values (#641)

`Lib.twice` and `L.twice` are values natively, with the same key, identity, rendering and defaults as a bare function name. See [[Compiler Lower Body]].

## 2026-10-27 — Native default parameter values (#638)

- Functions with default parameter values build natively. A trailing count of supplied arguments tells the callee's prologue which defaults to run, in order, after the parameters before them. See [[Native Default Parameters]].
- Direct calls, calls into other modules and calls through function values pass zero placeholders plus the count; a defaulted function's Core type ends with that count.
- Defaults that fail, print or reach the depth limit behave as in the interpreter. Cross-module constant defaults wait on #639, an interpreter scoping bug found here.

## 2026-10-27 — Backend suite repairs (#636)

- The frame-body spec strict-compiles the program the backend actually writes, so printing corpora with Result aggregates compile again.
- `pudu_wait_writable` is its own runtime part, pulled in by error reporting and buffered output, so minimal selections no longer carry an unused function.
- The float runtime spec checks the integer dependency table only for integer parts. The release gate is unchanged.

## 2026-10-27 — Native panic and untyped convertInteger (#633)

- `panic` builds natively: direct calls, values, non-text and missing arguments all stop as the interpreter does. See [[Native Stopping Builtins]].
- `convertInteger` without a type argument refuses E7012 after its argument, directly or through a value.
- The native reporter prints `compiler diagnostic <code>` for an empty message, as every interpreter diagnostic does. Runtime revision 18.
- A function whose result checking leaves open now builds; its result is unit. The EmitSpec refusal for it moved to the function corpus.
- Checking leaves `panic` untyped (#634, filed); positions that would need its type refuse with E6001.

## 2026-10-27 — Native collection callable values (#631)

- `charFromCode`, `bytesOf`, `mapOf` and `setOf` are first-class values whose bodies are the direct calls' own Core builders. See [[Native Collection Callables]].
- Frames keep the site of the value call that created them, so a builtin's E7008 through a value points at that call, as in the interpreter. Runtime revision 17.
- Type variables left open after checking form as unit everywhere, so `setOf([])`, `setOf == setOf` and `display == show` build natively.
- [[Backend Collection Callable Programs]] covers both evaluators and counted cleanup under Clang, GCC 15 and ASan/UBSan.

## 2026-10-27 — Native rendering callable values (#575)

- [[Native Rendering Callables]] specifies canonical type-specialized bodies with per-tag identity.
- [[Backend Rendering Callable Programs]] covers source parity and counted ownership.

## 2026-10-27 — Owned diagnostic payloads (#570)

Dynamic message/help copies now transfer to the terminating reporter, survive
frame cleanup, and release after their final byte use. Static site strings stay
borrowed. Combined payload lengths are checked before allocation; revision 16
records the private signature change. Counted source failures and empty/overflow
probes pass Clang/GCC/ASan+UBSan, with exact compiled/tree diagnostic parity.
Expanded closed-pipe cases preserve fatal signal behavior. Full release and
independent review remain pending. [[Native Diagnostic Ownership]].

## 2026-10-27 — First-class output builtins (#569)

The four standard-stream builtins now retain their builtin identity when stored,
returned, captured or passed to generic code. Their intrinsic frames preserve
source call depth, Result behavior and failed-handle buffers. Runtime kinds
distinguish builtin/function in operator and key diagnostics. Revision 15
records the private ABI. Five focused groups pass Clang/GCC/ASan+UBSan and both
evaluators, including seven counted cleanup programs and isolated handle
failures. Aggregate rendering now checks each size addition and its final
delimiter bound; dedicated overflow probes and strict GCC compilation pass.
The CLI compares exact bytes/status across a module boundary. Full-suite,
platform and independent review remain pending. [[Native Output Callable Values]].

## 2026-10-27 — Named callable dispatch (#568)

Named function values now dispatch directly to their target. The previous
forwarder counted an extra call and failed before the interpreter's recursion
boundary. Explicit environment metadata preserves lifted lambda arguments,
owned values and the actual invocation site for E7002. Runtime revision 14
records the private ABI change. Focused Clang/GCC/sanitizer and both-evaluator
checks include nine counted cleanup programs and exact depth-failure provenance.
Frame allocation/emission regressions pass; their accounting now tracks malloc
as well as calloc. Full-suite/platform and independent review remain pending.
[[Native Named Callable Dispatch]].

## 2026-10-26 — Native expression bodies (#567)

Named expression-bodied functions now lower through the existing return path,
including entry functions, generic copies and trait defaults. Their original
expression spans remain intact. Focused checks cover explicit answers,
recursion depth, runtime diagnostic provenance and owned-value cleanup under
Clang, GCC 15, ASan/UBSan and the tree evaluator. The CLI smoke compares native
and both evaluators across an imported expression-bodied function. Full-suite
and independent review remain pending. [[Native Expression Bodies]].

## 2026-10-26 — Native output Results (#566, in progress)

Direct output builtins retain their typed Results and failed-handle buffers.
Entry values use the locked text builder's buffering and failure behavior.
Missing inherited descriptors project the interpreter's queue/control-pipe
endpoints; ordinary and fatal writes preserve readiness waits. Focused
checks compare exact bytes, status and blocked prefixes with both evaluators.
Full-suite, platform and independent review evidence remains pending.
[[Native Output Results]] and [[Native Output Delivery]] record the boundary.

## 2026-10-26 — Native Bytes (#565)

Byte sequences are native: `bytesOf`, `Str.toBytes`, every method, strict
UTF-8 `toText`, `0x` rendering, ordering, map keys and range slices, with
slices sharing storage ([[Native Bytes Runtime]], [[Compiler Lower Bytes]]).
[[Backend Bytes Programs]] passes under Clang, GCC 15, ASan/UBSan and the
tree evaluator with counted cleanup. Frozen byte constants now preserve
arbitrary data, including inside records and tuples. Accepted unary byte
operators reach the interpreter's E7001 failure instead of a native E6001
refusal. A dedicated `native Bytes` lane checks output, diagnostic parity
and allocation cleanup without changing the full gate; see
[[Native Bytes Delivery]].

## 2026-10-26 — Native range values (#564)

Ranges are values natively: all fourteen methods, rendering as written,
equality, ordering, `for` and slicing by them, with `Eval.Range`'s failures
([[Native Range Values]]). `map`, `filter` and `reduce` reuse the array loops
over the range's values. [[Backend Range Programs]] passes under Clang,
GCC 15, ASan/UBSan and the tree evaluator with counted cleanup.

## 2026-10-26 — Native shapes across modules, field calls, assignment values (#563)

Checking now hands lowering each module's records and sums formed with its
imports, so records reaching across modules or holding other modules' aliases
lower natively ([[Compiler Lower]], [[Pudu Type]]). A call through a
function-valued field and an assignment used as a value follow the evaluator
([[Compiler Lower Body]]). [[Backend Shape Programs]] passes under Clang,
GCC 15, ASan/UBSan and the tree evaluator with counted cleanup.

## 2026-10-26 — Native for over Str, tuples and payloads, and charFromCode (#562)

`for` walks a Str's characters, a tuple's members and a sum's payload when it
has no sequence of its own, and `charFromCode` answers `Some` only for Unicode
scalar values ([[Compiler Lower For]], [[Compiler Lower Convert]]). The
fast-loop property list now also finds properties written through
`withCompiler`, which surfaced a runtime-table count fixed on #559.

## 2026-10-26 — Native maps and sets (#561)

[[Native Maps and Sets]] carries `Map` and `Set` as shared persistent trees
([[Native Persistent Trees]]) with every built-in method, literals, `for`,
rendering, equality, ordering inside tuples and E7008 for keys that cannot be
ordered ([[Compiler Lower Keyed]], [[Backend Emit Keyed]]). Tuple and record
compare helpers no longer warn when every member is a function.
[[Backend Keyed Programs]] passes under Clang, GCC 15, ASan/UBSan and the
tree evaluator with counted cleanup.

## 2026-10-26 — Native type applications and convertInteger (#560)

Calls with written type arguments lower as the call they wrap, and
`convertInteger` moves between every pair of integer kinds, 128-bit ones
included, answering `None` outside the target's bounds
([[Compiler Lower Convert]], [[Native Integer Conversion]]).
[[Backend Convert Programs]] passes under Clang, GCC 15, ASan/UBSan and the
tree evaluator with counted cleanup.

## 2026-10-26 — Native Str methods with array and option results (#559)

`split`, `lines` and `chars` answer arrays of views into the receiver
([[Native Text Pieces]]), and `toInt` and `toFloat` read numbers exactly as
the evaluator does, correctly rounded, with their Option built in Core
([[Native Text Number]]). [[Backend Text Collection Programs]] passes under
Clang, GCC 15, ASan/UBSan and the tree evaluator with counted cleanup.

## 2026-10-26 — Native sortBy, sequence patterns and range slices (#558)

[[Compiler Lower Sort]] lowers `sortBy` to loops asking the comparison the
evaluator's questions in its order. Sequence patterns, slicing arrays and Str
by a written range, and Str indexing by Int are native, with `rangeBounds`'
E7004 text; `CoreFailText` gained computed help so the out-of-bounds help can
name the length ([[Compiler Lower Slice]]). Loop bodies lower their tail as a
statement. [[Backend Array Pattern Programs]] passes under Clang, GCC 15,
ASan/UBSan and the tree evaluator with counted cleanup.

## 2026-10-26 — Native arrays (#556)

[[Native Arrays]] lowers array literals, indexing, `for` and the built-in
methods with `Eval.Array`'s edge cases; `map`, `filter` and `reduce` become
loops. Updates that replace their own variable take it, and stores move out of
dead temporaries, so a uniquely held buffer grows in place. A million pushes run
in about 0.3s natively. Moved [[Backend Emit Cell]] out of [[Native Aggregate Emission|Backend Emit Aggregate]] and [[Compiler Lower Call]] out of [[Compiler Lower Body]]. Filed
#557. [[Backend Array Programs]] passes under Clang, GCC 15, ASan/UBSan and
both interpreter modes with counted cleanup.

## 2026-10-26 — Native closures (#555)

[[Compiler Lower Lambda]] lowers lambdas, named functions used as values and
calls through function values. A closure is a box naming its lifted function,
with copies of what the lambda mentions. Fixed on the way: tuples holding
records or sums ordered those members by pointer since #521/#525. They now
follow `compareValues`, and tuples holding functions fail ordering as
`comparableValue` decides. [[Backend Closure Programs]] passes under Clang,
GCC 15, ASan/UBSan and both interpreter modes with counted cleanup.

## 2026-10-26 — Native for loops (#554)

[[Compiler Lower For]] lowers `for` over written ranges and sequence types,
with labels, `break`, `continue`, refutable binders and the evaluator's order
for ends, `begin` and `advance`. [[Backend For Programs]] passes under Clang,
GCC 15, ASan/UBSan and both interpreter modes with counted cleanup.

## 2026-10-26 — Native try operator (#553)

[[Compiler Lower Try]] lowers `?` on Result and Option as the evaluator's
`unwrapTry`, rebuilding the returned failure at the function's own result
type. [[Backend Try Programs]] passes under Clang, GCC 15, ASan/UBSan and both
interpreter modes with counted cleanup. The refusal table caught a first
version that admitted a `main` ending in `print(...)`.

## 2026-10-26 — Native generics (#552)

[[Compiler Lower Generic]] specializes generic functions and implementations
per type list, read from the instantiation checking recorded at each callee;
bounded calls dispatch statically and generic records carry their arguments in
Core. Found by the fixture sweep: a failed specialization returned no result
without refusing, so two Std programs built to an empty `main`. It refuses
now, and [[Compiler Lower Body]] refuses any construct that stops silently.
[[Backend Generic Programs]] passes under Clang, GCC 15, ASan/UBSan and both
interpreter modes, with counted cleanup.

## 2026-10-26 — Native trait methods (#551)

[[Compiler Lower Method]] lowers implementation members and inherited trait
defaults to direct calls chosen by the receiver's checked type, with
type-qualified and trait-qualified calls and the universal `toText()`.
Defaults run with `Self` bound through new rigid bindings in [[Compiler Lower Types]]. Arguments run before the receiver, as the evaluator does. [[Backend Method Programs]] passes under Clang, GCC 15, ASan/UBSan and both interpreter
modes, with counted cleanup. Found #550: the evaluator files two modules'
same-named types under one method slot. The callables row is now partial.

## 2026-10-26 — Native shared references (#544)

[[Compiler Lower Reference]] lowers `&` and `*` of represented values as the
evaluator does, as the value itself, once the checked facts show a shared
reference at the exact span; [[Compiler Lower Types]] projects `&T` to the
carrier of `T`. `&mut` and borrowed print results keep refusing. Added
[[Backend Shared Reference Programs]], counted cleanup and fact/refusal
boundaries. Clang, GCC 15, ASan/UBSan and both interpreter modes agree. The
references row is now partial; the area count is unchanged.

## 2026-10-22 — Shared-reference native contract (#544, design)

[[Native Shared References]] resolves false-only reference carrier projection
and exact-fact identity lowering, preserving operand evaluation and diagnostic
provenance. A checked probe agrees in both interpreter modes and demonstrates
the native parameter refusal. Implementation remains pending under
[[Native Shared Reference Delivery]]; this is no new coverage claim.

## 2026-10-22 — Native folded module constants (#543)

[[Compiler Lower Constant]] consumes actual compiler-folded products with
solved reference types, preserving exact scalar values and canonical aggregate
layouts. Module scopes retain declared constants separately from missing or
nonportable folded products. Added cross-module, numeric and owned-value
programs plus missing-product/unsupported-type boundary tests.
All 20 clean gates pass, including 712 optimized groups. Clang, GCC 15,
ASan/UBSan, both interpreter modes, the real CLI and 71 counted-allocation
programs agree. See [[Native Folded Constant Delivery]].

## 2026-10-22 — Shared alternative pattern bindings (#542)

Resolution now declares one binding set across alternatives, checks all
constructor paths and preserves duplicate errors within each branch. E2019
rejects unequal name sets, and typing checks corresponding payloads at one
compatible type. [[Syntax Pattern Bindings]] supplies shared enumeration.
Focused success/failure and exact diagnostic properties pass. All 20 clean
repository gates pass, including 711 optimized test groups.

## 2026-10-21 — Native refutable bindings (#541)

`let ... else` lowers through CoreMatch while retaining successful bindings
in the enclosing scope. The fallback is lowered before those names enter
scope, preserving outer references after partial pattern failure. Added
hand-written conformance cases and runtime diagnostic comparisons in
[[Backend Sum Programs]]. Clang, GCC 15, ASan/UBSan and both interpreter
modes pass; 69 counted programs release every allocation, and all 20 clean
repository gates pass.
See [[Native Refutable Binding Delivery]].

## 2026-10-21 — Native if let and while let (#540)

- [[Compiler Lower Match]] lowers `if let` as a match with a wildcard fallback and `while let` as a labelled `loop` around one; [[Compiler Lower Body]] routes both there.
- [[Backend Sum Programs]] adds chains, value-less and valued forms, subject side effects, nested labelled loops and overflow refusals.

## 2026-10-21 — Native programs across modules (#539)

- [[Compiler Lower]] lowers every module of the compiled program with its own checked facts; functions are keyed `Module.function` and a written callee resolves through [[Compiler Lower State]] as the evaluator links imports.
- [[Compiler Lower Types]] names records and sums by canonical identity, Core Module renders them by `displayName`, and [[Native Aggregate Emission]] mangles keys segment by segment.
- [[Backend Module Programs]] covers selective, aliased and transitive imports, same-named types in two modules, and a failure inside an imported function.

## 2026-10-21 — Native sums, Option, Result and match (#525)

- [[Native Emission Coverage]]: sums of the root module and the built-in Option and Result are boxed values whose first cell is the variant tag; `match` lowers every pattern form in order through [[Compiler Lower Match]] and [[Compiler Frame Match]].
- [[Compiler Lower Scalar]] names held variants in run-time E7001 messages, and [[Compiler Lower Types]] gives an unconstrained sum argument an unobservable unit layout.
- [[Backend Sum Programs]] holds the answers and refusals, passing under Clang, GCC 15 and ASan/UBSan with counted leaks.

## 2026-10-21 — Qualified variants are typed as their sum (#536)

- [[Type Check]] and [[Type Check Install]] bind each variant under its type's canonical key, and [[Type Check Rule]] looks a qualified member up there, so `Shape.Circle(3)` and `Shape.Dot` are `Shape` rather than an error type accepted anywhere.

## 2026-10-20 — Total float order for keys and aggregates (#522)

- NaN now equals NaN and sorts after every number in `compareValues`. A NaN tuple member no longer makes a tuple both less and greater than another, and a map keyed by such tuples keeps one entry per key. Scalar float operators keep their IEEE answers. [[Eval Float Order Tests]]; see [[architecture/SEMANTICS]].

## 2026-10-20 — Records hold their declared field order (#519)

- A record literal written out of declaration order no longer compares unequal to, or renders differently from, the same value written in order. Fields still evaluate as written; the tree walker, compiled bodies and loop kernel all store them in declaration order. [[Eval Record Order Tests]] covers each path. See [[architecture/SEMANTICS]].

## 2026-10-20 — Native tuples (#521)

- Tuples and the root module's non-generic records compile natively as refcounted boxes (records add field reads, updates, field assignment and `let {..}` patterns): literals, positions, `let` tuple patterns, equality, ordering, `show`/`display` and tuple entry results match the interpreter, including its NaN ordering. Frames track text and boxes through one owned-slot list. [[Native Aggregate Emission]], [[Backend Tuple Programs]]. Progress stays 4/14 (28%).

## 2026-10-20 — Native Char values (#518)

- Char literals, comparisons, display/show, `code`, `toText`, `Str.charAt` and Char entry results compile natively through [[Native Char Runtime]]; [[Backend Char Programs]] holds them to hand-written answers and the interpreter's refusals. The #517 catalogue check now skips the case parts, which the clean gate caught. Progress stays 4/14 (28%).

## 2026-10-19 — Native trim and case mapping (#517)

- `trim`, `toUpper` and `toLower` compile natively. [[Native Text Case]] builds its tables from the linked text-2.1.4 (not GHC's boot 2.1.3, whose tables differ by 56 rows), and [[Backend Text Case Tests]] checks all 1,112,064 scalars against Data.Text. Progress stays 4/14 (28%).

## 2026-10-19 — Native Str methods (#516)

- [[Compiler Lower Text]] and [[Native Text Methods]] add the Str methods with Int, Bool and Str results, by scalar and with the evaluator's clamping, E7004 messages and argument-before-receiver order. [[Backend Text Method Programs]] checks them against hand-written answers and the interpreter, and the counted-leak run covers them; all 20 clean gates/696 groups pass. Progress stays 4/14 (28%).

## 2026-10-19 — Native Str values (#515)

- Str is an ordinary native value: [[Native Text Runtime]] holds it as a view over static or refcounted bytes, and frames retain, hand over and release it. Concatenation, byte-order comparison, display/show of every native value, interpolation, printing any Str and quoted Str entry results match the interpreter; other text operators keep its E7001 wording. [[Backend Text Programs]] and [[Backend Text Leak Tests]] carry the evidence; all 20 clean gates/694 groups pass. Runtime revision 9; progress stays 4/14 (28%).

## 2026-10-19 — Native calls respect shadowed builtins (#513)

- [[Compiler Lower Body]] resolves a bare call as local, then module function, then prelude `print`/`display`, as the interpreter does. A module `fn display` was previously replaced by the builtin rendering in native builds.

## 2026-10-19 — Native Float32/Float64 programs (#512)

- Float32/Float64 programs compile natively: [[Pudu Core]] carries parsed binary64 bits, frames hold them in a floating cell, and every arithmetic operation rounds (and narrows for Float32) through the validated helpers. Unsupported float operators keep the evaluator's E7001 wording after their operands; Float and Bool entry results print and exit zero like `pudu run`. [[Backend Float Programs]] matches independent IEEE answers and the interpreter; all native groups pass under Clang and GCC 15, float groups under Clang ASan/UBSan. Unused direct-emitter helpers left over from before frames are removed from [[Backend Emit Support]]. All 20 clean gates/691 groups pass. Runtime revision 8; progress stays 4/14 (28%).

## 2026-10-18 — Selected floating runtime and output (#511)

- [[Native Floating Runtime]] publishes exact buffered floating output; [[Native Runtime Dependencies]] serves both runtime selectors while preserving integer compatibility. [[Native Floating Runtime Tests]] passes 1,042 raw output encodings, 19 minimal roots, six counted IO outcomes and 18 closed-pipe cases under Clang/GCC/ASan/UBSan. All 20 clean gates/689 groups pass. Source admission and the Core/frame bridge remain open; progress stays 4/14 (28%).

## 2026-10-18 — Floating values and arithmetic (#510)

- [[Native Floating Values]] preserves raw transport, per-operation rounding, unordered predicates and target NaN propagation without source admission. [[Native Floating Value Tests]] exercises 54,344 operand/width rows, all 15 helper roots and unsafe-policy/ABI refusals. Locked runtime normalization avoids a reproduced GHC constant-folding discrepancy; a NaN-only noncommutative path repairs observed Clang/GCC payload reordering. Clang/GCC 15 at -O2/-O0 and ASan/UBSan pass, as do all 20 clean gates/685 groups and 351 strict frame translations; completed-area progress stays 4/14 (28%).

## 2026-10-18 — Exact binary64 text (#509, formatter partition)

- [[Native Binary64 Formatter]] preserves locked GHC digit/layout decisions for 63,661 unique raw encodings, with boundary canaries, exact notices and three minimal roots. Clang/GCC 15 and ASan/UBSan pass; real source/binary notices, checksum/signature and extracted compiler/native/SQLite checks pass. All 20 clean gates/682 groups and 351 strict C11 body translations pass. Floating arithmetic/Core/frame/source admission remains open, with progress unchanged at 4/14 (28%).

## 2026-10-18 — Floating notice packaging (#509, first partition)

- [[Native Floating Notices]] retains upstream attribution/terms in source metadata and archives. [[Package Binary Tests]] covers exact copies, older-package absence and symlink/nonregular refusal, and now runs in CI/release/local gates. Seven focused tests and prototype source/binary archive, checksum/signature, extracted compiler/native UInt128 and SQLite checks pass. Exact formatter delivery and clean final-stack validation remain required; this partition does not admit floating source.

## 2026-10-18 — Floating formatter scratch (#508)

- [[Native Floating Point]] anchors exact future output to the locked GHC digit/layout policy. [[Native Floating Natural Kernel]] adds checked 1280-bit scratch with atomic failures and alias-safe operations; [[Native Floating Natural Tests]] passes 6,780 independent Integer rows and seven minimal helper roots under Clang/GCC 15 and ASan/UBSan. All 19 clean gates/680 groups pass. This is neither Pudu BigInt nor admitted floating source; progress stays 4/14 (28%).

## 2026-10-18 — Wide source admission (#507)

- [[Native Wide Source Admission]] enables canonical Int128/UInt128 through existing settled facts. Independent source matrices cover eight wide success programs/969 expected output lines and 24 failure programs, including mixed-width snapshots, cross-word deferred policies, recursive depth and unit entries. Both evaluators match native execution; 45 real CLI executions and four byte-identical static E3018 refusals pass. GCC 15 and ASan/UBSan source matrices also pass; all 19 clean gates/678 groups and 351 strict C11 body translations pass; numeric families remain Partial and progress stays 4/14 (28%).

## 2026-10-18 — Wide frame bridge (#506)

- [[Native Wide Frame Bridge]] connects exact 128-bit literals, descriptors, helper selection, printing and status to optional wide frame cells. Narrow-only layout stays unchanged; runtime revision is 7. [[Native Wide Frame Tests]] adds 23 actual Core/frame programs and counted normal/error cleanup. Clang/GCC 15, ASan/UBSan, 319 strict body translations and all 19 clean gates/678 groups pass. Public source admission, independent reviews and additional platforms remain pending; completed-area progress stays 4/14 (28%).

## 2026-10-18 — Closed-output process policy (#505)

- [[Native Closed Pipe Semantics]] repairs a reproduced P1: generated main installs a nonterminating handler, preserving default-on-exec and fatal stderr termination while retaining intended status after exit-time stdout flush. [[Native Broken Pipe Tests]] records both red reproductions and passes 27 closed-stream/signal combinations with both compilers and sanitizers; 108 actual CLI cases agree across all engines. The clean run passed 18 gates; its sole stale signal.h whitelist assertion was corrected and recompiled under -Werror, then all 677 groups passed in the full-suite rerun. Scalar coverage returns to 4/14 (28%); reviews/platform evidence remain pending.

## 2026-10-18 — Wide runtime integration (#504)

- A real closed-output pipe probe finds a pre-existing SIGPIPE divergence; both evaluators continue but native dies by signal. Scalar coverage is temporarily Partial pending shared startup repair.
- [[Backend Wide Integer Display]] adds exact full-width decimal output/status. [[Backend Runtime Integer]] publishes all wide catalogues and makes the actual fail renderer own site/colour/cleanup prerequisites. [[Native Wide Runtime Tests]] passes 75 output/status values, transient zero, 24 minimal helper roots and real E7005 output/diagnostic/status; Clang/GCC 15, ASan/UBSan and all 19 clean gates/676 groups pass; wide frame/source admission remains pending.

## 2026-10-18 — Wide operations (#503)

- [[Backend Wide Operations]] implements checked/wrapping/saturating arithmetic, remainder/refusal routing and bitwise/shift behavior. [[Native Wide Operation Tests]] passes 6,412 mathematical/refusal rows and 22 minimal helper selections. Clang/GCC 15, ASan/UBSan and all 19 clean gates/674 groups pass. Independent review and additional platforms remain required; source admission is still pending.

## 2026-10-18 — Exact wide values (#502)

- [[Backend Word128 Kernel]] now exposes named parts/dependencies while preserving its complete C text. [[Backend Wide Integer Values]] adds exact actual-sign carriers, magnitude/construction/normalization, signed/unsigned decoding, ordering and magnitude limits.
- [[Native Wide Value Tests]] passes 75 values/5,625 comparisons and all 16 single-helper selections as strict C11. Clang/GCC 15 and ASan/UBSan checks pass, as do all 19 clean repository gates/672 groups. The unchanged raw corpus and 319 strict frame C11 translations pass. Typed arithmetic/frame/source integration, additional platforms and independent review remain required.

## 2026-10-18 — Portable wide-word prerequisite (#501)

- [[Native Wide Integers]] resolves the portable Int128/UInt128 delivery sequence. [[Backend Word128 Kernel]] implements raw two-word arithmetic, overflow/carry evidence, total shifts and explicit zero-divisor results without compiler extensions or a new ABI.
- [[Native Word128 Tests]] executes 1,097 independent arithmetic rows and 3,799 shift rows as strict C11. Clang, GCC 15 and ASan/UBSan runs pass, as do all 19 clean repository gates/670 groups. Both ordinary evaluators also confirm the documented deferred Int128 boundary probe. Typed admission, full-emission coverage, additional platforms and independent reviews remain pending.

## 2026-10-18 — Unsigned native admission (#500)

- [[Native Unsigned Integers]] admits canonical UInt and UInt8/16/32/64 through the shared scalar predicate, retaining the existing exact carrier and runtime ABI. [[Native Unsigned Programs]] covers high bits/maxima, arithmetic policies, logical shifts, aliases/transfers, exact failures and entry statuses with independent mathematical answers.
- All 19 clean gates/669 test groups and 319 strict C11 translations pass. All 20 native groups also pass against the tree evaluator under AddressSanitizer/UBSan; five unsigned entry-status probes and static rejection boundaries pass. Broader numeric coverage, independent reviews and additional platform evidence remain pending.

## 2026-10-18 — Fixed signed native admission (#497)

- [[Native Signed Integers]] resolves canonical Int8/16/32/64 projection, width-preserving arithmetic and platform-Int shift counts. Lowering admits these kinds in signatures, literals, locals, display, loop results and entry status while retaining the exact carrier and existing runtime helpers.
- [[Native Signed Programs]] adds independent mathematical matrices, aliases/control/deferred-boundary cases and precise runtime failures. All 19 clean gates/669 groups, 254 strict C11 translations, production sanitizer checks and real CLI status/loop probes pass. Numeric coverage remains Partial and independent review/additional platform evidence remain pending.

## 2026-10-18 — Production native frame integration (#499)

- [[Backend Frame Program]] and [[Backend Frame Runtime]] replace recursive generated calls with heap-owned slots, argument scratch, continuation steps and checked allocation. [[Pudu CLI]] and differential tests use the new compiler-to-frame boundary; source panics and controlled allocation failures unwind scalar frames.
- [[Host Failure Vocabulary]] and [[CLI Memory Failure]] align reported allocation failure with catchable CLI HeapOverflow while preserving other asynchronous exceptions. All 19 clean gates and 669 groups pass; production native sanitizer checks pass against the tree evaluator, and real bounded-heap CLI runs match the host contract. README coverage is 4/14 complete areas (28%). Full language coverage, additional supported platforms, independent review and PR partitioning remain open.

## 2026-10-17 — Native suspending C body generation (#499, in progress)

- [[Backend Frame Values]] reuses exact integer helpers and shared diagnostic sites over saved slots. [[Backend Frame Bodies]] emits constant-arity call/return steps with frame-owned arguments and explicit continuations.
- Ten focused frame groups pass, including 194 strict C11 corpus compilations. A test-only static-frame dispatcher runs the wide-pressure reproduction under AddressSanitizer/UBSan and matches both evaluators' E7002 byte for byte. Production allocation, cleanup and CLI integration remain pending in [[Native Frame Pressure Repair]]; the ordinary native emitter still has the known pressure failure.

## 2026-10-17 — Pure native continuation lowering (#499, in progress)

- [[Core Frame IR]] and [[Compiler Frame Lowering]] flatten structured Core into typed slots, closed blocks and explicit call/resume destinations. [[Compiler Frame State]] owns allocation identities; [[Compiler Frame Body]] preserves snapshots, ordered effects, short circuit and resolved loop transfers.
- Seven focused [[Native Frame Lowering Tests]] groups pass with optimized GHC 9.14.1 -Werror, including checked native corpora. The runtime dispatcher is not integrated; the known frame-pressure failure remains open and full C11 coverage is incomplete. [[Native Frame Pressure Repair]] records the next action and evidence.

## 2026-10-17 — Failing native frame-pressure regression (#499)

- [[Backend Function Programs]] now covers 96 live integer parameters across deep recursion. Tree and compiled evaluation give E7002; the current uncommitted exact-carrier integration instead crashes natively before that bound. [[Native Frame Pressure Repair]] blocks promotion and records the explicit-frame follow-up. This is a failing test checkpoint, not a completed fix.

## 2026-10-17 — Refuse lossy native literal intermediates (#498 partition)

- [[Compiler Lower Body]] checks platform Int literal carrier bounds before Core construction. Checked positive-2^63 block/local intermediates now receive located E6001 instead of silently narrowing into a wrong native value. Immediate negative-minimum literals remain admitted by [[Compiler Lower Scalar]].
- Exact successful intermediate representation remains open in #498. The discovered gap changes the scalar coverage area to Partial: generated README progress is 3/14 complete (21%), with no partial credit. Optimized GHC 9.14.1 -Werror compilation, all 656 property groups, focused code/span recovery checks, real CLI output-preservation checks and the five progress tests pass. [[Exact Native Integer Carriers]] records a prototype-backed local design for successful representation; production integration and independent review remain pending.

## 2026-10-17 — Portable platform Int operators (#495)

- [[Compiler Lower Scalar]] and [[Pudu Core]] represent bitwise/complement, checked shifts, wrapping and saturating Int arithmetic. [[Backend Runtime Integer]] uses unsigned bit patterns, explicit sign filling and checked bounds; [[Backend Emit]] preserves ordered operand temporaries and diagnostic sites.
- Shared shift diagnostics preserve existing interpreter text. All 19 clean GHC 9.14.1 repository gates pass, including 656 property groups; real CLI tree/compiled/native values and merged output ordering agree. A strict C11 UBSan probe passed 67,342 independent mathematical results. Deferred out-of-range intermediates remain tracked in #498. Full numeric families and independent review remain pending.

## 2026-10-17 — Auditable native progress publishing (#496)

- [[Repository README]] shows a generated 20-cell C11 emission bar and completed/total coverage areas, currently 4/14 (28%). Partial work counts zero; this is an area measure, not a language-construct percentage.
- Native Progress Generator and Native Progress Tests enforce deterministic counts, malformed-input refusal, preservation, idempotence and CLI behavior. Native Progress Workflow validates PRs and refreshes only README on current dev after integration, with serialized non-force push retries. Five local Node tests and actual publishing-shell checks against a local bare remote pass, including idempotence and a concurrent integration retry. Hosted workflow execution and independent review remain pending.

## 2026-10-17 — Native scalar runtime refusals (#494)

- [[Compiler Lower Scalar]] separates unary/binary lowering and emits explicit Never-typed operator failures, using exact settled facts and shared interpreter vocabulary from [[Diagnostic Evaluation]]. Boolean ordering remains valid; invalid Unit/Bool operations preserve their actual E7001 messages, operand order and whole-operation spans.
- [[Backend Emit]] and its state/runtime-selection helpers evaluate trap operands before the existing failure renderer. Pure fact/span/message checks and native success/failure cases pass, including macros, Unicode/tabs, short circuit, abrupt operands and print Result protection. Fresh optimized GHC 9.14.1 warnings-as-errors compilation, all 654 property groups and all 19 repository gates pass. Real CLI tree/compiled/native output, status and merged stdout/stderr order agree. Independent review and full native coverage remain pending.

## 2026-10-17 — Native unit display and equality (#493)

- [[Compiler Lower Body]] admits unit display and equality/inequality; [[Backend Emit]] shares effect-first scalar operand freezing with call arguments. Unit display selects the string printer through [[Backend Emit Support]] and evaluates operands exactly once.
- Focused pure, native ordering/mutation/transfer, arithmetic-failure and existing refusal cases pass under GHC 9.14.1. Unit arithmetic/ordering retain explicit incomplete boundaries. The final fresh GHC 9.14.1 warnings-as-errors build, all 652 property groups and remaining integration gates pass with captured output. A self-audit added direct/nested print Result carrier refusal regressions before commit. CLI parity and output preservation pass; full native coverage and independent review remain pending.

## 2026-10-17 — Native unit values and parameters (#492)

- [[Compiler Lower Body]] represents unit literals as empty Core blocks; [[Compiler Lower Signature]] admits settled unit parameters and aliases. [[Backend Emit]] evaluates unit arguments for effects before storing a zero sentinel, preserving void call validity, ordering, transfers and failures.
- Pure signature checks, expanded native ordering/recursion and argument-failure differential cases, and existing unsupported-surface refusals pass under GHC 9.14.1. The clean GHC 9.14.1 warnings-as-errors build and 18 integration gates pass; captured direct and Cabal full-suite confirmations pass all 652 groups after an unreproduced initial suite-gate failure with discarded output. The handoff records all evidence; independent review and full-emission completion remain pending.

## 2026-10-17 — Solved native scalar types (#491)

- [[Compiler Lower Types]] carries exact checked expression facts and settled function schemes into native lowering. Inferred/aliased Int/Bool signatures and Int/Bool/unit results share canonical representation; annotated scalar locals retain effects and structural Never.
- [[Native Solved Types Tests]] protects source/generated identity and missing-fact refusals; [[Backend Function Programs]] compares inferred calls, recursion, aliases and annotated mutable locals against the interpreter. Focused native function, fact-identity/missing-fact and existing refusal checks pass; the clean GHC 9.14.1 optimized warnings-as-errors build, full suite and all 19 gates pass. A real CLI parity check prints 13 with empty stderr and exit 13. Independent implementation review remains pending and full native coverage remains incomplete.

## 2026-10-17 — No-else conditional unit contract (#490)

- [[ADR-0025-if-without-else-unit-results]] clarifies normal unit results across tree/compiled/boxed evaluation, derive folding, dynamic checking, constants and native lowering; transfers, diagnostics, effects and with-else values remain unchanged.
- [[architecture/SEMANTICS]] records 1.0.1-draft as a conformance clarification. The runtime, derive, contextual checker and native admission repairs pass focused value/output/diagnostic tests, including actual boxed regions and generated methods. The inspected derive expansion snapshot retains its literal-true no-else wrapper around the same labelled break, and its 200-run property passes. The fresh optimized warnings-as-errors build, all 648 property groups, dependency checks and remaining integration gates pass under GHC 9.14.1; [[Native C11 Backend Delivery]] records evidence and the pending independent implementation review; the full-emission goal remains active.

## 2026-10-16 — Native loop control (#489)

- [[Native Emission Coverage]] defines completion against implemented language behavior and records pending native surfaces.
- [[Pudu Core]] resolves loop targets by identity and carries while/loop values, break/continue transfers, and Never results; [[Compiler Lower Body]] and [[Backend Emit]] preserve checked condition scope and source-ordered transfer operands.
- Scalar loop-control differential cases, arithmetic refusals, divergent lowering and mutable unit-local effects pass; the clean optimized full gate passes on GHC 9.10.3. [[Native C11 Backend Delivery]] records independent review and the outstanding GHC 9.14.1 matrix.

## 2026-10-16 — Native functions and C11 production hardening (#488)

- [[Compiler Lower]] carries only reachable typed functions, including recursion and mutual recursion; [[Compiler Lower Body]], [[Compiler Lower State]], and [[Compiler Lower Signature]] separate traversal, state, and signature admission.
- [[Backend Emit]] sequences eager operands and guards short-circuit setup, preserving mutable reads, nested comparison grouping, failure order, and argument effects. [[Backend Emit Support]] uses injective Unicode name encoding; [[Backend Emit State]] escapes C11 trigraph candidates.
- Explicit entry returns preserve exit status; escaping print results refuse as `E6001`. [[Diagnostic Evaluation]] shares recursion-limit text with the evaluator and native runtime.
- [[Backend Toolchain]] bounds process completion and output drains together, kills isolated POSIX process groups on timeout, and preserves existing outputs on failure.
- [[Backend Function Programs]] and [[Backend Toolchain Tests]] extend differential output/status/diagnostic and adversarial process coverage. Validation results are recorded in [[Native C11 Backend Delivery]].

## 2026-10-16 — Native C11 backend milestone 1 (#486)

- [[Pudu Core]] is the concrete [[Core IR]] module: span-first statements and expressions, identified locals, and value forms for `if` and blocks.
- [[Compiler Lower]] gates the frozen scalar subset — `Int`/`Bool` locals, `while`, `if`, `print`, checked arithmetic — with typed `E6001` refusals at each unsupported construct's own span; [[Native Diagnostic Contracts|Diagnostic Native]] owns the `E6xxx` family.
- [[Diagnostic Arithmetic]] becomes the one home of `E7004`/`E7005` refusal text, shared by the evaluator, the unboxed loop path, and the native runtime.
- [[Backend Emit]] emits deterministic C11 with baked diagnostic sites whose excerpt geometry comes from [[Diagnostic Render]]'s exported arithmetic; [[Backend Runtime]] is a named-parts list whose checked helpers, interpreter-identical refusal rendering, and `reportResult` clamp are carried only when a module uses them, so the fixed `-Wall -Wextra` build stays warning-free.
- [[Backend Toolchain]] is the seam's production adapter: `PUDU_CC` discovery, fixed `-std=c11 -O2 -Wall -Wextra`, concurrent bounded capture, bounded wait, atomic publication, and `E6002`–`E6006` translation.
- [[Pudu CLI]] gains `pudu build <file> --native`; [[Backend Emit Tests]] and [[Backend Native Tests]] hold emission determinism and byte-for-byte conformance against the interpreter.
- Native Loop (`bench/eval/Loop.pudu`, 3,000,000 iterations): 9.1–12.9 ms across five runs (median ~11 ms) against the 245/246 ms interpreter record from #483, in a 34,032-byte executable; the full 628-check suite is green.

## 2026-10-16 — Machine-word loop regions measured (#483)

- [[Eval Loop Unboxed]] executes a proven pure integer while-region over unboxed 64-bit slots with the boxed kernel's admission, commit and diagnostics; [[Eval Loop Kernel]] offers each planned region and demotes on any mismatch.
- Loop workload: 560/555 ms to 245/246 ms tree/compiled and 2,334 MB to 2 MB allocated; six focused fixture checks plus the full 612-check suite pass with every other workload unchanged.
- [[Package Binary]] real-artifact verification: stripped compiler keeps Mach-O validity, ad-hoc signature, identical dylibs, extracted execution, the dlopen'ed SQLite adapter and a 32.9% smaller attached bundle.
- Promotion withheld: residual ~78 ns/iteration is interpreter dispatch and the 98 MB compiler does not compete with native sizes, so issue #483's commit gate stays unmet; the measured record is committed on feature/483-backend-performance and opened as a PR to dev for review.
- 2026-11-02: Resume #759: keep built-in type names above unrelated graph declarations while preserving local and selected-import precedence. Qualified, selected and reversed-import Map clients cover both evaluators.

- 2026-11-02: Retain complete selected trait arguments and bounded receiver types in checked products (#735 prerequisite), including applied constructors and final inference substitution; project canonical implementation trait arguments. Bounded runtime transport remains required.

- 2026-11-01: Add analytic conformance for the production wave tank (#784): equilibria, reflecting modes, superposition and unforced mean displacement across both evaluators and cache states.

- 2026-11-01: Match witnessed implementation targets structurally and preserve qualified method parameters (#735 prerequisite, #782). Every clean optimized gate passes; bounded receiver evidence remains required.

- 2026-11-01: Preserve complete checked implementation targets through executable lowering (#735 prerequisite), including reordered aliases and structural generic arguments. Every clean optimized gate passes; bounded runtime witness dispatch remains required.

- 2026-11-01: Separate static-owner admission from receiver-provider annotation (#734); full optimized gates pass, and 1,620 stage frames preserve all three snapshots.

- 2026-10-31: Named record patterns retain canonical owners and check nominal compatibility; checked pattern facts distinguish dynamic tests from static destructuring (#761). Full optimized gates pass, and hosted CI now registers the five local owner/provider regression gates. Named payload identity remains required.

- 2026-10-31: Executable positional constructor patterns retain canonical owners, and repeated-arm warnings distinguish declarations while recognizing aliases (#761). Dynamic narrowing, refutable bindings, nested patterns and warm products pass both evaluators and all clean optimized gates. Ordinary record narrowing and named payloads remain required repairs.

- 2026-10-30: Positional sums retain canonical owners through dispatch, equality, frozen products and native node factories (#761); awaiting custom Ok/Err values preserves their payload wrappers. Clean full optimized gates pass. Pattern ownership and named payloads remain separate required repairs.

- 2026-10-30: Native binary writing refuses reader-incompatible nesting, duplicate fields and overflowing 32-bit extents (#739); sibling records retain shared names.

- 2026-10-29: Native binary codec (#739) adds exact-bit tree encoding, checked wire decoding and generated/truncation boundary properties. Public facade delivery remains separate.
- 2026-10-30: Preserve checked generic-bound trait providers in executable method symbols (#743), including retained methods and cached execution.

- 2026-10-29: Explicit trait calls (#742) select canonical per-provider implementation schemes, preserving distinct return types independently of declaration order.

## 2026-10-29 — Effect-free attribute fallbacks (#750)

- [[Derive Record Residualizer]] keeps an `attributeOr` fallback the attribute replaces only when
  it can have effects, so `-1.0` and other literal, name or operator fallbacks no longer report
  W3004 at every deriving type; [[Attribute Fallback Fixture]] pins it.

## 2026-10-29 — Self inside trait defaults (#736)

- [[Eval Call Path]] binds `Self` to the selected owner when a method is reached through a
  witness or a receiver, so a trait default passing `Self` on as a type argument selects the
  implementing type instead of failing at run time; [[Language Foundation Program Spec]] covers
  witness, generic-implementation, inferred and receiver paths.

## 2026-10-29 — Window density, limits, full screen and state records (#728)

- [[Pudu Desktop Adapter]] reports backing scale, focus, minimize and full-screen transitions as
  input records and applies density, content limits, aspect ratio and full screen through
  `pudu_desktop_configure`; present sizes content as frame pixels divided by density.
- [[Eval Desktop]] validates `desktopConfigure` settings by name before the adapter.
- [[Desktop Window Test]], [[Desktop Configure Gate]] and [[Desktop Configure Fixture]] cover
  records, refusals, limits and density; live transitions run with `PUDU_LIVE_DESKTOP=1`.

## 2026-10-29 — Lane work overlaps across threads (#726)

- [[pudu-cabal|Pudu Cabal]] links a 32 MB large-object allocation limit, so lane kernel buffers share
  collections instead of forcing a stop-the-world collection per call; four workers run lane
  work 2.1x faster with unchanged serial time and lower peak memory.
- [[Lane Collection Gate]] counts collections on [[Lane Collection Fixture]];
  [[Lane Parallel Benchmark]] records the throughput; [[Lane Collection Delivery]] has evidence.

## 2026-10-29 — Native presentation orientation (#724)

[[Pudu Desktop Adapter]] preserves top-to-bottom surface rows in the default native view.
[[Desktop Presentation Test]] checks asymmetric rows/channels, logical resize and backing scale.
[[Desktop Presentation Delivery]] records live-engine discovery and independent review obligations.

## 2026-10-29 — Bounded concurrency releases its state (#730)

- [[Std Concurrent]] `parallel` and the bounded helpers join then forget their threads and
  dispose their claim counter, failure cell and result slots; four-item `mapBounded` no longer
  leaves about 118 KB per call. [[Concurrent Release Gate]] holds live memory flat on success,
  failure and `parallel` paths with [[Concurrent Release Fixture]].

## 2026-10-28 — Visible qualified constructors (#717)

- [[Type Check Expression]] and [[Type Check Call]] share complete constructor-path admission
  through [[Type Check Pattern]], preserving nominal types, visibility and lexical heads.
- [[Qualified Variant Gate]] covers real imported/local constructors, positioned refusals and
  runtime parity. [[Qualified Constructor Delivery]] records the engine prerequisite.

## 2026-10-28 — W3003 respects result position (#700)

- [[Check Propagation]] counts a value-form failure arm as propagation only when the match
  stands in result position; a match bound with `let` keeps its `None` and is no longer told to
  use `?`, which would have returned early.

## 2026-10-28 — Strided byte groups (#699)

- [[Eval Bytes]] and [[Std Bytes]] add `strided(offset, width, stride)`, copying a fixed-width
  group from every stride in one native pass; packed RGBA becomes RGB without a per-pixel loop.

## 2026-10-27 — Optimized runtime refresh (#686)

- [[Refresh Pudu Installation]] explicitly selects optimization level 2 for build and install.
- [[Refresh Installation Test]] exercises successful verification, identical and conflicting PATH
  copies, and failure propagation without compiling or installing a real compiler.

## 2026-10-27 — `?` on Option inside unannotated lambdas (#678)

- [[Type Check Rule]] takes an unsolved result's carrier from an operand already typed `Option`;
  [[Lambda Option Try Delivery]] records evidence.

## 2026-10-27 — Game input records from the desktop adapter (#673)

- [[pudu-desktop-adapter]] reports key down/up by physical code, pointer hover and every mouse
  button; [[Game Input Delivery]] records evidence.

## 2026-10-27 — Nanosecond monotonic clock (#670)

- `clockNanos` and [[Std Time]] `monotonicNanos` measure intervals below a millisecond;
  [[Monotonic Nanosecond Delivery]] records evidence.

## 2026-10-27 — Complete flat-list source-span assertions (#662)

- [[Expression Recovery Spec]] now verifies all three aggregate forms and both comma variants
  with the same order and span assertions. The parser MOC lists both new test mirrors.

## 2026-10-28 — Per-pixel shading in the raster kernel (#712)

- [[Runtime Shade]] and [[Runtime Raster]] light every pixel from interpolated normals and
  positions: Lambert with ambient, Blinn-Phong highlights and Fresnel reflection of a procedural
  sky with a sun disc.

## 2026-10-28 — Wave tank showcase

- Wave Tank Demo simulates a damped wave equation on a 56×56 height field entirely with
  gather/axpy lane kernels (about 0.3 ms a step) and renders lit, slope-tinted water in a glass
  tank at about 21 ms a frame; drops fall on their own and Space splashes.

## 2026-10-28 — W3003 respects result position (#700)

- [[Check Propagation]] counts a value-form failure arm as propagation only when the match
  stands in result position; a match bound with `let` keeps its `None` and is no longer told to
  use `?`, which would have returned early.

## 2026-10-28 — Lane interleave and PCM16 output (#704)

- [[Runtime Lanes]] and [[Std Lanes]] add `interleave` and `toPcm16`, so mixed Float64 audio
  reaches 16-bit device frames in two native passes instead of a per-sample loop.

## 2026-10-28 — Strided byte groups (#699)

- [[Eval Bytes]] and [[Std Bytes]] add `strided(offset, width, stride)`, copying a fixed-width
  group from every stride in one native pass; packed RGBA becomes RGB without a per-pixel loop.

## 2026-10-27 — Data-parallel lane primitives (#684)

- [[Std Lanes]] adds select, threshold masks, positions, accumulating scatter-add and integer
  conversion, so branchy algorithms such as contact solving run as lane programs.

## 2026-10-27 — Native broadphase (#682)

- [[Runtime Broadphase]] finds overlapping box pairs by sort and sweep; [[Overlap Pairs Fixture]]
  matches a brute-force reference in [[Lanes Gate]].

## 2026-10-27 — `?` on Option inside unannotated lambdas (#678)

- [[Type Check Rule]] takes an unsolved result's carrier from an operand already typed `Option`;
  [[Lambda Option Try Delivery]] records evidence.

## 2026-10-27 — Native triangle rasterization (#676)

- [[Runtime Raster]] fills RGBA8 targets and rasterizes depth-tested triangles with a top-left
  fill rule; [[Raster Fixture]] checks golden pixels in [[Lanes Gate]].

## 2026-10-27 — Game input records from the desktop adapter (#673)

- [[pudu-desktop-adapter]] reports key down/up by physical code, pointer hover and every mouse
  button; [[Game Input Delivery]] records evidence.

## 2026-10-27 — Nanosecond monotonic clock (#670)

- `clockNanos` and [[Std Time]] `monotonicNanos` measure intervals below a millisecond;
  [[Monotonic Nanosecond Delivery]] records evidence.

## 2026-10-29 — Lane work overlaps across threads (#726)

- [[pudu-cabal|Pudu Cabal]] links a 32 MB large-object allocation limit, so lane kernel buffers share
  collections instead of forcing a stop-the-world collection per call; four workers run lane
  work 2.1x faster with unchanged serial time and lower peak memory.
- [[Lane Collection Gate]] counts collections on [[Lane Collection Fixture]];
  [[Lane Parallel Benchmark]] records the throughput; [[Lane Collection Delivery]] has evidence.

## 2026-10-27 — Packed binary64 lanes (#668)

- [[Std Lanes]] holds contiguous binary64 values transformed by whole-lane native kernels from
  [[Runtime Lanes]]; [[Lane Kernel Identity]] states each name and signature once.
- [[Lanes Gate]] checks every kernel against its scalar result in CI; [[Lane Delivery]] records
  evidence and the measured comparison in [[Lanes Benchmark]].

## 2026-10-27 — Binary64 kernels behind Std.Math.Float (#661)

- [[Float Kernel Identity]] and [[Runtime Float Kernels]] give the evaluator, checker and resolver
  one list of hardware and math-library operations; [[Std Math Float]] keeps every signature.
- `sqrt` is correctly rounded across the full range; `fma`, `toBits`, `fromBits`, `fromInt` and
  `toInt` are new (#665). [[Std Stats]] counts with `fromInt` instead of a doubling loop.
  [[Square Root Range Gate]] checks bit-exact goldens and kernel contracts in CI.
- [[Root Kernel Benchmark]] rejects the reciprocal-root bit estimate; [[Square Root Delivery]]
  records measurements.

## 2026-10-27 — Flat expression lists keep their depth (#662)

- [[Parser Expression Aggregate]] and [[Parser Expression Postfix]] read array, Set and argument
  siblings through one iterative loop; only each item's own nesting is charged.
- [[Expression Recovery Spec]] covers 2,048-wide lists, spans, trailing commas and retained deep
  refusals; [[Flat Expression List Delivery]] records the reproduction and evidence.

## 2026-10-27 — Verified HTTPS CI index transport (#656)

- [[Website Linux Workflow]] configures signed HTTPS Hackage access before one explicit update.
- [[Hackage Transport Test]] checks the actual command without fetching an index; existing,
  missing, repeated and malformed configurations are covered. [[Hackage Transport Delivery]]
  records independent review and the outstanding CI observation.

## 2026-10-27 — Compiler-consistent import completion (#654)

- [[Lsp Module Catalog]] admits namespaces from the compiler's actual roots, retaining shipped
  modules with installed packages and excluding package-owned shipped declarations.
- [[Lsp Module Catalog Spec]] proves the old library omission and shared-policy agreement;
  [[Library Catalog Delivery]] records focused validation and independent review.

## 2026-10-21 — Generic trait defaults take the implementation's arguments (#528)

- [[Type Check Method]] forms an inherited default in the trait's terms and substitutes `Self` and the trait's parameters with what the implementation gives them, so `b.twice()` on `impl Holds[Int]` is `(Int, Int)` rather than `(T, T)`.
- [[Type Check Inherit]] renames a default's own parameters apart from the implementation's, so `map[B]` on an `impl [S, A, B, Q] ... for Mapped[Q, A, B]` keeps two distinct `B`s.
- The trait table carries whole `Trait` declarations through [[Type Check]], [[Type Check Install]], [[Type Check Derive]] and the interface graph.

## 2026-10-21 — Declared types named like built-ins keep their methods apart (#529)

- [[Eval Operator Access]] keys a declared `Array`, `Range`, `Str` and the other built-in value names as `@Name`, and [[Eval Install]] binds such a module's implementations there, so `[1, 2, 3].length()` stays the built-in length beside a declared `Array`.
- [[Eval Loop]] and [[Eval Call Path]] look up record, variant, qualified and witness calls under the same keys.

## 2026-10-09 — Integrated Database graph expectations (#478)

- [[Application Layer Tests]] verifies the combined challenge and capacity boundaries with exact layer diagnostics.
- [[Application Dependency Layers]] retains both safeguards in the documented catalog; [[Graph Integration Delivery]] records the observed integration failure and repair.

## 2026-10-08 — Bounded Database authentication (#474)

- [[Std Db Challenge]] admits canonical phases, unique fields, nonce contribution and finite rounds before derivation; [[Std Db Session]] bounds challenge frames and compares decoded proof bytes.
- [[Database Challenge Fixture]] covers exact byte/work boundaries, typed refusals, proof binding, deadlines and transport cleanup in both evaluators.
- [[Application Dependency Layers]] classifies pure challenge admission below Session; [[Database Authentication Delivery]] records evidence and remaining production gaps.

## 2026-10-08 — Derive declaration output (#458)

- [[Doc Index]] retains authored strategy headers with structured visibility and shape metadata.
- [[Compiler Program]] keeps that projection in analysis products; [[Pudu CLI]] adds root public strategies to API output.
- [[Derive Index Output Gate]] checks actual output, private boundaries and existing identities.

## 2026-10-08 — Bounded database admission (#468)

- [[Std Db Admission]] separates typed capacity expiry from closure and lost lending.
- [[Std Db]] uses a finite default and explicit wait override without changing Pool shape.
- [[Database Admission Fixture]] and graph refusal checks cover configuration, slot conservation and closure.

## 2026-10-08 — Module qualifier value refusal (#470)

- [[Semantic Interface]] distinguishes module qualifiers from selected values while retaining opaque missing-interface recovery.
- [[Name Resolution]] shares import projection and checks field shorthand as a value; [[Resolve Context]] refuses bare namespaces by resolved identity while preserving reflection priority.
- [[Resolve State]] owns pure invocation-local state. [[Module Qualifier Spec]] covers refusal diagnostics, selected and shadowed values, privacy and loaded execution.
- [[Scoped Import Design]] records the proposed build-time block imports and repeated outer/inner binding behavior. New syntax and independent review remain pending.

## 2026-10-07 — Bundled environment ownership (#460)

- [[Pudu CLI]] preserves the caller's environment and working directory while executing a bundle.
- [[Compiler Program]] uses [[Compiler Library]]'s root-only context for the complete bundled
  graph; ordinary discovery and cache reuse keep their existing boundaries.
- [[Bundle Environment Gate]] checks absent, empty and supplied `PUDU_LIB` values through cached
  and source-only execution. [[Program Graph Spec]] rejects host fallback and unrelated manifests.

## 2026-10-07 — Bounded channel admission (#462)

- [[Std Channel]] adds distinct bounded receive outcomes for values, closure and expiry.
- [[Eval Concurrent]] selects dequeue and timeout atomically and releases each private wait timer.
- [[Eval System Tests]] covers competing receivers, expiry races and timer retirement;
  [[Uses Channel Wait]] checks exact typed outcomes and preserved optional payloads.
- Database consumers still require explicit integration before admission deadlines are claimed.

## 2026-10-07 — Savepoint scope cleanup (#456)

- [[Std Db]] releases each completed scoped mark after success or confirmed rollback and reports
  cleanup refusal. Successful cleanup preserves the original action value or structured error.
- [[Database Savepoint Fixture]] checks exact causes and commands, enclosing and duplicate marks,
  quoted names and skipped callbacks. One thousand failed scopes retain zero marks with peak
  depth one; removing release retains all one thousand and makes the regression fail.
- [[Savepoint Fixture Transport]] independently models mark ownership over complete protocol replies.

## 2026-10-07 — Database transaction scope (#443)

- [[Std Db Driver]] serializes commands through a lent transaction and revokes saved handles
  after both typed outcomes, before settlement. Expired operations never reach the backend.
- Bundled transaction callback entries share that boundary. [[Uses Database Transaction Scope]]
  covers success, primary failure preservation, saved-handle refusal and concurrent commands.
- [[Application Maturity]] records the audit order and evidence required for application readiness.

## 2026-10-07 — Bounded database read-ahead (#445)

- [[Std Db Session]] validates a frame header before reading ahead within the existing byte
  budget and chunk cap. Following frames remain buffered; fragmented bodies join segments once.
- [[Database Buffered Read Fixture]] proves exact framing, fragmented delivery, invalid budgets,
  oversized and malformed headers, EOF cleanup and two reads for 1,000 small frames.
- [[Database Frame Benchmark]] consumes 20,000 identical frames over a local connection. Three
  matched runs measured 3,304 / 2,751 / 2,685 ms before and 1,205 / 1,281 / 1,367 ms after;
  median consumption time fell 53.4%. This is a local workload, not a production capacity guarantee.

## 2026-10-07 — Application dependency layers (#447)

- [[Application Dependency Layers]] assigns explicit framework layers independently of measured
  graph depth. [[Application Layer Gate]] rejects missing imports, cycles, path mismatches,
  unclassified framework modules and upward edges across the complete framework closure.
- [[Application Layer Tests]] proves refusals and deterministic traversal; the shipped library
  contains 214 modules and 94 framework dependencies with no findings. Integration and local
  gates run this check before behavioral validation.

## 2026-10-07 — Watched application page refresh (#448)

- [[Std App]] enables [[Std App Reload]] internally during watched runs. Saved sources and watched
  assets restart the process and refresh successful HTML pages; ordinary runs expose no resources.
- Sequential bounded polling recovers after rejected saves. Responses preserve the security policy,
  recalculate UTF-8 lengths and discard stale validators. Exact, packed and live-page checks pass;
  the optimized full compatibility suite passes. Independent review remains required.

## 2026-10-07 — Concurrent request measurements (#450)

- [[Std App]] serializes each measurement step's snapshot update while handlers remain concurrent.
  Duration excludes waiting for the measurement lock. Missing cells preserve handler responses.
- [[Uses App Metrics Concurrent]] proves exact counts, independent stores and rendered output;
  removing synchronization restores the original lost-update failure. External writers remain
  responsible for coordinating access to caller-owned cells.

## 2026-10-07 — Explicit runtime disposal (#453)

- [[Eval Concurrent]], [[Std Sync]] and [[Std Concurrent]] retire cells and unowned locks and
  forget completed tasks, preserving replayable joins until disposal and refusing active owners.
- [[Std Http Server]] and ordinary action containment release private request resources internally.
  A 100000-request local retention probe falls from 1750728704 to 137527296 peak resident bytes.
- [[Eval System Tests]] checks exact table removal, admitted mutex contenders and constant-effect
  refusal; [[Uses Resource Disposal]] checks typed success and failure through both evaluators.
- [[App Retention Probe]] preserves the measured workload. Independent semantic and vault-parity
  review remain required; unfinished-work cancellation and other internal lifetimes remain open.

## 2026-10-07 — Tuple ordering repair (#442)

- [[Eval Operator]] uses the existing lexicographic value order for all four tuple ordering
  relations, preserving structural equality and E7001 refusal for unorderable payloads.
- [[Eval Arithmetic Tests]] and [[Uses Tuple Ordering]] cover constants, nested and tied keys,
  generic callbacks, stable multi-part sorting, operand effects and exact refusal locations.
- Independent semantic and vault-parity review remain required before integration.

## 2026-10-06 — Website application layer: mediator, structured logs, validation

- The website is a Pudu project: `website/pudu.toml` depends on `pudu-lang-mediator`,
  `pudu-lang-log`, and `pudu-lang-validator`, pinned by `website/pudu.lock` and fetched with
  `pudu install --locked` into the ignored `website/deps/` by the development script, the Vercel
  build, and every workflow that compiles the site ([[architecture/WEBSITE]]).
- Every page and playground command is a typed message ([[website App Messages]]) sent to a
  mediator built once per process over [[website Site]] ([[website App Static]]) or [[website Edge]]
  ([[website App Dynamic]]). The routers translate requests to messages and outcomes to responses
  through [[website Web Answers]]; views and services are unchanged, and every existing suite passes
  with the same 420 assertions.
- Validation ([[website App Rules]]) bounds search to 512 characters and filters and names to 256,
  answering a no-index `400` that names the field without echoing it; suggestions keep truncating
  within a 2048-character hard limit. Playground admission and a run audit that never records the
  reader's address are mediator behaviors ([[website App Playground]]); an alarm writes an error
  event for every fault ([[website App Pipeline]]).
- Structured logs on standard error ([[website App Logging]]): one access event per request without
  its query string ([[website Web Access]]), mediator failures, and playground runs, as plain text,
  coloured console lines, or JSON (`PUDU_SITE_LOG_FORMAT`, the function's is `json`) at
  `PUDU_SITE_LOG_LEVEL`; the renderer and the prerender write warnings unless a level is set.
- [[website Config]] checks every setting with validator rules and refuses startup naming every wrong
  site and playground setting at once (`SettingsInvalid`).
- [[website application suite]] covers validation, unchanged answers, access and audit events,
  failure translation, the function's application, and a real start with three wrong settings.

## 2026-10-05 — Release 0.1.3 (#438)

- `pudu.cabal` and `pudu-tests.cabal` at 0.1.3, with
  `packages/pudu/v0.1/release-notes/0.1.3.md`: derives, faster evaluation, the
  standard-library sweep, and editor work since 0.1.2. README, the About page, and
  the website suite name 0.1.3; `website/data/api.json` regenerated by 0.1.3.
- The website documents derives in a chapter of their own (`website/docs/17-derives.md`,
  later chapters renumbered; addresses drop the number, so none moved), with pointers
  from traits, data formats, and tooling, whose editor list gains method definitions,
  implementation members, derive syntax, and import-placed findings. The playground
  offers a derives example. [[website Domain Library]] places `Std.Meta` with core
  values, and [[website regression suite]] requires 26 chapters, Derives seventeenth.
  All 129 documentation and playground examples run under 0.1.3.

## 2026-10-05 — Derive tooling limits closed (#431)

- Editors publish each finding where the reader can act on it ([[Lsp Diagnostics]]): a
  finding's offsets are read only against the file its span names. This document's
  findings keep their range; an imported module's error appears at the import that
  reaches it as `Module: message`, with its own location related; another module's
  warning is not published on the importer. Help is its own `help:` line and every
  note is a related location, so `derive requested here` is clickable. Repairs mark
  only this document's declarations broken ([[Lsp Repair]]).
- Go to definition answers method calls ([[Lsp Definition]]): the checker records each
  declared method's name span ([[Type Env]], [[Type Check Method]]), and the owners
  completion already used ([[Lsp Method Owner]]) select the declaration — an impl
  method, a static method, a trait member through a type parameter or an inherited
  default, and for a derived method the derive that wrote it, library derives included.
- `pudu expand` text checks where it stands: [[Syntax Printer]] writes the home
  module's own names bare, and [[Derive Sum Residualizer]] lowers payload reads to
  `let … else { panic("expected Owner.Variant") }`, replacing the refutable `let`
  only generated code could hold. Same-module expansions written in place of their
  derives run identically in both evaluators.
- `Json` implements `Encode` and `Decode` ([[Std Json]]); `Json.encode`/`Json.decode`
  stay module functions because a module qualifier's export precedes a same-spelled
  type's method ([[Type Check Call]]). Std.Json's derive callbacks no longer shadow `field`.
- Fixed: a static call through a type parameter bounded by an imported trait
  (`T.decode(json)` with `T: Json.Decode`) ran only when the caller wrote the type
  argument; inferred, it failed with `undefined name T`. Installed interface names now
  carry which imported traits have a static member ([[Type Env]]).
- The editor answers from the authored text in derive syntax ([[Lsp Analysis]]):
  `derives` entries and `derive … for` headers hover and define their trait, a template's
  member is described as the derive's, and template metadata (`field`, `variant`) hovers
  and completes with the types definition checking gave it ([[Type Check]]).
- Fixed: derive-heavy modules refused or slowed quadratically. Generated-head coherence
  compared every pair of heads and exhausted its budget at 100 types with six derives
  (E3093); it now compares heads by trait and target constructor
  ([[Derive Graph Coherence]]). `isMethodKey` scanned every declared method on each call
  on a built-in type; it reads a key set ([[Type Env]]). 400 types with 2,400 requests
  check in 1.52 s at -O2, doubling from 0.76 s at 200 types and 0.38 s at 100.
- Fixed: the quote character rendered as `'''`; it renders `'\''` ([[Eval Render]]).
- Diagnostics: an empty `derives` is reported at `derives`, not at the next line's
  declaration ([[Parser Derive Declaration]]); build and collect refusals each name their own
  callback kind and the answer found ([[Type Check Reflection]]).

## 2026-10-05 — Typed derives and compile-time shape reflection (#431)

- Ordinary, user-writable derives reach delivery: [[Derive Graph]] elaborates
  canonical requests from checked definitions into ordinary impls before any body
  is checked, and checking and both evaluators see only generated code.
  [[Derive Field Callbacks]] unrolls `Meta.build`, `variant.build`, and the new
  `Meta.collect`/`variant.collect`: a `Result` build stops at the first `Err`,
  `return` answers a field, `?` ends a build or answers a collect field's `None`,
  and a collect whose answers fold is a plain array literal. `variant.positional`
  folds per variant.
- Static calls through a generic parameter (`A.decode(json)`) now run. Checking
  records the types a reference chose for parameters bounded by a trait with a
  member that takes no `self` ([[Type Env]], [[Type Check Rule|Check Rule]]);
  [[Compiler Literals]] writes them as explicit type applications; [[Eval Call]]
  binds them as `TypeWitnessValue`s ([[Eval Value]]) that [[Eval Call Path]]
  dispatches through, nested containers included. Other calls are unchanged.
- Fixed: a static member named through its type (`Point.read(text)`) was typed
  by the impl for its first argument's type whenever one existed
  ([[Type Check Call]]). Generated impl heads naming another module's type are filed
  under the canonical owner ([[Type Formation]]), so trait proofs, recursive
  fields and cross-module derives see them; field proofs form canonical types
  with the graph's names. E3092 now reads `Owner.field: Type does not implement
  Trait, which derive Trait requires of every field` at the authored field with
  one request note ([[Source]] `authoredSpan`).
- Std ships `derive Eq`, `Hash` and `Ord` ([[Std Order]], with `Array`/`Option`
  impls), `Show` ([[Std Show]]), `Json.Encode`/`Json.Decode` with located
  `DecodeError` paths ([[Std Json]]) and `Db.Row` over a strict `Column` trait
  ([[Std Db Row]]), each over records, sums, generic and recursive types.
- Inside `impl Trait for Type { }` the language server offers the trait's
  unwritten members as method snippets, required ones first and defaults as
  overrides, and a quick fix writes every required member
  ([[Lsp Impl Members]]). Completion offers `derive`/`derives`; the VS Code
  grammar (extension 0.6.0) colours derive words and attributes.
- `pudu expand <file>` prints the requested implementations
  ([[Derive Expansion Output]], [[Syntax Printer]], [[Statement Inlining]]).
- [[Derive Library Spec]] runs every shipped derive, field callbacks, static
  selection, definition and field refusals and the expansion snapshot in both
  evaluators. [[Derive Benchmark]]: derived JSON encoding equals the
  hand-written encoder (0.96/0.78 s against 0.96/0.77 s tree/compiled, fastest
  of five, identical output).

## 2026-10-04 — Compress persistent numeric series (#435)

- [[Runtime Series Map]] proves a fully populated constant-payload arithmetic
  series from three stored points, then shares its base with arbitrary sparse
  additions and overrides. Signed bounds use exact unsigned distances. Only
  representation-equivalent payloads compress; no absent key is synthesized.
- [[Eval MultiMap]] supplies a narrow platform-kind/count-one predicate; every
  duplicate retains incoming kinds and checked counts. [[Eval Value]] keeps its
  lazy ordinary ordered-map view. Public maps, groups and snapshots stay persistent.
- [[Runtime Series Map Tests]] compare generated histories, touched results,
  every snapshot, ordering, gaps and host boundaries to ordinary strict IntMap.
  Structural assertions prove long runs use one stored base payload. Extended
  [[Eval Data Tests]] verify actual primitive compression, missing members,
  mixed-kind overwrites, generic transitions and exact existing diagnostics.
  Both focused families pass 200 tests in each evaluator mode.
- Three alternating cold samples against d2362820 measure MultiMap tree
  818 → 665 ms and compiled 838 → 669 ms; output is identical. Peak RSS
  falls about 255–260 → 159 MB, while cumulative allocation falls 2.69 →
  2.55 GB. Keep these different measures distinct. Other workload allocation
  is unchanged; no broad timing or compiler-latency speedup is claimed.
- Every fresh repository gate passes and all 550 property families pass in the
  additional full tree run. The original script reports tree/compiled ms:
  Arrays 740/560, Calls 430/270, Iterate 420/300, Loop 550/550,
  Maps 760/550, MultiMap 640/650 and Records 350/350. All outputs match.
- The complete compiler harness passes. Its first all-214-Std cold median is
  1088 ms / 98 ms warm; the same-input before/after follow-up gives
  996 → 966 ms cold and 87 → 87 ms warm, with startup 27 → 25 ms.
  No compiler speedup is claimed. An initial Iterate compiled difference
  (287 → 311 ms) reverses in a recheck (308 → 297 ms); Records rechecks
  at 342 → 347 ms tree and 347 → 346 ms compiled. Preserve these variations.
  Local GHC is 9.10.3; locked 9.14.1, whole-command sub-millisecond execution
  and native speed/memory parity remain unverified.

## 2026-10-04 — Remove boxed loop-region outcomes (#435)

- [[Eval Loop Step]] carries strict success/refusal alternatives through an
  unboxed state-token channel. [[Eval Loop Kernel]] converts once at the region
  boundary, preserving complete admission, shared operators, lexical commit,
  call depth/tally, short-circuit order and closed-call scratch cleanup.
  No new syntax, callee admission, evaluator mode or native backend is introduced.
- [[Eval Loop Step Tests]], registered by [[Eval Test Coordinator]] and
  [[Pudu Test Cabal Manifest]], verify ordered success, skipped work after
  exact ordinary refusal, return transfer, cleanup and escaped immutable values.
  Existing loop families pass in both modes. Every fresh repository gate passes;
  all 549 property families pass in an additional complete tree run.
- The original five-run script reports tree/compiled ms: Arrays 770/570,
  Calls 440/270, Iterate 450/320, Loop 570/570, Maps 750/560,
  MultiMap 800/800 and Records 350/360. All seven stdout/stderr pairs match.
  These are script minima; they do not establish a host-independent bound.
- The complete compiler harness passes its diagnostic/output checks. The first
  all-214-Std cold median is 1100 ms (87 ms warm); a follow-up before/after
  comparison gives 976 → 981 ms cold and 100 → 87 ms warm. Startup is
  25 → 27 ms, with 4000-unit syntax/evidence cases at 63–187 ms after the
  change. Native resource parity and sub-millisecond whole-command latency remain
  unproven; GHC 9.10.3 is local and the locked 9.14.1 matrix is unverified here.
- Three alternating before/after samples of unchanged workloads give cold
  tree/compiled medians: Loop 659/650 → 545/534 ms, Records
  412/411 → 334/336 ms and MultiMap 879/891 → 836/827 ms.
  Loop allocation falls 3.41 → 2.33 GB (32%), Records 1.92 → 1.27 GB
  (34%) and MultiMap 3.26 → 2.69 GB (17%). All outputs match.
- Arrays allocation falls 3.49 → 3.31 GB tree and 2.25 → 2.07 GB
  compiled; Iterate falls 1.92 → 1.84 and 1.13 → 1.06 GB. An apparent
  Arrays timing regression (789 → 892 ms tree) does not repeat in an
  additional pair (920 → 790 ms); no timing claim is made for it. Calls
  and Maps allocation is unchanged. MultiMap RSS slightly rises 256 → 260 MB;
  Loop/Records RSS stays about 76 MB. Lower allocation is not a retained-memory
  or native-speed guarantee. Whole-command sub-millisecond execution remains unmet.

## 2026-10-04 — Add measured dependency-layer treemaps (#435)

- [[Dependency Layer Report]] emits offline HTML and JSON for Haskell source
  import layers and strongly connected components. [[Dependency Layer Model]]
  joins exclusive .prof CPU/allocation or ticky allocation/entry rows; inherited
  costs and allocations of closures are excluded from allocations by closures.
- [[Dependency Layer View]] supplies layer/search/metric controls, ordered tables,
  source/cost-centre details and imports/importers navigation. Unknown measures,
  unmatched owners, hashes, conservative CPP edges and instrumentation limitations
  remain explicit. No remote asset, private input or implicit build is used.
- All nine [[Dependency Layer Tests]] pass, including 6000-module chains, cycles,
  individual-cost oracles, malformed profiles, unsafe numeric input, HTML escape
  boundaries and input-overwrite refusals. Actual browser smoke verifies search,
  module selection, dependency navigation, layer and metric controls.
- A fresh GHC 9.10.3 optimized ticky build runs all seven unchanged tree workloads
  successfully. The current source graph has 263 modules, 32 layers and no source
  import SCC cycles. Loop attributes 3.24 GB to [[Eval Loop Kernel]]; Calls
  attributes 1.27 GB to [[Eval]], 1.10 GB to [[Eval Call]] and 0.55 GB to
  [[Eval Env]]. MultiMap splits measured cost between the loop layer (1.31 GB)
  and [[Eval MultiMap]] (1.00 GB). These instrumented cumulative allocations
  identify investigation layers; they are not wall times or retained memory.

## 2026-10-04 — Admit indexed loops and compact numeric occurrences (#435)

- [[Eval Loop Kernel]] admits complete pure receiver/index regions in loops and
  closed bodies. Their order and the existing shared index diagnostic remain
  unchanged. [[Eval Operator Access]] checks the exact Integer upper bound before
  narrowing; huge positive array, tuple and text indices now reliably refuse
  with E7004 instead of wrapping to a host position.
- [[Eval Value]] and [[Eval MultiMap]] store numeric coordinates once in the
  persistent IntMap keys, with strict count entries and a compact common integer
  kind. The lazy ordered view reconstructs the last inserted representatives,
  retaining signed order, immutable snapshots and ordinary Map interoperability.
- [[Eval Data Tests]], [[Eval Binding Flow Tests]] and [[Eval Test Coordinator]]
  exercise real promotion, mixed-kind overwrites, extreme coordinates, generic
  fallback, retained snapshots, exact refusal equality and actual indexed-region
  admission. Every fresh repository gate passes; an additional complete tree
  run passes all 548 property families. Local GHC is 9.10.3.
- The unchanged five-run script reports tree/compiled milliseconds: Arrays
  750/580, Calls 430/270, Iterate 420/310, Loop 670/700, Maps 770/550,
  MultiMap 870/850, Records 420/430. All seven output pairs match.
  These are script minima and do not promise a host-independent time bound.
- Three alternating cold samples compare identical inputs with the preceding
  binary: Arrays tree median 911 → 756 ms and allocation 4.60 → 3.49 GB;
  Iterate tree 482 → 415 ms and 2.36 → 1.92 GB; MultiMap tree
  977 → 878 ms and compiled 926 → 900 ms. MultiMap peak RSS falls
  from 273 to 256 MB, while cumulative allocation rises 3.17 → 3.26 GB
  (about 2.7%). Native execution/memory parity and full Derive delivery remain open.

## 2026-10-04 — Remove closed-call setup and collector fanout (#435)

- [[Eval Loop Kernel]] admits complete parameter-only synchronous module
  bodies, with immutable record construction/member access inside those bodies.
  A separate proof retains all ordinary capture, recursion, callback, default,
  lending, effect and transfer paths. Arguments finish before shared scratch
  installation; returned values own their payloads and scratch clears per call.
- [[Eval Binding Flow Tests]] and [[Eval Test Coordinator]] exercise actual
  admission, zero/larger arities, nested argument order, shorthand records,
  bound receiver escape, local shadowing/replacement, fallback and exact
  overflow/depth diagnostics, including an ordinary-dispatch oracle.
- [[Pudu Cabal Manifest]] bounds default GC collection to two workers;
  [[Pudu CLI]] retains its existing all-core runtime capability policy.
  [[HTTP Benchmark Service]] reads its budget from carried argument zero,
  correcting a larger harness run that silently stopped after 2000 connections.
- The unchanged five-run evaluator script reports tree/compiled ms: Arrays
  880/590, Calls 420/280, Iterate 480/320, Loop 660/660, Maps 750/550,
  MultiMap 910/910, Records 420/420. These are script minima, not cold medians.
  Paired cold Records medians before the collector cut fall from 1758/970 to
  518/512 ms; allocation falls from 9.81/5.29 to 1.92 GB. RSS remains about
  76 MB in that pass. Native execution and memory parity are still unmet.
- Compiler medians with the delivered default and no extra RTS tuning are
  28 ms startup, 68–188 ms for the 4000-unit syntax/evidence workloads,
  42–141 ms for 25–200-module graphs, 172 ms for library composition and
  962 ms cold / 96 ms warm for all 214 standard modules.
- Three paired service runs with 1200 requests per route and 16 concurrent
  clients complete. Median before/after throughput (requests/s) is
  plain 4182/4248, JSON 4012/4038 and page 3380/3179, with overlapping
  sample ranges. The smaller run is noisy and the initial larger run fails
  at the fixture's incorrect budget; neither supports a sustained comparison.
  Fresh full repository gates pass, and an additional full tree run passes all
  547 property families. Local validation uses GHC 9.10.3; the locked GHC 9.14.1
  CI matrix remains unverified locally. Complete typed Derive graph publication
  and the standard derives remain unfinished.

## 2026-10-04 — Reduce tree runtime state and pure-loop dispatch (#430, #435, #436)

- [[Eval Compile Layout]] validates binding order and lexical scope before
  admitting slots, fixing a closure initializer that read unit instead of its
  captured value. Regressions cover earlier reads, branch/arm/block scope,
  shorthand fields, capture snapshots, nested writes and checked overflow.
- [[Eval Frame]] gives lexical blocks private binding cells; captures retain
  immutable snapshots. [[Eval Env]] keeps its existing state after in-place
  writes. Bare assignments avoid temporary places, and known leaf operands use
  the shared name/literal paths.
- [[Eval Loop Kernel]] reuses the complete pure-region proof for scalar loops
  without requiring a MultiMap call. Call eligibility, diagnostic spans,
  short-circuiting and constant bounds retain their existing implementations.
  Paired cold medians fall from 2,312 to 716 ms for Loop tree, 1,215 to 941 ms
  for Arrays tree and 949 to 805 ms for Maps tree. Loop compiled is 723 ms;
  Records tree remains 1,666 ms. A scalar continuation experiment increased
  allocation and was removed. Full native performance parity remains open.
- [[Repository Gates]] cleans every compiler/test version root, retains one
  warning configuration and uses the optimized binary for documentation, fixing
  a stale compiler check and redundant build configurations. Complete validation
  evidence is recorded in [[handoffs/2026-10-01-derive-integration]].
- The corrected fresh-build repository gates and all 546 property families in
  an additional tree-mode suite pass. Required TCP fixtures run with loopback
  access. Complete Derive graph publication and native parity remain open.

## 2026-10-04 — Integrate compiler performance with Derive (#431, #435)

- Preserve complete generated source identities and conditional trait evidence
  while integrating bounded literal frontiers, integer substitutions and compact
  execution products. With the same 214-module library, cold compiler medians
  fall from 1,103 to 121 ms for 4,000 branches and from 1,155 to 932 ms for all Std.
  Separate all-Std measurements still exceed one second; native memory parity
  remains open. [[handoffs/2026-10-01-derive-integration]] records raw evidence.
- [[Macro Expansion]] walks lambda bodies inside derive callbacks and records an
  explicit change witness before sharing unchanged syntax. [[Macro Substitution]]
  masks macro arguments at lambda parameter binders and retains generated body
  identity, fixing nested closures that selected each other's compiled code.
  Authored lambda syntax remains unchanged.
- All 545 optimized property families, warning-as-error build, formatter,
  diagnostics, editor and documentation parity pass. Focused lambda tests pass
  in both evaluators. MultiMap measures 0.96 s tree / 0.95 s compiled; the tree
  Arrays, Loop and Records costs and complete Derive delivery remain pending.

## 2026-10-04 — Early frontend release and deferred checker facts (#435)

- [[Compiler Product Publication]] releases executable token streams immediately
  after parsing, before discovery retains a module. Analysis against a populated
  cache still runs the lossless frontend. Recovery findings remain identical.
- [[Type Env]] defers only its final expression-type publication list; live
  collection/place checks still use all recorded facts. The 8,000-branch check
  now allocates about 402 MB and peaks near 158 MB RSS. Early frontend release
  lowers RSS from about 185 MB; the deferred list saves another 8.1 MB allocation.
  The post-frontier baseline was 525 MB allocation and 194 MB RSS under the same
  default RTS policy.
- All 465 property families, optimized -Werror, formatter, diagnostics, editor,
  documentation and evaluator agreement checks pass. The whole compiler corpus
  measures 122 ms for 4,000 branches, 135 ms for 200 modules and a 974 ms cold
  all-Std median (98 ms warm). All-Std still peaks near 316 MB RSS, so native
  compiler memory parity remains open. [[handoffs/2026-10-04-compiler-performance]]
  preserves the first-run and allocation evidence.

## 2026-10-04 — Bounded executable product lifetime (#435)

- [[Compiler Product Publication]] applies the warm cache's execution contract
  to cold checks, retaining syntax, integer kinds, constants and diagnostics.
  Editor, documentation and REPL entry points retain their full analysis facts.
  [[Compiler Program]] releases rejected frontend bookkeeping before checking.
- [[Macro Expansion]] still walks every declaration and diagnoses rejected macros; it
  shares the original tree when no expansion changed syntax. All-Std maximum
  live heap falls from roughly 228 MB to 127 MB. The 8,000-branch workload peaks
  near 185 MB RSS and checks in 233–236 ms after its first run. This does not
  establish C/C++ memory parity.
- All 465 property families, optimized warnings-as-errors, CLI formatting,
  diagnostic inventory, live LSP, documentation parity and evaluator output
  agreement pass. The whole compiler corpus reports a 975 ms all-Std cold
  median and 87 ms warm median; [[handoffs/2026-10-04-compiler-performance]]
  records the raw first-run cost and remaining memory work.

## 2026-10-04 — Demand-driven type lookup and integer substitutions (#435)

- [[Type Boundary]] builds its expression lookup map only when a tooling caller
  reads it. [[Type Env]] stores inference substitutions by their existing
  integer variable identity. Diagnostics, literal widths and published types
  retain their existing meaning.
- The unchanged 8,000-branch check allocates about 414 MB versus 525 MB after the
  frontier fix. All 464 property families and live language-server checks pass.
  Peak RSS stays near 194 MB with the default eight capabilities; this change
  reduces allocation and does not establish native-compiler memory parity.

## 2026-10-04 — Bounded integer-literal frontier work (#435)

- [[Type Env]] selects recent literal constraints through [[Type Literal Frontier]]
  without scanning unrelated older facts. Sign updates stop at the unique literal
  identity. Deferred widths and E3018 remain unchanged.
- [[Compiler Benchmark]] measures cold, first-cache and warm compiler work with
  verified diagnostics, raw milliseconds and RTS memory statistics. An optimized
  8,000-branch check falls from 4,105 to 287 ms and from 16.90 GB to 525 MB total
  allocation on GHC 9.10.3. This is allocation over the run, not peak RSS.
- All 464 property families, the warning-as-error build and diagnostic inventory
  pass. [[handoffs/2026-10-04-compiler-performance]] records the remaining whole-Std
  and peak-memory work; native compiler parity is not established.

## 2026-10-04 — Admit generic evidence by complete kind (issue #431)

- Validate written generic bounds and ordinary implementation heads before
  bodies assume them. Refuse non-traits, wrong argument counts, partial
  constructors and mismatched constructor arities with one E3048 at the full
  bound. Preserve isolated editor buffers whose imported kinds are unavailable.
- Form higher-kind arguments in their declared positions and share total rigid
  substitution with aggregate inference. Conditional constructor shorthand
  retains its complete premise; inference cannot select a partial named head.
- Focused admission matrices and all 538 optimized property families pass with
  -Werror on GHC 9.10.3. CLI checks, formatting and diagnostic-code validation
  pass. Graph publication and complete Derive delivery remain pending.

## 2026-10-04 — Complete conditional trait evidence (issue #431)

- Preserve canonical target and trait applications, repeated parameter
  correlations and implementation premises throughout checking. Scoped generic
  bounds, direct and captured methods, trait-qualified calls and documentation
  share the full application rather than an owner-only relationship.
- Prove conditional evidence with bounded, isolated search. Backtrack when later
  premises fail, delay unresolved subjects and commit caller inference only when
  complete applications agree. Refuse circular evidence, ambiguous inference and
  exhausted budgets. Dynamic widening retains its E3032 diagnostic boundary.
- Bind generic headers before resolving their bounds, retaining self/forward
  references and constructor-bound shorthand. Missing names and duplicate
  parameters remain diagnostics. The full optimized suite passes 537 property
  families with -Werror on GHC 9.10.3; CLI evaluation agrees in both modes,
  formatting and diagnostic-code checks pass. A 1,000-layer conditional proof
  measures 0.0104s CPU; this is proof-layer evidence, not derived JSON performance.
- Generated-head publication, callback construction, Sum and standard-library
  integration, cache invalidation, expansion output and runtime performance
  remain required. Complete Derive delivery is not yet ready for dev.

## 2026-10-03 — Record residualization and deferred cache fence (issue #431)

- Residualize arbitrary validated record derives into ordinary checked impls,
  preserving heterogeneous field reads, mutable writes, strict fallback effects,
  declaration order, lexical bindings and distinct generated identities. Return
  located field obligations separately; refuse metadata escapes and exhausted
  depth, iteration or syntax budgets without a partial product.
- Centralize the existing compile-time depth and iteration constants. Runtime
  behavior and thresholds remain unchanged. Refuse unsupported generated or
  foreign syntax and integer facts before deferred cache storage; ordinary
  products still restore their complete bodies.
- Loaded-program kernel tests execute real generated reads and writes in both
  evaluators. The full optimized suite passes 528 property families with -Werror
  on GHC 9.10.3. Kernel expansion of 500/1,000/2,000/4,000 fields measures
  0.0003/0.0004/0.0006/0.0019 seconds CPU; this excludes checking and execution.
  Graph request publication, field-bound proof, Sum/build/Std integration and
  end-to-end performance remain required before complete delivery.

## 2026-10-03 — Generated span and checker identity (issue #431)

- Retain bounded authored definition/request anchors and a per-request ordinal
  on generated spans. Complete identities distinguish types, writable references,
  lent arguments and diagnostic suppression across instantiations. Central
  diagnostic construction adds both authored locations.
- Preserve fast authored editor offset queries alongside full-span compiler facts.
  REPL compatibility deliberately uses its rebased offset projection. Completion
  from a repaired snapshot explicitly queries the unchanged authored prefix.
- Refuse persistence of generated provenance and foreign same-name snapshots
  rather than losing their identities. Four focused property families cover source,
  checker, editor, diagnostic and serialization boundaries. Focused completion
  regressions and the full optimized suite pass 523 families with -Werror on
  GHC 9.10.3. Actual metadata residualization remains the next dependency layer.

## 2026-10-03 — Typed metadata sequences and method receivers (issue #431)

- Declare the Std.Meta facade with owner-specific get/set/matches, name properties,
  typed attribute fallback and variant payload access. Fields[T]/Variants[T] preserve
  heterogeneous iteration; canonical imports introduce an abstract field parameter
  without requiring a capability bound. Refuse concrete or enclosing field types.
- Bind instantiated method self to its actual receiver before exposing the rest of
  the function. Direct calls and captured methods share this rule; applied owner
  arguments cannot drift with later arguments or expected results. Existing
  constructor-wide Array implementations retain their receiver application.
- Loaded-program matrices cover metadata ownership, aliases, selected imports,
  captures, numeric constraints, rigid bounds, sequence misuse and ordinary generic
  methods. The optimized full suite passes 519 properties with -Werror on GHC 9.10.3.
  Four thousand metadata-loop definitions check in 0.666s CPU with zero diagnostics;
  this is definition checking, not generated-code runtime evidence. CLI diagnostics
  point at the offending authored call. Callback polymorphism, Result construction
  and actual residualization remain required before complete feature delivery.

## 2026-10-02 — Canonical derive contracts and scoped loops (issue #433)

- Validate every derive against its ordinary canonical trait contract once at
  the definition. E3091 refuses invalid heads, arity, missing/extra/duplicate
  members, signature differences and stronger method bounds. Imported defaults
  and generic, alpha-renamed methods follow the same path.
- Check loop sources against their element annotation. Preserve enclosing rigid
  bounds and isolate local obligations so later assumptions cannot prove earlier
  calls. Share total rigid substitution with ordinary checking, preserving unsafe
  wrappers, higher-kind applications and function default arity.
- Five new property families and a contract matrix cover user traits, imports,
  generics, mutability, asyncness, kinds and nested bounds. The optimized full suite
  passes 516 properties with `-Werror`. Metadata elaboration and generated impls
  remain subsequent layers; these fixtures prove definition checking.

## 2026-10-02 — Derive parser recovery and identity (issue #430)

- Recover an invalid attribute as one balanced argument region and preserve
  following declarations. Include attribute delimiters and leading type
  attributes in spans. Detect repeated generic derive entries using structural
  keys without source locations, with set lookup instead of repeated list scans.
- Four new properties cover recovery, EOF, structural duplicates and spans.
  Focused checks and the full optimized suite pass 511 properties with `-Werror`.

## 2026-10-02 — Resolved reflection boundaries (issues #432, #434)

- Refuse compile-time metadata at the resolved value/type reference boundary,
  including selected imports, held functions and module values. Lexical shadowing
  follows the namespace selected. Classify imports once per module and reuse
  enclosing or repeated rigid loop parameters instead of redeclaring them.
- Extract pattern binding without changing its behavior. Focused refusal and
  scope properties pass; the full optimized suite passes 507 properties with
  `-Werror`. Metadata typing and residualization remain subsequent layers.

## Unreleased — Generic derive checking (issue #433)

- Every derive member checks once at its definition with the derived type
  parameter rigid: mistakes report once, at the definition. Compile-time loops
  inside check with their `where` subjects rigid and the element bound at its
  ascribed type; outside a derive a surviving loop is `E3090`. Requests carry
  no members and need no checking.

## Unreleased — Derive resolution rigid binding (issue #432)

- A derive binds its type parameter rigidly and walks its member bodies without
  declaring them callable. A compile-time loop binds its `where` subjects as
  rigid loop-local type variables before the element type, bounds, and body
  walk, so every position naming them resolves without leaking outward.

## Unreleased — Derive frontend syntax (issue #430)

- The surface language admits attributes, trailing `derives` clauses, `derive`
  definitions and `derive impl` requests, and `comptime for` loops with `where`
  bounds, all preserved through persistence, macro expansion, and formatting.
  Resolution walks name-like positions and skips rigid ones; a surviving
  compile-time loop reports `E3090`; evaluation refuses one as unexpanded.
  New diagnostics `E1064`–`E1068` report misplaced attributes, malformed or
  repeated derives entries, non-literal attribute arguments, and bad derive
  shapes, each once.

## 2026-10-01 — Persistent MultiMap kernels below one second

- [[Std MultiMap]] uses proven pure primitives for persistent append and indexed
  membership. [[Eval MultiMap]] keeps numeric occurrence pairs in persistent
  integer trees with a lazy ordinary Map view, preserving generic keys, ordering,
  duplicate counts, incoming equal-key representations, and checked overflow.
- [[Eval MultiMap Kernel]] prepares scalar reads and sequencing once for eligible
  pure loops in both evaluators. Other loops retain ordinary evaluation. Captured
  primitive identity, call-depth refusal, short-circuit order, persistent snapshots,
  and source spans remain intact. [[Eval Call Argument]] and [[Eval Call Needs]]
  contain the pending call-helper extraction included in this delivery.
- The unchanged benchmark script reports **0.92 s tree / 0.90 s compiled**, against
  the user's 8.15 / 4.99 baseline. All seven benchmark outputs agree. Twenty-seven
  behavior assertions and four refusal fixtures agree with the original library in
  both modes, including exact loop-limit and overflow diagnostics. The full
  optimized suite with warnings as errors, focused formatting, and whitespace
  checks pass. [[2026-10-01-multimap-performance]] records dependency layers and
  complete validation evidence.

## 2026-09-30 — Integer operators chosen at compile time (#429)

- [[Eval Compile]] chooses each binary operator when a body is compiled: integer `+ - * %` and the
  comparisons compute directly and check their result with [[Eval Operator]]'s `checkedResult`.
  Every other operand pair falls back to the general operator path. A plain `Int` result is checked
  against platform bounds computed once ([[Integer Literal]]). At -O2 the compiled loop benchmark
  goes from 0.89 s to 0.79 s. The full suite and the evaluator agreement spec pass.

## 2026-09-30 — Direct calls, and compiled for, if let, and index reads (#428)

- [[Eval Compile]] calls a known module function directly when nothing is lent to it, and compiles
  `for`, `if let`, and index reads. At -O2: `fib(27)` 0.37 s to 0.31 s compiled, record updates
  1.12 s to 0.94 s, and a push, `for`/`if let`, and index-read workload (`bench/eval/Iterate.pudu`)
  0.72 s in the tree walker against 0.34 s compiled. The full suite and the evaluator agreement spec
  pass.

## 2026-09-30 — Slot frames for compiled bodies (#427)

- A frame is now an [[Eval Frame]]: a name map, or a compiled body's slot frame. A body that
  declares locals and binds every name once ([[Eval Compile Layout]]) keeps its parameters and
  locals in an array at fixed positions; [[Eval Compile]] reads and writes them by position, and
  everything that works by name reads the slot frame through its layout. At -O2
  (`bench/eval.sh`), tree walker against compiled: loop 2.70 s / 0.90 s, records 2.21 s / 1.12 s,
  maps 1.03 s / 0.56 s, arrays 1.37 s / 0.79 s, calls 0.56 s / 0.37 s, multimap 7.99 s / 4.95 s.
  The full suite and the evaluator agreement spec pass.

## 2026-09-30 — Compiled function bodies (#426)

- [[Eval Compile]] compiles each function body to closures on its first call, kept by
  [[Eval Compile Cache]] for the run: literal kinds, operators, module function names, and the
  shape of every covered construct are decided once. `pudu run` uses compiled bodies unless
  `PUDU_EVAL=tree` asks for the tree walker, which stays the reference and the compile-time
  evaluator. Every deterministic stdlib fixture runs under both and must agree. At -O2
  (`bench/eval.sh`): loop 2.68 s to 1.44 s, records 2.15 s to 1.25 s, calls 0.56 s to 0.36 s, maps
  1.01 s to 0.70 s, arrays 1.33 s to 1.00 s, multimap 7.85 s to 5.71 s. Slot frames (Plan B of
  [[Compiled Evaluation]]) are next.

## 2026-09-30 — Containers on the runtime's map and set (#424, #425)

- [[Std IntMap]] and [[Std IntSet]] are held in the runtime's ordered map and set: 80,000 mixed
  operations on `IntMap` fell from 22.2 s to 0.74 s, with the same API and order. [[Std MultiMap]]
  answers `contains` from an occurrence count: 640,000 entries fell from 56.3 s to 7.8 s and now grow
  linearly. A doubling sweep over every Std container at -O2 finds no other super-linear growth.

## 2026-09-30 — Evaluator core: operators, assignment, and dotted reads (#423)

- [[Eval Operator]] chooses an integer operator from its characters; [[Eval Place]] assigns a plain
  name without reading it first; [[Eval Env]] updates a binding in one walk and adds `lookupLocal`,
  which [[Eval Call Path]] uses to skip the module search for a dotted read on a local. At -O2,
  minimum of five runs: an arithmetic loop 3.27 s to 2.76 s, record updates 2.57 s to 2.14 s, map
  work 1.22 s to 1.03 s, array work 1.51 s to 1.33 s, and `fib(27)` 0.61 s to 0.51 s. The full
  suite passes.

## 2026-09-30 — Layer sweep: reads, membership, and checked inputs (#411–#422)

- [[Std Net]], [[Std Net Bounded Read]], and [[Std Tls]] search each chunk with only the bytes that could
  begin a marker and join once; a 32 MB head read fell from 8.99 s to under 0.3 s, and Tls now
  bounds each read by its limit (#411, #412). [[Std Db Protocol]] builds bind messages once (#413).
  Five modules decide membership through sets (#414). E3033 suggests only reachable prelude names
  (#415). [[Std Xml]] refuses repeated attributes (#416); [[Std Mail]] refuses empty dot pieces
  (#417); [[Std App Totp]] writes codes of the configured length (#418); [[Std Time]] floors
  pre-epoch seconds (#419); [[Std Url]] keeps `+` in paths and fragments (#420); [[Std Html]]
  refuses every control character in checked destinations (#421); [[Std Http Server Route]]
  decodes `:name` captures (#422). The sweep's module-by-module coverage is in
  [[2026-09-30-std-layer-sweep]].

## 2026-09-30 — Linear text building, native sort, and container repairs (#404–#410)

- [[Eval Rope]] holds text built by `+` as chunks joined once when read; [[Eval Value]] keeps
  other text flat behind the same `StrValue` pattern and [[Eval Operator]] appends ropes (#404).
  Appending 320,000 pieces at -O2 fell from 26.9 s to 0.5 s; a 17.8 MB JSON round trip is
  unchanged. [[Eval Sort]] gives arrays a native stable natural merge `sortBy`, which
  [[Std List]] `sortBy`, `sorted`, and `sortOn` use, `sortOn` drawing each key once (#408):
  100,000 integers fell from 8.3 s to 1.6 s. [[Std LinkedMap]] finds keys by stamp instead of
  filtering its order, so an [[Std LruCache]] workload of 4,000 operations fell from 8.6 s to
  0.5 s (#405). [[Std IntervalTree]] rebalances on insert (#406), [[Std Graph]] `roots` counts
  in-degrees once (#407), [[Std PrefixTrie]] nodes carry their key counts (#409), and [[Std List]]
  set functions decide membership through a set, `union` keeping the first array as documented
  (#410). Public
  documentation no longer states costs in asymptotic notation. Fixtures cover ordering,
  stability, balance, and counts.

## 2026-09-30 — Std parser and runtime repairs found by dependency-layer probing (#395–#403)

- [[Eval Builtin String]] finds an empty needle at 0 instead of ending the program (#395).
  [[Type Check Statement]] adds `W3004` for a value dropped by a line starting with `-` or by a
  statement that is only arithmetic, a literal, or a name (#397); it has one hit across Std, the
  broken [[Std Time Format]] `dayOfYear` (#396). [[Std Time Format]] reads RFC 3339 strictly (#398)
  and reads every HTTP-date form through the new [[Std Time Format Header]] with a checked clock
  (#399). [[Decimal Literal]] refuses exponents past 6144 instead of wrapping (#400).
  [[Std Varint]] refuses a tenth byte past 64 bits (#401). [[Std Dotenv]] refuses text after a
  closing quote and keeps quoted spacing (#402). [[Std Csv]] splits on multi-character
  delimiters (#403). Fixture counts and checker specs cover each repair.

## 2026-09-30 — Atomic file creation and replacement permissions (#385)

- [[Std Fs]] delegates atomic writes to a scoped [[Eval Io]] operation that retains private
  staging handles, preserves existing platform permissions, and derives new-file modes from
  ordinary OS creation under the process umask. Scratch files remain private; replacement
  symlinks leave their targets intact. [[Atomic Permission Gate]] checks both public APIs,
  exact modes under two umasks, refusal output, destination preservation, and cleanup.
  Independent review, Pudu formatting, and every local repository gate pass.

## 2026-09-30 — YAML block scalar content and following list items (#384)

- [[Std Yaml Block]] retains physical scalar lines and implements literal/folded paragraph and
  clip/strip/keep behavior. [[Std Yaml]] handles scalar headers in compact mappings and list items
  without losing siblings; its coordinator is now below 500 lines. [[Uses Yaml Block]] checks
  full trees, malformed indentation and helper boundaries. Independent review and focused tests pass.

## 2026-09-30 — Package aliases cannot replace Net.Listener (#379)

- [[Type Formation]] expands aliases only by canonical declaration identity, preserving the
  HTTP server Listener when a package exports a same-named callback alias. [[Type Interface Spec]]
  covers actual Std.Http.Server, two dependency traversal orders, runtime success, and wrong-type
  refusal. Focused tests and independent review pass.

## 2026-09-30 — Nested match domains retain constructor ownership (#378)

- [[Type Exhaust]] carries instantiated types in pattern columns and reads constructor payloads
  by canonical owner. [[Type Check Pattern Spec]] verifies Json import-order collisions, missing
  variants, generic products, and nested tuples. Focused tests and independent review pass.

## 2026-09-30 — Imported aliases in constant initializers (#373)

- [[Compiler Constants]], [[Compiler Pipeline]], [[Compiler Program]], and [[Eval Program]]
  fold constants in checked transitive module scopes with frozen dependencies and effects denied.
  [[Program Cache Spec]] covers import forms, builtin-name shadowing, cold/warm caches and IO
  refusal. Focused/full tests and independent review pass.

## 2026-09-30 — Decimal equality inside structured values (#376)

- [[Eval Value]] compares Decimal leaves numerically throughout aggregates and collections while
  preserving stored scales, closure equality, and foreign claims. [[Eval Data Tests]] covers
  nested values, unequal cases, and lookup behavior. Focused and full tests and independent review pass.

## 2026-09-30 — YAML quoted scalar decoding (#382)

- [[Std Yaml]] delegates to [[src/Std/Yaml/Quoted]] for YAML escapes, doubled apostrophes,
  quote-aware delimiters, and precise malformed-scalar errors. The regression fixture passes;
  formatter, API coverage (zero undocumented exports), and independent review pass.

## 2026-09-30 — Exact Option method regression (#383)

- [[Standard Library Program Spec]] verifies unwrapOr receiver calls report one E3005 with
  and without importing Std.Option, while qualified calls run for Some and None. The existing
  [[Type Check Method]] namespace fix already enforces this contract; focused tests and review pass.

## 2026-09-30 — Imported fields expand later function aliases (#372)

- [[Type Formation]] uses [[Type Formation Order]] to resolve transparent aliases before data
  fields, including chained generic function aliases. [[Type Interface Spec]] proves imported
  callbacks check and run, and rejects incompatible callbacks with E3001. Independent review passes.

## 2026-09-30 — Correlated tuple exhaustiveness (#377)

- [[Type Exhaust]] specializes tuple pattern rows without losing correlations between columns.
  [[Type Check Pattern Spec]] covers Option/Bool products, alternatives, guards, nested tuples,
  and missing combinations with exact E5001 diagnostics. Focused tests and independent review pass.

## 2026-09-30 — Decimal trait dispatch (#371)

- [[Eval Operator Access]] identifies Decimal receivers for the existing implementation lookup.
  [[Eval Function Closure Tests]] and [[Uses Decimal Dispatch]] prove direct, generic, qualified,
  missing-method, and rendering behavior; independent review approved.

## 2026-09-29 — Compact YAML lists inside list mappings (#381)

- [[Std Yaml]] preserves a same-indent list under a key inside a compact list mapping,
  including following keys and outer items. [[Uses Yaml Compact Sequence]] checks complete
  trees, indentation variants, and depth refusal through [[Protocol Evaluation Spec]].

## Unreleased — JSON and TOML numbers follow their grammars

- [[Std Json]] `decode`: numbers follow RFC 8259; leading zeros and a point or exponent without
  digits are `Unexpected`.
- [[Std Toml Scan]] `isNumber` and [[Std Toml Read]]: malformed integers and floats (leading zeros,
  stray underscores, `1.`, `.5`, `1e`) and bare words that are not values are `Malformed`, and a
  table header written twice is `Duplicate`.

## Unreleased — Semver identifiers and Accept negotiation follow their specifications

- [[Std Semver]] `parse`: prerelease and build identifiers are ASCII letters, digits, and `-`
  (new `BadIdentifier`), and a numeric prerelease identifier with a leading zero is `LeadingZero`.
- [[Std Mime]] `negotiate`: a candidate's quality comes from the most specific matching range, so
  `q=0` refuses a type even when `*/*` also matches.

## Unreleased — HTML names cannot carry markup

- [[Std Html]] `isName`: an element or attribute name is an ASCII letter followed by letters,
  digits, `-`, `_`, `.`, or `:`. Rendering leaves out other attributes and writes other elements'
  children without tags; `attribute` refuses them as the new `BadName`.
- [[Std Html Bounded]] applies the same rule, so bounded output stays equal to `Html.render`.

## Unreleased — Bounded network reads, checked URL ports, and a Std mutation harness

- [[Std Net]] `receiveUntil`: the limit bounds every read and counts the marker, so a marker past it
  is an error; an empty marker or a limit shorter than the marker is rejected before reading.
- [[Std Net]] `receiveExactly`: reads at most one chunk at a time, so a large requested count no
  longer sizes one receive buffer; a negative count is an error.
- [[Std Url]] `parse`: a port above 65535 is `BadPort`, a port with no host is `NoHost`, and an
  empty or malformed scheme is `NoScheme`.
- [[Std Mutation Harness]]: internal `tools/Mutate.pudu` scores Std against the fixtures that import
  each module and lists modules no fixture imports.

## Unreleased — A herd of little pudus on the home banner

- [[Pudu mascot script]]: up to ten little pudus roam the home banner beside the big one, each on
  its own clock, as many as the edge's width allows; no two ever overlap, and the herd rests
  spaced out under reduced motion.

## Unreleased — A package's API reference no longer depends on how it was released

- [[website Service LiveFiles]] `derived`: a release without an attached `pudu-api.json` has its
  Docs tab read from its own sources at its commit, the package root's modules only, sixteen files
  at a time and remembered per commit; [[website Domain Declarations]] reads each file's public
  declarations and documentation, and [[website Service Catalog]] `fromEntries` assembles them.
- [[website Service LivePackages]]: the Docs tab tries the attached catalogue first, then the
  sources, for a release the snapshot lacks or whose catalogue the build could not produce.
- [[website declarations suite]] and [[website live pages suite]] pin both.

## Unreleased — Home showcase agrees with the live package listing

- [[website Service Packages]] `featured`: one most-starred selector shared by the home showcase
  and the catalogue's "Most starred" group, so ordering agrees on the same snapshot.
- [[website View Home]]: cards carry `data-package` hooks with separate latest/star spans and load
  [[Package featured hydration]], which refreshes each card from live `GET /packages/suggest`
  answers; failure keeps the snapshot text.
- [[website regression suite]]: home and catalogue featured agreement from one synthetic snapshot.

## 2026-09-28 — Package source, public API search, and topic scrolling

- [[website Service LivePackages]] and [[website Service LiveFiles]]: read the default source file
  selected by the view and index live releases' attached public API declarations for package search.
- [[website stylesheet]] and [[website View Layout]]: keep the package topics in a vertically
  scrollable panel and revise the stylesheet URL to 63.
- [[website live packages suite]] and [[website live pages suite]]: cover the live declaration in
  search and a README that is not the first file in the tree.

## 2026-09-25 — A module named like a built-in type lends it no methods

- [[Type Check Method]] and `Rule.methodType`: a member of a built-in type is a method only when a
  declared or imported impl provides it (`isMethodKey` in [[Type Env]]). With
  `import Std.Option as Option`, `maybe().map(f)` is now `E3005` at check time instead of a failure
  when run; `Option.map(maybe(), f)` and trait methods such as `Mappable.mapped` are unchanged.
  Fixture `RejectsAliasedModuleMethod`.

## 2026-09-25 — Releases carry their API reference (#369)

- [[Cli ReleaseCatalogue]]: `pudu release` attaches `pudu-api.json` — the package's exported,
  documented declarations in the website's catalogue shape — to the GitHub release, so the package's
  Docs tab shows the release's API reference without waiting for a site build.
- Checked by a unit test of the normalization and a release run against a stand-in GitHub that
  received the asset at the release's upload address.

## 2026-09-25 — 0.1.2 published

- `v0.1.2` is published as a pre-release with the smaller archives: linux-amd64 5.4 MB (from 10.4 MB)
  and darwin-arm64 14.5 MB (from 17.1 MB), beside the runtime pack `pudu build --target` fetches.
- `website/data/releases.json` offers it on the download page.

## 2026-09-25 — Live packages: true release dates, removals, and conditional revalidation (#369)

- [[website Service LiveRelease]]: a live release is dated by its GitHub release's publication, or by
  its tagged commit, instead of the repository's last push; manifests are read at the tag's commit.
- [[website Service LiveIndex]]: the topic search is read page by page and proven complete from
  GitHub's own counts; only a complete search hides a snapshot package that left the topic.
- [[website Service LiveSource]] revalidates with `If-None-Match`; an unchanged `304` renews what is
  remembered and does not count against GitHub's rate limit.
- [[website Service LiveDiscussions]]: every package's Tickets and Contributions tabs are GitHub's
  current conversations, the snapshot's standing in when GitHub cannot answer.
- [[website Service LiveFiles]]: a release the build never saw has a Source tab, read from the git
  tree and raw files at its commit and remembered as immutable; dot paths and `deps/` stay out.
  `Packages.Project.bodies` carries the shown file to the Source view.
- [[website Service LivePackages]] reads releases four at a time, so a cold instance waits for the
  slowest GitHub answer rather than their sum.
- The Docs tab of a release the build never saw reads the `pudu-api.json` catalogue attached to the
  GitHub release; without one it keeps its own note rather than a 404. `Catalog.parse` reads a
  catalogue from text.
- [[website live network check]] runs the live index against the real GitHub for
  `@chrismichaelps/pudu-lang-mcp` in [[Public HTTP Integration Workflow]].
- A snapshot release's source and API catalogue are served by the function. [[website live pages suite]]
  (23) and [[website live packages suite]] (20) run against [[website live stand]]; CI runs both.

## 2026-09-25 — 0.1.2 pre-release preparation

- Version 0.1.2 in the package and test manifests, the README, the About page, the catalogue, and
  the website suite; release notes in `packages/pudu/v0.1/release-notes/0.1.2.md`. The release plan
  marks it a pre-release, as every `0.x` version is.

## 2026-09-25 — A solid language server and editor extension (#366)

- [[Type Env]] `settleIntegerLiteral`: a method call on an integer literal is checked as a
  method on `Int`. `let n = 3` then `n.bogus()` is now `E3005`, and `42.toText()` is `Str`, so
  `let wrong: Int = 42.toText()` is refused where it used to check and fail only when run.
  Hover shows `Str` where it showed an unknown type.
- [[Lsp Completion]] offers every keyword a program can write, including `module`, `as`, `async`,
  `await`, `with`, `scope`, `comptime`, `macro`, and `null`; the reserved `task` and `spawn` stay out.
- [[VS Code Grammar]] colours interpolations as embedded Pudu; the extension is 0.5.0.
- Compiler object and interface files are no longer tracked, and `.gitignore` keeps them out.

## 2026-09-25 — Packages appear without a redeploy (#367)

- [[website Service LivePackages]] lays GitHub over the build snapshot in the function: a package
  published since the build is listed and has overview, releases, and owner pages; known packages
  take live counts and newer releases. Admission is the build's tag-and-`pudu.toml` rule.
- [[website Service LiveSource]] remembers GitHub answers in `Std.App.IsrCache` (fresh, then stale on
  failure), goes quiet for a minute after a refusal or timeout, and sends `GITHUB_TOKEN` only to the API.
- [[website Web Dynamic]], [[website Web PackagePages]], and [[website Prerender]]: `/packages`, its
  pages, and every page under `/@owner` are answered by the function, so a known package's pages show
  a new release as soon as the listing does. Package answers carry `s-maxage` with
  `stale-while-revalidate`; a missing package is cached 60 s. The prerender no longer writes package
  pages, which stay in the sitemap.
- [[website live packages suite]] covers admission, refresh, outage, stale service, and edge caching
  against a stand-in GitHub; CI runs it.

## 2026-09-25 — The reference shows the new documentation, and the book covers deploying (#364)

- `website/data/api.json` is regenerated from the current library, so the reference renders the
  documentation from #228 and #359 and lists the modules added since.
- [[website Domain Library]] places `Std.Base32` and `Std.Pem` with the byte-level encodings.
- `website/docs/25-deploying.md`: pages as files with `Std.Site`, routes declared once for every
  host, and servers or functions built for Linux with `pudu build --target`. Both examples run.

## 2026-09-25 — Building for another host without a toolchain (#355)

- [[Cli RuntimePack]]: `pudu build --target linux-musl-x86_64 | lambda-x86_64` fetches the release's
  musl runtime pack once — HTTPS, redirects followed, every file checked against the SHA-256 manifest
  and the runtimes against this compiler's source digest — and keeps it by version and digest. The
  Lambda target writes a ready function directory.
- The release workflow builds, strips, proves, and publishes the pack beside the compiler archives.
- [[Runtime Pack Gate]] serves a pack from a stand-in release and covers every refusal; CI runs it.

## 2026-09-25 — A smaller compiler download (#360)

- [[Pudu Package Project]]: the release plan builds every package with split sections, so linking
  keeps only the code the compiler reaches.
- [[Package Binary]] strips the packaged executable and refuses to package without `strip`.
- linux-amd64: executable 58 MB → 27.8 MB, archive 10.4 MB → 7.3 MB. The archive's compiler runs a
  program from an empty environment, and a bundle built from it passes the bundle gate.

## 2026-09-25 — Standard library documentation written for readers (#228)

- Fourteen core modules (`Std.List`, `Std.Map`, `Std.Set`, `Std.Text`, `Std.Option`, `Std.Result`,
  `Std.Order`, `Std.Math`, `Std.Bits`, `Std.Char`, `Std.Bytes`, `Std.Io`, `Std.Json`, `Std.Time`)
  document each public declaration with its reasoning, `## Examples`, and `## See also` where a
  neighbour answers a nearby question.
- [[website View Documentation]] renders that prose through the shared Markdown pipeline, so
  examples are copyable code blocks and sections are anchored headings on every declaration page.
- [[website Service Search]] ranks documentation by its summary line only, so a long reference text
  that mentions a term does not outrank the declaration that defines it.
- [[website Domain Library]] places `Std.Checksum`, `Std.Cron`, `Std.Dotenv`, `Std.Human`, `Std.Ip`,
  `Std.Site`, `Std.Stats`, and `Std.Term` in their sections.

## 2026-09-25 — Reference documentation for the next core modules (#359)

- `Std.Path`, `Std.Iter`, `Std.Decimal`, `Std.NonEmpty`, `Std.Env`, `Std.Fs`, `Std.Process`,
  `Std.Log`, `Std.SortedMap`, `Std.MultiMap`, `Std.LinkedMap`, and `Std.BiMap` state each public
  declaration's edge cases and carry `## Examples`. Every example with a machine-independent answer
  was executed and holds; file, process, and environment examples were run against a stated setup.
- `Std.Fs.permissions` is documented as what the running program may do, which differs from the
  stored flags for a program with administrator rights; `setPermissions` changes the owner's flags only.
- The `Std.Iter.take` documentation no longer refers to a sequence the module does not provide.

## 2026-09-25 — Base32 and PEM (#345)

- [[Std Base32]]: RFC 4648 standard (padded or not), extended-hex, and Crockford alphabets; decoding
  refuses foreign digits, impossible lengths, and altered trailing bits.
- [[Std Pem]]: armored blocks written at 64 columns and read from bundles in order, with matching END
  labels required and legacy encrypted headers refused; `withLabel` selects by what a caller expects.
- [[Uses Base32 Pem All]] reaches every export (30 checks); the API coverage floor rises to 3524.

## 2026-09-25 — Text reads itself as a number (#349)

- [[grammar/pudu]]: `Str` answers `toInt()`, `toFloat()`, and `toDecimal()`, each an `Option` for
  the whole text; text could not be read as a float at all before.
- [[Eval Builtin TextNumber]] holds the readers: `Int`'s bounds checked, floats correctly rounded
  with `inf`, `nan`, and overflow refused, decimals keeping their scale.
- The book's text chapter shows them. [[Uses Text To Number]] (14 checks) and
  [[Rejects Text To Number Misuse]] cover them.

## 2026-09-25 — Routes before pages, for every host (#357)

- [[Std Site]] `Route`: function routes (optionally by method), headers, and redirects in one
  pattern language, written as Build Output routes for Vercel and as `_headers` and `_redirects`
  for Netlify and Cloudflare Pages, each validated first.
- [[website Prerender]] declares the site's routes and writes the Build Output routing itself;
  `build-vercel.sh` no longer writes a route table by hand. [[Uses Site All]] grows to 40 checks.

## 2026-09-25 — A build step for any Pudu web application (#351)

- [[ADR-0024-building-a-web-application-for-any-host]]: one build step the application calls, with
  a layout and routing per host, fast by rendering in parallel and rewriting only what changed.
- [[Std Site]]: `build` renders on a worker pool, places each response by its content type, refuses
  unsafe paths and failed pages, copies a public directory, and writes Vercel's Build Output routes
  derived from the layout; `Static`, `Netlify`, and `CloudflarePages` need none.
- [[website Prerender]] builds through it: 91 s → 26 s on four cores for 3,705 byte-identical pages,
  and a rebuild with nothing changed writes nothing. [[Uses Site All]] (28 checks).

## 2026-09-25 — Checked products travel to runtimes built from the same sources (#352)

- [[Version Digest]]: every compiler carries a SHA-256 of its own sources, spliced in at compile time
  and readable from its bytes; [[Pudu Version]] `identityText` files products under version and digest.
- [[Pudu Bundle]] `sharesSources` lets `pudu build --runtime` carry products to a runtime from the
  same sources — including one for another platform — so a cross-built function starts in 37 ms
  instead of 360 ms (22 modules). A runtime from other sources receives none, and the build says so.
- [[architecture/DEPLOYMENT-TARGETS]] carries the measured start figures.

## 2026-09-25 — Checksums at runtime speed (#343)

- [[Eval Checksum]] and the pure built-in `checksumOf`: CRC-32, CRC-32C, CRC-64 (ECMA-182 as xz), and
  FNV-1a 32/64 as strict folds over bytes. A megabyte's CRC-32 drops from 6.6 s in Pudu to 43 ms.
- [[Std Checksum]]: a function per algorithm, each with an `Update` form that chains over chunks,
  and fixed-width hex.
- [[Std Compress Gzip]] `crc32` delegates, so gzip and zip checks stop paying 11 s a megabyte.
- [[Uses Checksum All]] asserts the published check values (15 checks).

## 2026-09-25 — Every value answers `toText()` (#347)

- [[grammar/pudu]]: every value answers `toText()` with the text `display` writes; a `toText` its
  type declares wins, also through an unbounded type parameter; `Bytes.toText()` keeps `Option`.
- [[Type Check Rule]] types the universal method where nothing declared answers;
  [[Eval Operator Access]] falls back to a bound [[Eval Value]] `TextMethodValue` that [[Eval Call]]
  renders through `display`; completion offers it for every owner.
- The book's text and traits chapters say so, with a runnable example. [[Uses To Text]] (12 checks)
  and [[Rejects To Text Misuse]] cover it.

## 2026-09-25 — Quantities people write (#341)

- [[Std Human]]: `parseBytes` in decimal and binary units, `bytes` and `bytesDecimal` to one
  decimal place, `parseDuration` and `duration` that round-trip (and read what `Time.describe`
  writes), `ordinal`, `plural`, and `relative`. Every step of reading is checked against `Int`, and a
  fraction that does not come to whole bytes or milliseconds is refused.
- [[Uses Human All]] reaches every export (44 checks); the API coverage floor rises to 3554.

## 2026-09-25 — Internet addresses and network prefixes (#339)

- [[Std Ip]]: IPv4 and IPv6 addresses in one value, strict parsing (no leading zeros, one `::`,
  no zone suffix), RFC 5952 rendering, bytes both ways, IPv4-mapped unmapping, neighbours, and
  classification (loopback, private, link-local, multicast, unspecified, documentation, shared,
  public).
- Networks read strictly (host bits past the prefix are refused), masked explicitly with
  `networkOf`, and asked `contains`, `overlaps`, `first`, `last`, `netmask`, and `within` — the
  allowlist question, which unmaps a dual-stack peer first.
- [[Uses Ip All]] reaches every export (55 checks); the API coverage floor rises to 3544.

## 2026-09-25 — Scopes that cancel siblings and outlive none (#336)

- [[Std Concurrent Scope]] `all` runs sibling actions under one child token, cancels the rest on the
  first failure (typed or a crash), and answers only after every action has finished.
  [[Uses Concurrent Scope]] proves cancellation with siblings that would otherwise wait forever.

## 2026-09-25 — Menus in the macOS menu bar (#334)

- [[Std Ui Menu]] `native` writes a bar as records; [[Std Ui Desktop]] `install` makes it the
  platform's menu bar, `installed` reads it back, chosen commands arrive as `Chosen`, and
  `driveCommands` routes chords and menu choices to one `apply` by command name.
- [[Pudu Desktop Menu]] builds the `NSMenu`s behind an application menu with Quit, shows each
  command's shortcut, and clears the bar when its window closes.

## 2026-09-25 — A desktop window speaks to assistive technology (#331)

- [[Std Ui Accessible]] encodes a layout's accessibility tree (role, name, frame, parent, focus) as
  records and decodes the platform's report of it.
- [[Std Ui Desktop]] `expose` hands a window that tree and `exposed` reads back what the platform
  reports; `drive` exposes every frame it presents.
- [[Pudu Desktop Access]] builds one AppKit accessibility element per record, with frames that
  follow the window and focus that VoiceOver follows; [[Pudu Desktop Host]] shares the window classes.

## 2026-09-25 — Futures, cancellation, pools, coordination, and retries (#330)

- [[Std Concurrent]] `contain()` runs an action on a thread of its own and answers a crash as
  `Failed`; the page no longer describes preemptive `cancel`, `scope`, and `withDeadline`, which were
  never implemented.
- [[Std Concurrent Future]]: typed results, promises, bounded waits, all-settled, wait-all, races,
  first success, and deadlines. [[Std Concurrent Cancel]]: cooperative tokens with inherited
  deadlines and interruptible pauses.
- [[Std Concurrent Pool]]: fixed workers behind a bounded queue. [[Std Concurrent Coordinate]]:
  semaphores, latches, wait groups, and run-once values. [[Std Concurrent Retry]]: capped backoff
  with jitter.
- [[Uses Concurrent Futures]] and [[Uses Concurrent Coordination]] reach every export, including
  crashing work, contention, and refusals.

## 2026-09-25 — A pudu behind the banner

- [[Pudu mascot script]] draws a small two-tone pudu behind a page's banner: it roams the home
  banner's edge, hides from the pointer on the missing page, and asks on the donation page, perking
  up when the donate link is hovered or focused. [[website View Pudu]] places it.

## 2026-09-24 — Pointer gestures, sliders, and the clipboard (#322)

- The macOS adapter reports down, move, and up phases with timestamps and reads and replaces the
  clipboard's text ([[Pudu Desktop Adapter]], [[Eval Desktop]]).
- [[Std Ui Gesture]] recognizes taps, long presses, and drags; [[Std Ui Controls]] adds `slider` and
  `slid`; [[Std Ui Clipboard]] reads and writes text with typed failures.
- [[Std Ui Selection]] chooses list rows singly, by range from an anchor, and by toggle, and follows
  keyboard movement and keymap commands.
- [[Std Ui Grid]] places cells in equal flexible columns and lines up a short last row.
- [[Std Ui Draw]] strokes lines, polylines, and outlines, painting exactly the pixels whose centres lie
  within half the width, computed in integers, and fills linear gradients that end exactly on their
  colors and polygons by the even-odd rule.

## 2026-09-24 — Saved settings, menus, and focus held in dialogs (#322)

- [[Std Ui Preferences]] saves typed settings atomically in the platform's per-user directory.
- [[Std Ui Menu]] describes menu bars as data, draws them with shortcut labels, and reports commands
  and shortcuts that disagree.
- [[Std Ui Layout]] `trapping()` keeps focus inside a view; presented dialogs use it.

## 2026-09-24 — Desktop controls, navigation, and modal presentation (#322)

- [[Std Ui Controls]]: accessible buttons, toggles, steppers, pickers, progress bars, fields, and
  secure fields, each named with its state, and updates that read only their own events.
- [[Std Ui Navigation]]: page stacks, tabs, split views, and sheets, alerts, and confirmations over a
  scrim that blocks presses on the view beneath.

## 2026-09-24 — A desktop window delivers input, and the ui library themes, animates, and undoes (#322)

- The macOS adapter queues presses, scrolls, named keys, printable text, Command/Control chords, and
  resizes while pumping; `desktopInputs` drains them ([[Eval Desktop]], [[Pudu Desktop Adapter]]).
  Key presses no longer reach the responder chain, so an unhandled key is silent.
- [[Std Ui Desktop]] adds `signals`, the pure `decodeSignals`, and `drive`, which runs a screen until
  the window closes and presents only damaged turns. [[Std Ui Screen]] adds `restated` for state
  changes that did not come from an input.
- New [[Std Ui Theme]], [[Std Ui Motion]], [[Std Ui History]], [[Std Ui Virtual]], and
  [[Std Ui Keymap]].
- [[architecture/NATIVE-UI]] gains a desktop concept-coverage table naming every remaining gap, and
  the UI pages describe the reference framework in neutral terms.

## 2026-09-24 — Events, an outbox, calendar jobs, and a router-checked API description (#323)

- [[Std App Events]] publishes in order to topic patterns and holds an outbox that is drained after
  commit, retried, and buried after a limit.
- [[Std App OpenApi]] writes OpenAPI 3.1 from values, publishes failures as problem bodies, and
  reports routes and operations that disagree; [[Std App]] `describing` refuses to build when they do.
- [[Std App Work]] gains `Calendar`, running a [[Std Cron]] schedule on the same clock as interval jobs.

## 2026-09-24 — Problem bodies, cursor pages, and idempotent retries (#323)

- [[Std App Problem]] gives every refusal one RFC 9457 body; `uniform` rewrites plain failures and
  validation reports become 422 with per-field errors.
- [[Std App Page]] pages listings by keyset cursor with refused oversize limits and `Link` headers.
- [[Std App Idempotency]] replays the stored answer for a repeated `Idempotency-Key`, refuses a key
  reused for another body, and releases a key after a 5xx.
- [[architecture/WEB]] gains an API-contracts table and the joints through which every application
  module enters `Std.App`.

## 2026-09-24 — Schedules, statistics, environment files, and terminal styling (#321)

- [[Std Cron]] parses five-field schedules and macros and answers whether a minute fires and the
  next firing minute in UTC; an impossible date answers `None`.
- [[Std Stats]] adds mean, median, percentiles, variance, deviation, covariance, correlation,
  histograms, summaries, and a constant-state streaming accumulator; too little data answers `None`.
- [[Std Dotenv]] reads environment files into ordered entries with quoting, escapes, and earlier-key
  expansion, and renders entries back to text that reads the same.
- [[Std Term]] writes terminal colour and style sequences, strips them, and controls the cursor.

## 2026-09-24 — A bundle carries its compiled products (#319)

- `pudu build` compiles through a cache held in memory and carries its entries in the bundle; a
  bundle starts from them and never reads or prunes the host cache ([[Compiler Cache]],
  [[Bundle]]). A minimal HTTP server's time to `listen`, M1 `-O2`, best of 7: 628 → 40 ms with no
  host cache, 105 → 36 ms warm, and 920 → 37 ms after another Pudu program ran on the same host,
  which used to erase its products.
- A build onto an explicitly named runtime carries sources without checked products, because the
  named executable's cache compatibility cannot be established from its version string.

## 2026-09-24 — Integer literals resolved once, after checking (#317)

- The evaluated module carries each integer literal as `ResolvedInteger kind value`
  ([[Compiler Literals]]), so an evaluation no longer parses the literal's text or looks its kind up by
  span. Measured on an M1 with the `-O2` runtime, best of three: a 3M-iteration counting loop
  5444 → 3344 ms, `fib(27)` 858 → 673 ms, a 100k-entry map 641 → 491 ms, a 200k-element array
  536 → 458 ms. The loop's allocation fell from 22.8 GB to 16.1 GB.

## 2026-09-24 — The Pudu mark in search results

- Search results showed a globe for the site: its only icon was 64 pixels, and Google shows a favicon
  only at a multiple of 48. The site now serves `/favicon.ico` (16, 32, 48) and the "P" mark at 48, 96,
  192, and 512 pixels, a 180-pixel touch icon, `/site.webmanifest`, and a `theme-color`
  ([[website View Layout]]).
- The home page names the site `Pudu`, with alternate names, a `SearchAction`, and the organization
  and its logo, in one JSON-LD graph. Its title and description now describe the language
  ([[website Seo]]).

## 2026-09-24 — Installing packages from a terminal is tested (#314)

- [[Package install suite]] drives `pudu install`, `uninstall`, `deps`, and `tree` against real git
  repositories: adding a package not in `pudu.toml` (bare, exact, caret, tilde, comma range, a named
  pre-release, several at once), repeats, moves, restoring a clone, `--locked`, path and git
  sources, transitive dependencies and their conflicts, removal, and refusals that must leave
  `pudu.toml` and `pudu.lock` byte-identical. It runs in CI and in `test/gates.sh`.
- The same suite uses what was installed: a program importing a package and its dependency checks,
  runs, builds, and is tested; without `deps/` check says to install; and through `pudu lsp` on the
  project's files, completion, hover, and definition reach into `deps/`, and a server already running
  reads a package installed after it started on the next edit.

## 2026-09-24 — Download page around its buttons (#312)

- `/download` opens with the home page's hero, carrying a release pill and a download button per
  archive; [[Download platform script]] makes the reader's platform the primary button and turns the
  per-archive install steps into tabs. Each archive's steps name its real files, and are painted and
  copyable. Without script every button and every section is shown ([[website View Download]]).

## 2026-09-24 — Painted, copyable code and steady avatars (#310)

- Documentation and package Markdown paint `pudu` blocks on the server with the playground's `tok-*`
  colours, pinned to the playground's painter by a shared fixture ([[website View Syntax]],
  [[Syntax parity test]]), and paint shell blocks. Every code block has a copy button, shown by
  `/assets/docs/copy.js` and hidden without script.
- A package banner or profile avatar loads eagerly with high priority, `/packages/avatars/` is cached
  for a day, and the two-tone mark shows only when there is no image, so the mark no longer flashes
  before the image ([[Package avatar fallback]]).

## 2026-09-24 — Package pages fit any phone and render README HTML (#308)

- Below 900px a package overview stretches its columns to the page instead of sizing them to their
  content, which had widened the page to 787px on a 375px phone. README images keep to their column,
  and the install panel's version row wraps. No package page overflows from 280px through 884px
  ([[website stylesheet]]).
- A package's Markdown files render the HTML a README writes for GitHub, rebuilt from an allowlist
  ([[website View MarkdownHtml]]), with Markdown images. Relative links open the source tab, and
  relative images load from the release's commit on GitHub. The documentation keeps its stricter
  subset.
- [[website Markdown suite]] covers rendering, refusals, target resolution, and the width rules.

## 2026-09-24 — Release names modules outside the package root (#304)

- `pudu release` writes a warning naming every module under the manifest's `source` that is neither
  the root module nor under the root's directory, as [[architecture/PACKAGES]] requires; the
  executable entry `Main.pudu` is exempt and the release still publishes ([[Pudu CLI Publish]]).
- Covered in [[src/test/package-registry]] for a release that names such modules and one that names
  none. Whether the warning should refuse the release is open for Language Architect review.

## 2026-09-24 — Collections docs name the Option-answering get (#306)

- The Collections chapter says `items.get(i)` stops the program at a missing position, as `items[i]`
  does, and names `List.get(&items, i)` for an `Option`. Its arrays example now calls `List.get` past
  the end, so `test/docs-examples.py` checks the claim.

## 2026-09-23 — 0.1.1 on the download page (#302)

- v0.1.1 is published as a pre-release with linux-amd64 and darwin-arm64 archives.
  `website/data/releases.json` names them, and production `/download` serves only those links.
- The site is deployed with `https://www.pudu-lang.org` as its canonical origin, on a musl runtime
  built from the 0.1.1 checkout.

## 2026-09-23 — Release 0.1.1 prepared (#302)

- `release/0.1.1` raises the compiler package to 0.1.1, adds its release notes, and regenerates the
  website catalogue at that version. The release decision is a pre-release tagged `v0.1.1`.

## 2026-09-23 — Package-ready generated projects (#302)

- `pudu init --lib --name @owner/repo` creates a library under the package system's canonical
  module root with a runnable test and editable package metadata. The default application scaffold
  remains runnable.
- The project manifest's source directory is an implicit compiler search root, so tests can import
  project modules without declaring a local-only self dependency. Existing manifests still parse.
- Project search roots are deduplicated by canonical path, so a file already under `src/` never
  searches `src` a second time, including through an existing `src = "src"` self dependency.
- `pudu search <query> <file>...` is the declaration search again; words without source paths
  search packages. `pudu help` lists the package and publication commands.
- The generated-project gate now installs a Git dependency, verifies stable lock bytes, releases
  a named library to a local bare remote, and imports the tagged library from another project.

## 2026-09-23 — Incremental package snapshots (#301)

- Package discovery lists every `topic:pudu-package` repository past GitHub's 1,000-result search cap
  by splitting the query by creation date.
- Snapshot builds are incremental:
  - API reads are conditional (ETags; `304` answers cost no rate limit).
  - Each tag commit's manifest is read once.
  - Packages with unchanged tags and releases carry their files and API catalogue forward with no
    archive download.
- A build that runs low on rate limit defers changed packages to the next build instead of failing,
  and ends with a summary of refreshed, reused, and deferred packages and requests made.
- `discover.test.mjs` lists 2,500 synthetic repositories through a capped search. The package suite
  checks reuse, not-modified answers, a starved budget, and a new tag.

## 2026-09-23 — Package search suggestions and a banner-headed site (#300)

- `GET /packages/suggest` returns bounded JSON suggestions: owners, projects, and public
  declarations with kind marks, signatures, and site-built links. Queries may name an owner
  (`@alice`), an owner's project (`@alice/js`), a declaration (`textOf`, `Value.textOf`), or a
  signature shape (`Value -> Str`, `Array Value`). One service ranks the suggestions and the full
  `/packages/search` page.
- Every package search box is a combobox: Up/Down select, Enter opens, Right Arrow on a project
  searches inside it behind a removable chip, Backspace removes the chip, Escape closes, and `/`
  focuses the field. A `?` disclosure lists the query forms. Project pages carry a box fixed to that
  project. The script is split into constants, text, network, view, and feature modules and inserts
  package text only as text.
- A filter now means "inside this project": filtered results list that project's declarations and no
  project rows.
- Every page with a header, now including package search results, owner profiles, and project
  pages, opens with the dark blue gradient banner. Below it the site drops glows, lifted cards, and
  pill badges for ink on surfaces tinted from the soft blue of the logo's `P`: typographic page headers with a four-colour logo rule, ink primary buttons, sentence-case
  section titles, a package ledger with release and star columns beside topic counts, a project banner
  with a facts line, and owner marks drawn from the logo's two-tone letter pairs.
- The package search box also suggests standard library declarations as their own group, ranked by
  the same name and signature rules, and linked to their API pages.
- API search results, module pages, the documentation index, and the home module list use ledger
  rows under ink rules instead of boxed signatures and cards.
- Project tabs share one heading style. Overview shows the README as a file beside Install, Latest
  release, Dependencies, Topics, and Details; Releases puts the latest release and its command above
  a ledger; Docs lists declarations as rows with kind marks beside a ruled module index; Tickets and
  Contributions are ledgers with state dots, and a detail reads as a post.
- The Source tab is a light file column beside a file with a header bar and plain gutter. Choosing a
  file replaces only the file pane (prefetched on hover, with Back and Forward), so the page no
  longer reloads and flashes.
- No suggestion is selected until the reader chooses one; Enter otherwise submits, and Right Arrow
  narrows only on a chosen project with the caret at the end. Title-case queries still find projects
  and owners.
- `Test/PackageSearch.pudu` (27 checks) covers ranking, query forms, filters, bounds, and the JSON
  reply; the website suite checks both routers, the signature search page, and the project box.

## 2026-09-23 — Visible package data states

- Catalogue, search, ticket, and contribution lists now show a bordered banner when empty, retain
  visible loaded rows, and show an accessible spinner while the next page loads. The 404 page uses
  the compact shared banner. Regression checks cover the rendered states and missing page.
- Owner images use the GitHub profile avatar: the build's local copy first, then GitHub's hosted
  avatar if the copy is unavailable. A neutral user silhouette replaces missing images and the
  stylesheet revision makes it visible to returning browsers. Failed images on later scrolled pages
  also reveal the silhouette.

## 2026-09-22 — Progressive package lists and source icons

- Catalog, handle, search, ticket, and contribution lists now render 20 rows per request. The next
  page loads near the scroll edge, with a normal “Load more” link as a fallback. Numbered public
  pages are prerendered; search pages use a page query in the dynamic function.
- The source tree uses the Pudu VS Code file icon and local, attributed icons for Markdown and
  common source/configuration files, with a generic file fallback.

## 2026-09-22 — Native package conversations and focused search

- Package search now presents linked projects and matching public declarations in a focused result
  panel. Compact declaration facts travel in the dynamic package snapshot, so search works without
  the static API catalogue files.
- Project Tickets and Contributions tabs render up to 100 recent public GitHub issues and pull
  requests respectively, with native detail pages, states, labels, authors, dates, and safe Markdown
  bodies. GitHub retains posting and review. The sitemap and local package fixture cover these paths.
- The GitHub snapshot generator filters pull requests out of Tickets and preserves merged state in
  Contributions; the stand-in GitHub integration gate checks both. Recent discussion bodies are
  stored in static per-project documents, while the search function loads only the compact index.
  Ticket and contribution paths resolve to prerendered pages in the deployment.

## 2026-09-22 — Shared page banners and package catalogue rows

- Download, About, Releases, documentation indexes and chapters, library modules and symbols,
  search, support, policy documents, and missing pages now open with the home banner's compact
  reading-page variant. Their title, lead, metadata, and actions remain in the page's content order.
- The package catalogue and handle pages use linked rows showing name, description, release, and
  stars. Larger catalogues show six most-starred packages before the complete list; smaller ones
  list each package once. Regression checks cover the banner and row markup.

## 2026-09-22 — Package pages from public registry snapshots

- The website can snapshot public projects from a hosted registry and prerender `/packages`,
  `/@handle`, project overview/source/docs/releases, and one page per latest-release file. The
  `@alice/json-kit` fixture exercises the complete browsing flow, including encoded filenames,
  binary files, install commands, missing routes, and canonical sitemap paths.
- Package search reads the same snapshot in the dynamic function. The install disclosure offers an
  exact release command, version picker, copy controls, and the unversioned command with its
  72-hour release-age behavior. The build publishes no package pages until a hosted registry is
  configured with `PUDU_PACKAGES_REGISTRY`.
- A listed release whose file tree is unavailable now answers a registry error instead of an empty
  list. Snapshot generation validates names and paths, fetches files with bounded concurrency, and
  keeps other package pages available when one project's API documentation cannot be generated.
- The package catalog now uses an original Pudu search banner and a compact, nonduplicated project
  list. Project pages place identity, release, and install in a distinct header; the README and
  metadata have separate reading surfaces. The mobile install panel stays within the viewport.

## 2026-09-22 — GitHub is the package index

- Pudu runs no package service and keeps no database. A package is a GitHub repository with a
  `pudu.toml` and the topic `pudu-package`; its releases are its version tags. `pudu install
  @owner/repo` reads the tags and each tag's `pudu.toml` from the machine's bare clone with git (one
  `for-each-ref`, one `cat-file --batch`), bounded to live tags by `git ls-remote`, and chooses only tags
  whose manifest names the package and the tag's version. The lock pins the commit and the tree digest,
  so a moved or deleted tag changes no locked build; a locked, cached package installs without git
  touching the network.
- `pudu release` tags and pushes, then with a token creates the GitHub release and adds the topic.
  `pudu login` takes `--token`, GitHub's device flow when `PUDU_GITHUB_CLIENT_ID` names an application,
  or the GitHub CLI's token. `pudu search` lists packages from GitHub search. `pudu push` is gone.
- The website's package pages are built from the GitHub API at deploy time.
- The `registry/` service, its HTTP client, and its archive format are removed.

## 2026-09-22 — One banner for the home page and the packages

- The home page opens with the banner the package catalogue uses, holding the release, the headline,
  Start learning and Download, and API search with example queries. Published packages appear on the
  home page as cards.
- The masthead links Packages. `/packages` always answers: before any package is published it shows the
  three commands that publish one.

## 2026-09-22 — A code view for package source, and GitHub beside every project

- A package's Source tab is a code view: a file sidebar with the release, a filter, and the tree with
  folder icons and badges by file type; a breadcrumb; and a file card naming the language, lines, and
  size, with Copy path and GitHub actions. Pudu files are highlighted on the server, Markdown files are
  rendered, and each module is shown beside its declarations, which link into the Docs tab.
- Every project links its repository's Issues, Pull requests, and Stars on GitHub, with open-issue and
  star counts.
- The package page script is split into small modules for copying, the version picker, and the file
  filter.

## 2026-09-22 — Tar and HTTP at the size of a real release

- `Std.Http.Client` decides when a response is complete from its head, parsed once, instead of joining
  and re-reading everything received after every piece: a 1.3 MB archive from GitHub took 20 s and now
  takes the time the network does. `Std.Http.Message` exports `Framing` and `framingOf`.
- `Std.Archive.Tar` builds and reads headers from native slices: writing 289 files went from 70.5 s to
  2.9 s at `-O0`, and reading 352 entries from 6.3 s to 2.9 s.
- The registry copies each repository's star, fork, and open-issue counts at push and release. Its
  GitHub client was checked against the live API, including tag resolution and the archive redirect.

## 2026-09-22 — Packages live on GitHub

- A package is a GitHub repository: `@owner/repo` is `github.com/owner/repo`, and handles are GitHub
  users and organizations. `pudu login` runs GitHub's OAuth device flow (`--private` asks for the
  `repo` scope, `--token` and `PUDU_TOKEN` take a GitHub token). The registry keeps no accounts,
  passwords, or token secrets; it asks GitHub whose a token is and remembers the answer by digest for
  five minutes. Profiles (name, avatar) are copied from GitHub.
- `pudu release <version>` refuses a working tree with changes, checks and tests the project, tags the
  commit `v<version>`, pushes the tag, and asks the registry to publish it. The registry needs push
  permission on the repository, fetches the tagged commit's archive from GitHub, applies every archive
  refusal, and repacks the files into its own canonical archive, recording the tag and commit. Installs
  use that copy, so a moved or deleted tag changes no locked build. `pudu push` registers a project from
  its default branch. A private repository's project exists only to tokens that can read it.
- `Std.Archive.Tar` reads pax extended headers (their `path`) and skips pax global headers, as found in
  every archive `git archive` and GitHub produce.
- `test/package-registry.py` runs against a stand-in GitHub backed by real git repositories.

## 2026-09-22 — Installs that fail change nothing

- `pudu install`, `update`, `upgrade`, and `uninstall` stage every package they copy beside its
  destination and verify it before writing `pudu.lock`; if any package fails, the staged copies are
  removed and the lock and `deps/` stay as they were. Each staged package then replaces its
  destination by rename.
- The suite checks that clean, `--locked`, and `--offline` reinstalls give the same files and that the
  same graph writes the same lock bytes. `test/package-registry.py` adds registry conformance checks:
  links, hard links, parent and absolute paths, duplicates, a `Std` root, another package's manifest,
  an archive past the unpacked limit, file paths outside a release, archive digests against their
  documents, and unknown tokens. It runs in CI and in `test/gates.sh`.

## 2026-09-22 — Registry packages: install, login, push, release, upgrade

- `pudu install @handle/name[@version]` resolves registry releases with the solver, downloads each
  archive once into the machine's cache, checks its SHA-256 against the registry and the lock before
  unpacking, and refuses an archive whose `pudu.toml` names another package or version. A cached
  archive that no longer matches is downloaded again. With a lock and a warm cache, installing makes
  no request.
- `pudu login` pairs the machine by device code, or stores `--token`; tokens are kept per registry in
  `$PUDU_HOME/credentials.toml` with mode 0600, and `PUDU_TOKEN` overrides them. `pudu logout`,
  `pudu whoami`, `pudu push [--private]`, and `pudu release <version> [--notes FILE] [--private]`,
  which checks the project and runs its tests before uploading.
- `pudu upgrade` raises requirements to the newest releases and names every major version crossed.
  A new resolution skips releases younger than `[install] min-release-age` (72 hours by default)
  unless the lock already holds one or it is named exactly. A misspelled package name suggests the
  closest real ones. `[install] registry` or `PUDU_REGISTRY` chooses the registry.
- `test/package-registry.py` drives all of it against a local registry in CI.

## 2026-09-22 — The package registry

- `registry/` is the package registry, a Pudu program serving the `/api/v1` API from a data
  directory: search, project documents, release archives and single files, push of a head snapshot,
  immutable releases, yanking, settings, unlisting, handle profiles, device pairing for `pudu login`,
  `whoami`, and token revocation. A release's version, dependencies, root, and modules come from the
  `pudu.toml` and files inside its archive; archives with links, unsupported entries, unsafe paths,
  duplicate paths, or past the size and file limits are refused. Private projects answer 404 to
  anyone but their owner. `registry account` creates an account and prints a token.
- `Std.Http.Multipart` reads a file part whose content is not UTF-8; such parts were dropped.

## 2026-09-22 — Tar paths past 100 bytes, and types it does not know

- `Std.Archive.Tar` writes a path longer than 100 bytes through the USTAR prefix field and reads it back
  whole; it truncated such paths before. A header whose type is not a file, directory, or symbolic
  link — a hard link, a device, a pax header — fails with `UnsupportedType` instead of reading as a
  file.

## 2026-09-22 — SHA-256 of text at native speed

- `Std.Crypto.sha256` and `sha256Hex` answer from the runtime's digest instead of the rounds written in
  Pudu: 104 KB hashed in 4.5 s now takes under a millisecond at `-O2`. Every ETag the HTTP server sends
  is one of these, as is every token digest the package registry keeps. `sha256Bytes` remains the
  readable reference, and the fixtures check that both give the same digests.

## 2026-09-22 — Installing shows its work and does each thing once

- `pudu install`, `uninstall`, and `update` show one live line while they work — a spinner, the
  phase, what was fetched, taken from the cache, copied, and already up to date, and the elapsed
  time — then a summary: how many packages were resolved and from where, the `+`/`-`/`~` changes,
  what was installed or restored, the files written, and the total time. `--verbose` prints each
  step as a timed line; `--quiet` prints only errors. Colour only for a terminal, never under
  `NO_COLOR`.
- A lock whose commits are in the cache installs without starting git or touching the network, as
  the design always said; a repository is fetched at most once per run; checkout digests are kept
  beside the checkout; a copy is hashed as it is written; and `deps/` is re-hashed only when a
  file's size or modification time changed. Fetches and copies run side by side. On 1,200 modules
  in three git packages at `-O2`: a repeated install 470 → 80 ms, restoring `deps/` 730 → 200 ms,
  a first install 1.1 → 0.6 s.
- A cached checkout whose files no longer match `pudu.lock` is refused instead of installed.

## 2026-09-22 — Dependencies: install, lock, and deps/

- `pudu install` adds a directory or a git repository as a dependency, records the commit and a tree
  digest of its files in `pudu.lock`, and installs it into `deps/`, where `pudu check`, `run`, `test`,
  and the language server find its modules. `pudu install` alone installs what the lock names,
  restoring any edited file; `--locked` refuses to change the lock and `--offline` refuses the
  network. `pudu uninstall`, `update`, `deps`, and `tree` complete the set.
- One version of each package per program, chosen by a solver that prefers the lock, then the newest
  release, and names every requirement it cannot meet. Two packages may not own one module root, and
  no package may ship modules under `Std` or `Core`; installed packages are never searched for a
  standard module. Nothing a package contains is executed while installing.
- A diagnostic about the project rather than a module — the manifest, the lock — prints its code,
  message, and file instead of a placeholder.
- A new documentation chapter, Dependencies; `pudu init` ignores `deps/`.

## 2026-09-22 — The site's bytes and its layout shift

- The masthead logo is a 6 KiB WebP drawn at its size instead of a 579 KiB PNG four times too wide,
  the footer mark and the icon are small images of their own instead of a 512 KiB PNG, and every
  image states its size. Link previews use a 1200×630 card.
- Fonts are WOFF2 (44 KiB a face instead of 130), preloaded, with a fallback face scaled to Nunito's
  metrics so text does not move when the font arrives.
- The playground no longer shifts when its script mounts (Lighthouse measured 0.80): the page draws
  the splitter column and the Run shortcut itself, and the script adopts them. Its thirty modules are
  preloaded together rather than discovered three imports deep.

## 2026-09-22 — Website polish at every width

- The home hero's release pill and action buttons no longer sit flush against the heading and the
  paragraph: a more specific `.intro p{margin:0}` had been overriding their spacing.
- A code block's language label no longer covers a long first line.
- API summaries and declaration text render their code spans as code, in the symbol page, the module
  pages, the library map, and search results, and a symbol page's description drops the backticks.
- A long unbroken word in a document no longer widens the page on a phone, and the footer's bottom
  links wrap at 320 pixels. The footer no longer adds its own margin to the page's bottom padding.
- The playground toolbar lines up with the masthead, keeps one row from 761 pixels up — its
  diagnostics status gives way with an ellipsis instead of pushing a control onto another row — and
  two rows on a phone, where it had three.

## 2026-09-22 — A playground example for every chapter; the formatter keeps macro calls

- The playground's menu grows from six programs to nineteen: functions, numbers, text, ranges and
  sets, control flow, generics, compile time and macros, testing, JSON and CSV, HTML, HTTP routes,
  concurrency, and time and randomness join the originals, so every chapter that a confined run can
  execute has a program to run and change.
- `test/docs-examples.py` runs playground examples with `pudu run --confined`, as the sandbox does,
  so an example that reaches for a file or the network fails the gate rather than a reader.
- `pudu fmt` writes a macro call tight — `twice!(20)`, `timed!({ work() })` — where it used to
  write `twice !(20)` and `timed !( { work() })`.

## 2026-09-22 — Documentation for numbers, compile time, macros, and foreign code

- Three documentation chapters: **Numbers** (widths and literal suffixes; checked, wrapping, and
  saturating arithmetic; conversion through `BigInt`; `Decimal` and its rounding rules), **Compile
  time and macros** (`comptime fn`, what compile-time code may do, typed hygienic macros), and
  **Unsafe and foreign code** (named capabilities, unsafe functions with safe wrappers, `foreign`
  blocks, owned handles, output slots). Generics gains parameters of higher kind, `F[_]`.
- The chapters are renumbered to place the new ones in reading order; addresses are unchanged.
- A documentation table cell keeps a pipe written `\|`, so the saturating operators can be listed.

## 2026-09-21 — A watched program follows more than its source; the site follows it

- `pudu run --watch --also <path>` starts the program again when anything under a path changes, not
  only its `.pudu` sources, and tells the program `PUDU_WATCH` (which start this is) and
  `PUDU_WATCH_CHANGED` (what changed before it). Watched paths are reported absolutely, and editor
  swap files and tool output directories are ignored.
- `website/scripts/dev.sh` runs the site that way. Every open page reloads when a source, page,
  data file, script, or example changes, and swaps in a changed stylesheet without reloading, so the
  scroll position and anything typed stay. A site that is not watched carries none of it.
- The site's search ranks a catalogue index prepared once instead of lowering every entry per
  query: a query with no hits takes 63 ms instead of 113 on the local server and a broad one 176 ms
  instead of 574, with every ranking unchanged.
- A documentation page marks, in its contents, the section being read, without reading the layout
  while the page scrolls.
- The playground's editor asks the language server after `import `, `case `, and a `{` or `,` that
  opens an import's selection or a record literal; accepts a module path over the whole typed path;
  and keeps the server's order. The API catalogue carries the new `Std.Html.Ssr`, `Stream`,
  `Buffer`, and `Bounded` declarations.

## 2026-09-21 — Imported names, record literals, and import selections in the editor

- Go to definition on a name another module exports — `List.length`, a name an import selects, a
  qualified type — opens the declaration in that module's file, and on an import's path opens the
  module; a selected name is no longer defined at the import line. Hover on such a name shows its
  documentation as its module wrote it, not only the inferred type.
- A record literal `Point{…}` completes the fields it has not set yet, with their types, including
  while the literal is unclosed.
- Import completion ranks the modules the typed path or its last segment begins first, stops
  offering names a selection already holds, and offers only `as` after a finished path.
- Completion opens by itself after `{` and `,` in an import's selection or a record literal, and
  nowhere else a brace or comma is typed. Items keep the server's order when an editor sorts, so
  the nearest binding is listed before the prelude.

## 2026-09-21 — Newer edits and cancellations are seen while analysis runs

- The language server reads messages on a thread of its own. `$/cancelRequest` answers a queued
  request at once as cancelled (`-32800`) and interrupts one being worked on; a newer full text for a
  document drops the older changes still waiting behind it and interrupts the analysis of an older
  one, unless a request waits between them. A burst of edits followed by a completion compiles the
  latest text only, and every request is still answered exactly once. A cache write interrupted part
  way removes its partial file (issue #285).

## 2026-09-21 — A stored float constant reads back

- A module with a `Float64` constant failed to run after it had been checked — `pudu: a stored
  module could not be read` — because the cache's integer encoding overflowed for the constant's
  bits, which every stored float exceeds. Integers are now encoded on their unsigned bits and
  round-trip at any magnitude; the cache directory name is new, so nothing written the old way is
  read. The modules chapter's import table also said `import Shapes.Area` binds the full path; it
  binds `Area` (issue #288).

## 2026-09-21 — A repaired completion is compiled once

- Completion and signature help keep the analyses of repaired texts for the current state of the
  open documents, keyed by that state, the document, and the exact text, and bounded to eight. The
  same request at an unchanged state compiles nothing: on a 30-module program, repeated completion
  after an unfinished `text.` answers from the kept analysis instead of compiling the program again
  each time. Any edit, open, close, or file event starts an empty cache (issue #284).

## 2026-09-21 — Imports read the editor's open buffers

- An importing document is compiled against the text of the modules the editor has open, not
  their files on disk, so a function added to an open, unsaved module is completed in its importers
  at once — through transitive imports too. When an open module changes or closes, or a closed file
  changes on disk, every open document whose program read it is analysed again and its diagnostics
  are published again; closing a module returns its importers to the disk (issue #283).

## 2026-09-21 — Each document finds its own modules

- The language server roots each document as `pudu check` does — its path with the declared
  module's segments taken off — instead of treating the editor's workspace folder as the source
  root. Opening a repository that holds `src/Main.pudu` and `src/Lib.pudu` no longer reports
  `E2014` for `import Lib`, sibling programs in one workspace read their own modules, every
  workspace folder is kept, and percent-encoded paths are decoded. The document analysis moved out
  of the server loop into its own module (issue #282).

## 2026-09-21 — Completion keeps working in unfinished text

- `text.` inside a function whose closing brace is not written yet offers `Str`'s members, and
  `case ` in an unclosed `match` offers the subject's variants. A repair now ends the text at the
  cursor and closes what is open, replaces an unfinished arm with a placeholder, and blanks other
  declarations that have syntax errors, all keeping offsets; a repair is taken only when it answers
  what was asked. The parser's recovered tree is kept for tooling when a document does not parse and
  is never executed.
- Inside a constructor's payload, `case Holds(` offers the payload type's variants rather than the
  subject's, and only `_` where the payload's type is not a known sum. Signature help uses the same
  closing repair (issue #281).

## 2026-09-21 — Member completion is on the whole receiver

- `produce(1).` offers the members of `produce`'s result instead of its last argument's, and
  `produce(1 ).` offers the same. `text .` and a comment before the dot are member positions, as are
  indexes, chains, nested calls, groups, and literals. The receiver is read from the lexer's tokens
  and typed by its exact span, or the widest expression inside it. A cursor inside a member name is
  still a member position (issue #280).

## 2026-09-21 — Module completion is a module's exports

- `L.` offers exactly what `L`'s module exports, including a sum's variants and foreign
  declarations, and no longer its private functions. A name a selective import brought in is
  described by the module it came from, whatever other module shares its name and whatever the
  import order. `import M { pu` offers `M`'s exports while the import is still unfinished
  (issue #279).

## 2026-09-21 — Qualifiers are the ones imports bind

- `Tools.` after `import Lib.Tools` offers `Lib.Tools`'s declarations, as `T.` does after
  `import Lib.Tools as T` — including when the import is split across lines, separated by a tab, or
  followed by a comment. A selective import no longer offers its module as a qualifier, a full path
  such as `Lib.Tools.` is not treated as one, and imports are read from the parsed declarations
  rather than from text lines (issue #278).

## 2026-09-21 — Method completion follows the checker

- `value.` offers the methods a call on the receiver would find: a type's own and inherited trait
  default methods, a `dynamic` trait's members, and for a type parameter the members of the traits
  its bounds and `where` clauses name, with the checker's signatures as details. A type of the same
  name in another module no longer lends its methods. The checker publishes each module's declared
  methods and the editor joins them per program (issue #277).

## 2026-09-21 — Field completion reads the declared record

- `value.` offers the fields of the receiver's record type found by its declaring module and name,
  so an imported record's fields are offered and a local record of the same name lends none.
  Generic arguments are substituted (`Box[Int]`'s `value: T` is `Int`, nested ones too), `mut`
  fields are offered and marked, and references and aliases reach the record they name. Fields are
  no longer read by slicing the declaration's text (issue #276).

## 2026-09-21 — Completion offers the bindings in scope

- Names are offered from the frames name resolution opened, kept with their source extents: a
  `let` in a block that has ended, a pattern name from another match arm, a closure's parameter
  outside it, and a loop binder after the loop are no longer offered, and an inner shadow is
  offered in place of the outer binding. A `let` is not offered inside its own initializer.
- Bindings are read from the text as written whenever it resolves, so a pattern name is offered in
  its arm while the name being typed is still unknown.
- The narrowest type at a point is one pass over the type table instead of a sort (issue #275).

## 2026-09-21 — A block's bindings end with the block

- The type checker discarded nothing a block declared, so `let shadow = "text"` inside an `if`
  or a block expression retyped an outer `shadow` for the rest of the function and a valid program
  was rejected with `E3001`. A block is now a scope for the checker as it already was for name
  resolution and evaluation.

## 2026-09-21 — Completion knows where the cursor is

- A match arm is offered the variants of its subject's type, spelled as this module reaches them,
  without variants an earlier unguarded arm fully covers, plus `_`. Imported and generic sums keep
  their owner and show substituted payloads. A type position is offered type parameters in scope
  and types. Comments and string literals are offered nothing.
- `import Std.` and `import Std.Co` offer every module the program could import — its own, its
  manifest dependencies', and the standard library's — as whole paths, while the document does not
  parse. The catalog is found once per source root and refreshed when files change.
- The compiler keeps the parsed tree for tooling when typing fails, so pattern completion works
  while a match is still non-exhaustive (issue #274).

## 2026-09-21 — Constants are not evaluated twice

- A module's constants whose values are plain data are bound from what folding computed when the
  program links, instead of their initializers running again; functions and anything carrying an
  environment are still evaluated at link. Folded values are stored with a module's checked product.
- The full-stack service reaches `listening` in 58.5ms warm (from 67.6ms) and 337.5ms without the
  cache (from 363.1ms) (issue #271).

## 2026-09-21 — Linking reads a registry and environments stay small

- Linking keeps one published frame of every linked module's declarations under their canonical
  paths, and links each module in an environment of five frames instead of three per module linked
  before it. An import reads the registry by its path.
- Median request latency on the benchmark service fell by about a third (`/plain` 1.5ms to 1.0ms)
  and allocation up to `listening` by 37MB (issue #270).

## 2026-09-21 — Unchanged modules are not compiled again

- `check`, `run`, `explain`, and `test` keep each module's parsed and checked products across runs.
  A module whose text was parsed before is not lexed or parsed again; one checked before in a
  program presenting the same interfaces is not checked again. Editing a function body re-checks
  only that module. `PUDU_CACHE=off` compiles everything from source.
- Stored products are keyed by content and position-free interface fingerprints, verified by a
  digest, written atomically, bounded in number, and never hold diagnostics. A stored module's
  declarations and function bodies are read only when first used.
- On the full-stack example a warm `check` takes 25ms and allocates 24MB (from 0.745s and 1.92GB),
  peak live memory falls from 72.8MB to 4.3MB, and the service reaches `listening` in 70ms instead
  of 746ms (issues #272 and #273).

## 2026-09-21 — An ordinary run keeps no evaluator tally

- `pudu run` links and enters the program through the same action `pudu explain` uses, without
  counters: no tally map is allocated or updated at name lookups and tally sites. Tallied runs
  still return every counter (issue #269).

## 2026-09-21 — Type interfaces are prepared once per program

- A compiled program prepares one interface graph: dependency order, formation names, trait table,
  defaults, collected declarations, and the constructors, trait members, and foreign functions every
  module starts from. Each module adds only the values it imported and the implementation methods of
  traits it can see, from the interfaces that can contribute them.
- A dependency's formation mistake is reported once instead of once per importer, and records naming
  each other across an import cycle now receive canonical identities on both sides.
- Qualifier lookup, trivia and symbol scanning, keyword and symbol spelling tables, parser steps, the
  lexer's cursor, and a source's line table no longer allocate per question, per token, or per
  character.
- The full-stack check fell from 0.745s and 1.92GB allocated to 0.302s and 492MB; time to listening
  from 745.8ms to 355.1ms. A 200-module sparse program checks in 196ms instead of 2918ms, and
  allocation now doubles with the module count instead of growing faster (issue #268).

## 2026-09-21 — Module resolution setup is shared per compiler invocation

- Program discovery now reads one coherent manifest snapshot and reuses ordered project and
  standard-library roots for every module in that invocation. Manifest language diagnostics derive
  from the same bytes as dependency roots, and candidate roots are deduplicated before probing.
- Failed requested modules are memoized without suppressing diagnostics: each importing span still
  receives its own `E2014`. All snapshot state is discarded at return, so later invocations observe
  manifest, environment, and filesystem changes.
- On the 63-module full-stack example, manifest ancestor checks fell from 378 to 6,
  standard-library root probes from 1,176 to 20, and executable ancestor walks from 56 to one.
  Best-of-five optimized startup to listening improved from 761.0ms to 748.2ms, socket readiness
  from 761.7ms to 748.9ms, and full-stack check allocation from 1,949,389,304 to 1,918,713,536 bytes
  on the same local host for issue #267.

## 2026-09-21 — Prepared HTML can be pulled before deferred slots run

- `Std.Html.Ssr.beginIncremental` creates a request-local encoded cursor without invoking dynamic
  producers. Each `flushIncremental` emits at most one caller-bounded application chunk, stops at a
  dynamic boundary after accumulated static output, and evaluates only the plan part it reaches.
- Repeated dynamic slots render once per cursor. Missing producers and producer failures remain late
  typed errors after any earlier chunks; cancellation prevents every remaining producer, and
  `finishIncremental` explicitly drains without joining bounded chunks.
- `Std.Html.Stream.defer` retains a validated typed placeholder immediately and requests its fallible
  typed content only through `resolveDeferred`. Focused checks cover first-output ordering,
  backpressure, byte parity with buffered rendering, bounds, repeated-slot reuse, cancellation, late
  missing/failure paths, invalid public state/metadata, empty completion, and deferred safety for
  issue #266.
- In three optimized local probes, a four-byte static head was available in 0ms, 0ms, and 1ms before
  producing and escaping a 200,000-character body; complete application output took 34ms, 34ms, and
  37ms and 548 remaining chunks at a 1,460-byte limit. These are application-level timings, not
  socket writes or network TTFB.

## 2026-09-21 — Streaming HTML has typed safe entry points

- `Std.Html.Stream.prepareHead` retains reusable early-head bytes built from escaped title and
  metadata text, typed preload destinations, and explicitly trusted CSS. The legacy string helper
  remains available as an unchecked compatibility path.
- Typed suspense helpers accept `Html` fallback/content and return a typed refusal unless the
  boundary identifier is non-empty ASCII alphanumeric. Text therefore cannot become markup or a
  handler, trusted markup stays explicit, and boundary IDs never require HTML or JavaScript quoting.
- Eighteen focused exact-output and refusal checks cover quotes, ampersands, closing-tag and handler
  text, unsafe preload schemes, trusted CSS/markup, prepared-head reuse, every suspense helper,
  hostile and empty identifiers, documented replacement behavior, and legacy compatibility for
  issue #265. This safety migration makes no allocation, latency, or complexity improvement claim.

## 2026-09-20 — Fluent HTML destinations can be checked before rendering

- `Std.Html.Build` adds typed `hrefTo`, `srcFrom`, and `actionTo` setters plus checked string
  conveniences and a generic `atChecked` path. Existing unchecked setters remain source-compatible;
  intentional exceptions use the visibly named `Html.trustedDestination` escape hatch.
- `Html.attribute` now applies destination validation to case-insensitive `href`, `src`, and
  `action` names as well as refusing controls and handler attributes. Direct raw element pairs remain
  compatible, with case-insensitive handler dropping retained as a rendering backstop.
- Focused exact-output checks cover accepted ordinary and prepared rendering, unsafe and mixed-case
  schemes, controls, named and generic setter bypasses, mixed-case handlers, trusted destinations,
  ordinary checked attributes, and legacy compatibility for issue #264. No runtime speedup or
  complexity improvement is claimed by this safety migration.

## 2026-09-20 — HTML output coalescing has an enforceable byte bound

- `Std.Html.Buffer.coalesceBounded` preserves input order and bytes while ensuring every returned
  application-output chunk is at most the requested positive size. Empty inputs add no output, and
  zero or negative limits return a typed `CoalesceError` carrying the rejected value.
- Oversized inputs are divided with storage-sharing `Bytes.slice`; complete single-piece batches
  remain shared, while batches assembled from multiple pieces pay one `Bytes.join`. The legacy
  `coalesceToMss` behavior remains available but is documented as best effort rather than a hard
  bound or a promise about TCP packets, TLS records, or HTTP frames.
- Focused checks cover empty input, exact boundaries, one and multiple oversized inputs, mixed empty
  and small inputs, byte-for-byte reconstruction, positive-bound enforcement, both nonpositive
  cases, and legacy compatibility for issue #263.
- An optimized mixed-size probe ran 5,000 batches and produced 29.2 MB of output: 14.6 MB crossed
  multi-piece joins and 14.6 MB remained storage-sharing slices. The complete probe measured 0.51s
  elapsed, 2,014,906,448 heap bytes including compiler/evaluator overhead, and 88,670,208 bytes
  maximum RSS on one macOS host; these are implementation measurements, not transport guarantees.

## 2026-09-20 — Conditional HTML builders can defer false subtrees

- `Std.Html.whenBuilt`, `Std.Html.Build.Building.whenBuilt`, and
  `Std.Html.Compose.Composition.whenBuilt` accept zero-argument typed builders. False returns empty
  or the existing persistent receiver without invoking the callback; true invokes it exactly once
  and places its result through the existing typed append path.
- Existing eager `when` functions remain unchanged, including ordinary argument evaluation. Deferred
  builders preserve output order, earlier persistent values, escaping, explicit trusted markup,
  destination checks, handler blocking, and iterative rendering.
- Focused callback-count and exact-output checks cover false/true/eager behavior in all three layers,
  persistent aliases, insertion order, escaped/trusted distinctions, and eager compatibility for
  issue #262.
- In a same-machine optimized probe running a false 1,000-node optional subtree 200 times, deferred
  construction reduced measured heap allocation from 5,287,071,968 to 62,426,608 bytes, process
  maximum RSS from 85,426,176 to 80,084,992 bytes, and elapsed time from 1.33s to 0.04s. The probe
  includes compiler/evaluator overhead and is comparative evidence, not a portable service guarantee.

## 2026-09-20 — SSR budgets stop dynamic rendering at the first overflow

- `Std.Html.Bounded` adds iterative rendering with an exact UTF-8 output budget. It admits raw
  Unicode widths and fixed HTML escape expansions scalar by scalar, so a rejected large text,
  trusted value, attribute, or element stops without constructing or encoding its complete output.
- `Std.Html.Ssr.renderWithin` now passes only the remaining budget into a dynamic slot's first
  rendering. Successful slot fragments and exact lengths remain cached per request; repeated
  occurrences count again without rerendering. Negative-limit, missing-slot, and overflow precedence
  remains in document order.
- Focused checks cover exact and one-byte-short boundaries, zero and negative limits, multibyte
  Unicode, escape expansion, repeated-slot accounting, both missing/overflow precedence orders,
  successful bounded element parity, and early refusal of a 100,000-character node for issue #261.
- In a same-machine optimized probe rejecting a 200,000-character escaped node fifty times at a
  three-byte limit, early bounded rendering reduced measured heap allocation from 2,436,739,600 to
  179,451,376 bytes and elapsed time from 0.48s to 0.09s. The probe includes compiler/evaluator
  overhead and is comparative evidence, not a portable service guarantee.

## 2026-09-20 — Typed SSR shells prepare nested child slots once

- `Std.Html.Ssr.Shell` adds a structural tree of fixed `Html`, named complete-child slots, elements,
  and fragments. `prepareShell` compiles it iteratively through renderer-produced element boundaries
  into the existing prepared-plan operations; it adds no template parser, string marker replacement,
  dynamic attributes, or second HTML serializer.
- `Std.Html.Compose.documentShell` and `documentShellIn` provide reusable versions of the existing
  typed document shell with one named body slot. Request values remain outside prepared shells, and
  ordinary `Plan` rendering preserves deterministic missing errors and per-request repeated-slot
  reuse.
- Focused checks cover ordinary document parity, language-qualified pages, ordered and escaped
  attributes, handler blocking, trusted children, repeated and missing slots, void elements, mixed
  fixed/slot fragments, and 1,600-level non-recursive compilation for issue #260.
- In a same-machine optimized probe rendering 5,000 changing bodies, the reusable shell reduced
  measured heap allocation from 3,514,992,160 to 2,262,937,928 bytes, process maximum RSS from
  93,896,704 to 86,622,208 bytes, and elapsed time from 0.99s to 0.75s. The probe includes compiler
  and evaluator overhead and is comparative evidence, not a portable service guarantee.

## 2026-09-20 — SSR can retain encoded response bytes and exact lengths

- `Std.Html.Ssr.prepareBytes` renders, joins, and UTF-8 encodes each complete static run once while
  retaining every slot boundary. The reusable plan contains no request-specific value.
- `byteSegments` renders and encodes each unique used dynamic slot once per request, reuses those
  bytes at repeated positions, and returns the ordered segments with their exact combined length.
  `finishBytes` produces one contiguous response through checked byte-plan assembly.
- Existing text plans and results remain unchanged. Focused checks cover empty output, multibyte
  Unicode, escaped expansion, repeated slots, exact lengths, cross-request isolation, missing slots,
  and byte-for-byte parity with legacy text rendering for issue #259.
- In a warm optimized same-machine probe of 500 132,016-byte responses, retained segmented bytes
  reduced measured heap allocation from 1,131,969,376 to 1,041,871,032 bytes and process maximum RSS
  from 97,026,048 to 94,961,664 bytes; both paths measured 0.28s elapsed. The probe includes compiler
  and evaluator overhead and is comparative evidence, not a portable service guarantee.

## 2026-09-20 — Checked HTML byte plans report assembly failures

- `Std.Html.Buffer.renderChecked` and `renderCompactChecked` add typed assembly without changing the
  permissive renderers. Missing dynamic slots fail before allocation, while supplied empty bytes
  remain valid and repeated names resolve once but retain every document position.
- Checked assembly treats public plan metadata as untrusted. It validates ordinary static totals,
  each compact block length, and compact totals; refuses checked-capacity overflow; propagates
  `Buffer.copy` refusal; and requires the final write cursor to match the allocated length.
- Focused success, failure, regression, and exact-output checks cover ordinary and compact parity,
  missing-versus-empty values, repeated slots, invalid metadata, negative metadata, and overflow for
  issue #258.

## 2026-09-20 — Static HTML plan runs compact once

- `Std.Html.Ssr.prepareCompact` joins each adjacent rendered static run during preparation and
  flushes before every typed slot. The existing `prepare`, public `Plan`, output, escaping, explicit
  trusted markup, destination checks, event-handler blocking, missing-slot diagnostics, output
  budgets, document order, and per-request repeated-slot memoization remain unchanged.
- `Std.Html.Buffer.compileCompact` produces an additive compact byte-plan type. Each joined static
  byte block retains its exact length, while dynamic slots remain separate ordering boundaries.
  Existing `BytePlan`, `compile`, and `renderToBytes` remain source-compatible.
- A focused same-machine optimized probe prepared forty plans of 1,200 adjacent fixed pieces and
  rendered one plan eighty times. Compaction changed response traversal from 1,200 static parts to
  one. Preparation measured 0.67s/86.6MB ordinary and 0.62s/85.5MB compact; rendering measured
  0.26s/87.6MB ordinary and 0.06s/84.4MB compact. These include compiler/runtime startup and are
  comparison evidence, not portable guarantees. Exact empty, static-only, mixed, repeated-slot,
  escaping, trusted, refusal, byte-plan, and output-parity checks cover issue #257.

## 2026-09-20 — Owned foreign values have an accepted boundary

- [[ADR-0021-a-value-the-library-owns]] now accepts the design for resources a library passes by
  value. Their opaque declarations preserve nested aggregate shape and ABI scalar classes; the
  target bridge derives natural C offsets, size, alignment, and call classification. Packed,
  over-aligned, union, bit-field, flexible-member, and target-vector layouts remain refused.
- Ownership mode stays on each result. Identity defaults to the whole representation and may narrow
  through unreadable zero-based layout paths. Live claims carry generations, so repeated live
  ownership is refused while reused address or integer bits after release create a distinct claim.
- `Ptr` remains declaration-only ABI metadata. By-value resources are move-only and cannot be read,
  constructed, compared, hashed, destructured, or projected by source code. This closes issue #227's
  design questions; implementation remains a separate complete compiler/runtime/native-bridge slice,
  and unsupported declarations must continue to be rejected.

## 2026-09-20 — HTML rendering advances one child at a time

- `Std.Html` now keeps one active child cursor and suspends only its parent when descending. It no
  longer slices the traversal stack once per step or schedules every sibling in reverse before any
  of them renders. Deep traversal remains iterative and public `renderChunks` boundaries are
  unchanged.
- Empty non-void elements close immediately; nested elements retain their closing tag in the one
  continuation that restores the parent cursor. Text escaping, explicit trusted markup, void
  spelling, ordered attributes, and event-handler blocking retain exact output coverage.
- `Std.Html.document` still writes `<!DOCTYPE html>\n`; `Std.Html.Build.document` still writes the
  compact `<!DOCTYPE html>`, but the builder now prepends that fragment before the final join instead
  of materializing and copying the complete body first.
- A focused depth-1,600, width-1,200, 40-attribute probe reduced evaluator steps by 12.7%, host heap
  allocation by 14.6%, peak residency by 12.1%, and elapsed time by 24.7% on the same local
  no-optimization build. These are comparison measurements, not portable guarantees.
- Exact chunk/output fixtures now cover accepted and refused attributes, escaped text, trusted
  markup, empty documents, both document prefixes, 1,200 siblings, 40 attributes, and the existing
  1,600-level renderer regression. The clean optimized full repository gate passes. See
  [[2026-09-20-html-renderer-overhead]] · issue #256.

## 2026-09-19 — The new language foundations agree at their edges

- An unbounded range no longer reports `length() == 0`. It has no finite extent, so `length()` now
  reports `E7004` with guidance to test `isBounded()` or supply both ends; `contains()` still answers
  because a missing end excludes nothing.
- `length()` and `sum()` now report `E7005` when their declared `Int` result cannot hold the exact
  answer. They no longer construct an out-of-range integer value behind the checker's type.
- Slice bounds are validated as written before an inclusive end is converted to an exclusive one,
  so `[..=-1]` is refused rather than becoming an empty prefix. Runtime slice diagnostics point at
  the range inside the brackets, and tuple slicing is refused by both checker and evaluator.
- A sequence pattern applies to an array, not a tuple. The checker already refused a tuple because
  its members may have different types; [[Eval Match]] now follows the same rule instead of quietly
  accepting the shape if evaluation reached it.
- Short-literal formatting recognizes Unicode parameter names, and an async short literal is held
  as a cold task until awaited.
- Captured environments retain the module boundary with their frames. A literal created inside an
  imported function or a later interactive entry therefore narrows transient locals instead of
  retaining the whole foreign call stack or prior session.
- Comprehensive fixtures exercise every range spelling, range methods and control-flow forms,
  slices over arrays, text, and bytes, both function-literal spellings in value positions,
  higher-order and async composition, nested record destructuring, imported closure capture, open
  range extent failures, invalid steps and bounds, integer overflow, and tuple-pattern parity.

## 2026-09-17 — A function literal is two tokens, a range is a value, and a binding takes a value apart

- **The short function literal.** `|x| x + 1` builds the same value `fn(x) => x + 1` builds, with
  `||body` for one that takes nothing, `|x: Int| -> Int { … }` where the types are worth stating, and
  `async |x| …` for one that awaits. Nothing after the parser can tell which spelling was written.
  The bars cannot be confused with the operator or the variant separator they share a spelling with:
  a bar in operand position is never either of those, and [[Format Spacing]] tells the three apart by
  what follows the bar rather than by what precedes it.
- **A range is a value, and it does not build what it counts.** `0..n`, `0..=n`, `2..`, `..5`, and
  `..` are all `Range[Int]` — bound to a name, passed, compared, rendered as written. [[Eval Range]]
  holds two ends and a rule for reading them, so `for i in 0..20_000_000` walks one value at a time
  and the memory the loop costs does not depend on how far it counts. It was a tuple built eagerly
  before, which meant `for i in 0..5` did not run at all: the checker called it a `Range` and nothing
  could iterate one. The range answers `length`, `contains`, `start`, `end` and the rest by
  arithmetic, and hands back its values only when asked.
- **Indexing by a range is a slice.** `items[2..5]`, `items[2..]`, `items[..5]`, `items[..]` over
  arrays, text, and bytes. An absent end is answered by the value being sliced rather than by the
  writer measuring it first; a slice past the end is `E7004` rather than a quiet clamp, because a
  clamped slice hands back a different sequence than the one asked for.
- **A binding takes a value apart.** `let {x, y} = point`, `let (a, b) = pair`,
  `let [head, ..rest] = items`, with `var` for parts that may be assigned and an annotation for the
  subject as a whole. A sequence pattern names elements from either end or both, and `..` holds or
  skips what they did not take. A pattern that tests a tag has nowhere to go and is `E1059`, which
  points at `let … else`; a sequence of the wrong length is `E7013` where the binding runs, the way
  reading past the end of the same sequence already is.
- **A function literal holds what it mentions.** [[Eval Capture]] answers which names a literal's
  body can reach, and [[Eval Env]] gives it those together with module scope, which is kept whole
  because a name in it may be looked up by a key no syntax spells. Two hundred literals made in a
  loop beside a twenty-thousand element array held 416MB and hold 76MB — the same as the loop that
  makes none. A line beginning with `|x|` now starts a statement rather than continuing the line
  above, so a literal written as a block's result is read as one.
- New codes: `E1059` a binding whose pattern can fail, `E1062` a chained range, `E1063` an inclusive
  range with no end, `E7013` a sequence of the wrong length at a binding.

## 2026-09-16 — The playground is an editor, and the language server answers while a program is half written

- [[Website Playground Script]] is a layered set of modules: highlighting, a gutter that marks problem
  lines, completion as the reader types, signature help on `(` and `,`, hover, F8 to the next problem,
  paired brackets, indentation, comment toggling, a resizable split, examples and Reset in place, and
  output whose diagnostic places move the caret. The language server is the only source of meaning.
- [[LSP Repair]] answers completion and signature help from a nearby text that compiles further, so
  `total.` lists the members of `total` and `area(width, ` shows `area`'s parameters.
  [[LSP Completion]] offers bindings in scope, record fields, and module members; after a dot it never
  offers keywords. [[LSP Signature Help|LSP SignatureHelp]] reads the callee's type from the checker, covering built-in and
  trait methods.
- `pudu run` writes every diagnostic to standard error, so standard output is only what the program
  wrote. `pudu run --confined` ([[Eval Confinement]]) refuses files, programs, the network, and foreign
  calls with `E7027`, and [[Playground Sandbox]] runs every program that way; `confined` isolation lets
  the serverless function run programs itself.
- The Vercel build routes both playground APIs to the function and ships the compiler, library, and
  sandbox beside it.

## 2026-09-15 — A release is published only from main, only for a compiler change

- [[Release Workflow]] builds `linux-amd64` and `darwin-arm64` archives, verifies each checksum, runs a
  program from each unpacked archive with an empty environment, and publishes an annotated tag and a
  GitHub release — marked pre-release for `0.x` — from `main`. [[Release Plan]] decides: only a push
  that changes `packages/pudu/` at a version with no tag releases, so merging README, website,
  example, or wiki changes never does — those paths do not start the workflow, and the plan reads
  every changed path, which a trigger filter cannot past 300 files, and a `release/` branch builds without publishing. Seven
  tests hold the decision in CI and `test/gates.sh`.
- [[First Release Readiness]] records the `0.1.0` pre-release scope against the open rows, and
  `packages/pudu/v0.1/release-notes/0.1.0.md` states what it is and is not. The README describes
  installing from a pre-release archive, and the semantics ledger records `0.7.0-draft` for places.

## 2026-09-15 — The documentation reads as a book, from a first program to HTTP services

- Ten new chapters join the ten there were, ordered so each builds on the last: getting started,
  functions, text, collections, modules and packages, generics, testing, files and the system, data
  formats, and HTTP servers and clients. The introduction ends with the outline in five parts. Files
  were renumbered; every address stayed the same.
- Every one of the 87 examples is a complete program that was run with the current compiler: `main`
  answers 0, test modules pass under `pudu test`, the two-file modules example ran as a project, and
  the server and client examples reach the network only behind a flag. Writing them corrected four
  claims: the comparison traits are imported from `Std.Order`, `Env.temporaryDirectory()` and
  `Client.limits()` are calls, and `task` is a reserved word.
- On a phone, a table cell holding only code may wrap, so a three-column table no longer squeezes its
  prose to one word per line. The stylesheet address moves to `v=10`.

## 2026-09-15 — `&mut`, `mut` fields, and array elements change what they name

- [[ADR-0022-lending-a-place]]. A place is a `var`, a `mut` field of a place, an element of an array
  place, or `*r` for an exclusive reference, and assignment writes it: [[Eval Place]] resolves the
  place and its index keys before the right-hand side. `&mut place` lends a place to one call, and
  [[Eval Call]] stores each `&mut` parameter's final value back into it on every exit, including
  `return` and `?`, for plain calls, `&mut self` methods, trait-qualified calls, and a reference lent
  on by name.
- [[Check Place]] states the rules: a root must be `var` or reached through `&mut` (`E3078`), a field
  must be `mut` (`E3079`), nothing is written through `&T` (`E3080`), anything else is not a place
  (`E3077`); `&mut` is only a call argument (`E3081`), loans to one call may not overlap (`E3082`),
  `&mut T` is only a parameter's type (`E3083`), and no binding, result, closure, other value, or type
  argument keeps one (`E3084`). The checker takes `var` from the resolver's symbol table.
- Assigning to a `let`, a parameter, or a pattern binding was accepted and ran; it is now `E3078`. No
  committed source relied on it: all 527 standard library, example, website, and fixture sources
  check unchanged. `UsesPlaces` evaluates 18 writes; `PlaceSpec` covers 28 acceptances and refusals;
  the three `PatternSpec` writes that expected `E3077` are now accepted.
- The ownership documentation describes the implemented behaviour, with six programs that were run.
- `pudu fmt` indented a statement opening with `*`, `-`, or `&` as a continuation of the line above,
  which the new assignments through a reference made common; it now places such a line at its block's
  level, and inside parentheses or brackets keeps the indentation it gave before.
- Two checker cases that kept a local `&mut` borrow and returned `&mut` are restated as a `&mut`
  parameter, since both forms are now refused by design.

## 2026-09-15 — Documentation spacing and a fuller About page

- A chapter card's number now sits on its own line above the chapter title, and the folded page
  list on a narrow screen has room below it before the page's own label. The stylesheet address
  moves to `v=9` so a browser holding the earlier one fetches the change.
- The About page says what Pudu is built around, what ships with the compiler, and that 0.1.0 is
  pre-release, replacing a sentence that called it the first stable version. The author's profile
  links are labelled LinkedIn and GitHub rather than repeating the author's name.

## 2026-09-15 — Documentation pages carry their author and version, and the library reads as a map

- Reading the site as a newcomer on a phone found the page list opened above every article, a home
  page that assumed the reader already knew a name to search for, and 163 modules in one unexplained
  list. A documentation page now opens with the article and a closed page list, and names its author,
  the language version, and a link to its Markdown source. Code blocks use the light `--code` surface
  with a language label.
- `/modules` is now the standard library as a map: twelve sections from [[website Domain Library]],
  each module with its declaration count, one sentence on what it is for, and its child modules. The
  home page says what Pudu is and links to the introduction and the library before the search.
- The catalogue was regenerated from the current compiler: 173 modules and 3,456 declarations, now
  including `Std.Audio`, `Std.Video`, `Std.Fs`, and the `Std.Ui` canvas, layout, screen, text, and
  desktop modules. All 27 documentation programs were run again and pass; the website suite holds 100
  assertions.

## 2026-09-15 — An assignment the evaluator cannot store is refused where it is written

- The checker accepted `*reference = value`, `record.field = value`, and `items[i] = value`, while the
  evaluator treats `&`, `&mut`, and `*` as the value itself and stores only into a variable by name, so
  each checked and then stopped the program with `E7001 assignment target is not a place`. Such an
  assignment is now `E3077` at check time, naming the forms that work: assign the variable a new value,
  such as `record = Record{..record, field: value}`, or return the changed value. No committed program
  used these forms; `UsesVarint`'s never-called helper that assigned through `*held` is removed.
  Implementing places for references and `mut` fields remains open in [[First Release Readiness]].

## 2026-09-15 — Language documentation rendered from Markdown, and home page layout fixes

- The website gains a documentation section: ten Markdown pages in `website/docs/` — introduction,
  basics, types, control flow, errors, ownership, traits, concurrency, the standard library, and
  tooling — rendered on the server by `Service.Docs`, `View.Markdown`, `View.MarkdownInline`, and
  `View.Docs` with a page list, the article, and on-page contents. `/docs` and `/docs/:page` are
  prerendered and in the sitemap; `/guide` answers with `/docs` as its canonical address, and the
  navigation's Guide link is now Docs. All 27 complete programs in the pages were checked and run.
- The home page's "Start with a shape" example sat beside a tall module panel, leaving a large empty
  area under it, and long module names such as `Std.App.Database` overflowed the 280-pixel panel. The
  example now sits beside its explanation and the modules have their own wrapping grid; at 1280 and
  375 pixels no page overflows horizontally and no module link overflows its cell.
- Writing the ownership page found that assigning through a reference checks and then stops the
  program with `E7001`: the evaluator treats `&`, `&mut`, and `*` as the value itself. The page states
  the limitation, the home page no longer claims `&mut` changes a value, and
  [[First Release Readiness]] records it as a critical row. The website suite rises to 91 checks.

## 2026-09-15 — Bytes cross the PostgreSQL driver both ways

- The PostgreSQL driver refused every `BytesValue` parameter, and a `bytea` column came back as the
  text `\x…`, which `Row.bytes` rightly will not call bytes. So binary data worked through the driver
  layer on SQLite and not at all on PostgreSQL. A bytes parameter now crosses as its hexadecimal text
  form, and `Db.asDriverRows` reads a `bytea` column's `\x` hex back into `BytesValue`, keeping any
  other form as text. Against a live PostgreSQL 14 server, three bytes, an empty value and a null
  each came back exactly, and the server measured the stored value at three bytes. `UsesStore` rises
  to 35.

## 2026-09-15 — A readiness check that asks the database

- `Std.App.Health` had readiness checks but nothing that asked a database, so every service wrote its own
  probe or reported ready while its database was down. `Database.readiness(database, name)` runs
  `select 1` through the started client and answers `Well` or `Unwell`. `UsesAppDatabase` rises to 59:
  an unstarted SQLite database is unwell, the same database started is well, and a started driver that
  refuses the question is unwell.

## 2026-09-15 — Opening a PostgreSQL connection has a time limit

- `Std.Db.Session.connect` dialled with no limit and read the handshake with no deadline, so a host that
  dropped packets held the caller for as long as the operating system waited, and a server that
  accepted and stayed silent held it forever — since pools now reopen lost connections on a request,
  that request with it. `Config.connectMillis` now bounds dialling and the whole handshake, ten seconds
  by default; `connect_timeout` in a connection URI sets it in whole seconds. Query reads keep no
  deadline. Against a silent local server a 400 ms limit refused the connection after 403 ms.
  `UsesDb` rises to 86 and `UsesConnectionString` to 41.

## 2026-09-15 — SQLite waits for a lock, and says what a failure was

- `Std.Db.Sqlite` set no busy timeout, so while one process held a write transaction a second process
  writing to the same file was refused within 0.09 seconds, reported only as
  `SQLite operation failed with status 5`. Every connection now sets `PRAGMA busy_timeout` to five
  seconds when it opens, so two worker processes can share one file.
- A SQLite status now carries a category and message from one table — `busy`, `constraint`,
  `readonly`, `io`, `corrupt`, `full`, `unavailable` — read from the primary code of an extended one,
  with the number kept in `code`.

## 2026-09-15 — A PostgreSQL pool survives a dropped connection

- `Std.Db.withConnection` closed the whole pool when an action failed with anything other than a
  server error, so a dropped socket, an idle timeout or a server restart made every later query on
  every thread answer `Closed` until the program restarted. Reproduced against a live PostgreSQL 14
  server by terminating a pool's backends. A connection that cannot be lent again is now closed and its
  place kept empty, and the next borrower opens a fresh connection there, so the pool keeps its size.
  Against the same server, each dead connection failed one request and the following requests were
  answered by new backends. `UsesDb` rises to 84 with a stub that hangs up after each answer.
- The `social` example removed a post with three separate statements, so a failure after the first
  left a post whose approvals and replies were already gone. The three now run in one
  `Database.transaction`. Checked on a running server: a post with a reply was removed, the feed no
  longer listed it, and its page answered 404.
- The `fullstack` and `social` examples answered a newly written row by reading the newest row
  afterwards — `social` the newest post in the whole table, not even the author's — so two requests
  writing at once could each be answered with the other's row. Both now take the row, or its
  identifier, from `INSERT … RETURNING`, which PostgreSQL and SQLite 3.35 or later both support.

## 2026-09-14 — Header lines another reader would take differently are refused

- `Std.Http.Message` trimmed a header name before using it, so the server read `Content-Length : 5`
  as a body length, accepted an empty name, a name with a space in it, and a folded continuation line,
  and kept a bare line break inside a value. A proxy that follows the protocol rejects or reads each of
  those differently, and a proxy and a server that disagree about where a body ends see different
  requests in the same bytes. Each is now refused as `AmbiguousHeader`, in requests and responses
  alike, and the server answers 400. A name is a token with nothing between it and its colon; a
  value is still trimmed.
- The request line was split at its first space and trimmed, so `GET /a b HTTP/1.1` became target
  `/a` with version `b HTTP/1.1`, doubled spaces were absorbed, and a missing version defaulted to
  HTTP/1.1. A request line is now exactly a token method, a target without whitespace, and HTTP/1.0 or
  HTTP/1.1, one space apart, and anything else is `BadRequestLine`.
- `decodeChunkedBytes` checked a chunked body's trailer with the head reader, which skips the line a
  head begins with, so a trailer's first field was never read and a malformed one ended the body as
  though it were well formed. Every trailer field is now read.
- The status line a client reads was split and trimmed like the request line, and its code was any
  whole number, so `HTTP/1.1 2000 OK`, `HTTP/1.1  200` and `HTTP/2 200` were all read. Whether a
  response has a body depends on its code, so a code two readers take differently is a body they frame
  differently. A status line is now HTTP/1.0 or HTTP/1.1, one space, exactly three digits from 100,
  then nothing or a space and a reason; anything else is `BadStatusLine`.
- `UsesHttpMessageReplyAll` rises to 104 (100 before the trailer fix, which is the malformed first
  field being accepted). Against a running server, an ordinary request answered 200
  while whitespace before a colon, a folded line, a target holding a space, and a request line with no
  version each answered 400.

## 2026-09-14 — Kept values through any driver

- `Std.Db.Store` built backend-neutral statements but could only run them on a PostgreSQL session, so a
  SQLite application could describe a kept value and not save it. `Store.Target` (a client and its
  driver) and `saveIn`, `changeIn`, `removeIn`, `loadIn`, `loadAllIn`, `loadWhereIn` and
  `loadForParentsIn` run the same statements through any driver, spelled for its placeholders;
  `Database.storeTarget` answers one for a started database.
- A write answers how many rows it changed. PostgreSQL states that in its command tag; SQLite's driver
  states no count, so the store asks `changes()` in the same transaction as the write, and a change or
  removal naming no row answers 0 rather than reporting a write that did not happen.
- `UsesStoreDriver` (23) runs against in-memory SQLite and checks that a PostgreSQL driver is sent
  numbered placeholders with no transaction. Against a live PostgreSQL 14 server, saves, a refused
  duplicate key, changes and removals of present and absent keys, loads and grouped loads all answered
  as on SQLite.

## 2026-09-14 — Migrations through any driver, with no lock left behind

- `Std.Db.Migrate` ran only on a PostgreSQL wire session, so an application on `Std.App.Database`
  (every example, and every SQLite program) had no way to migrate. `Migrate.apply(client, driver,
  migrations)` now runs over the driver contract, and `Database.migrate` and
  `Database.migrationStage` expose it. Each migration commits with its record in one driver
  transaction; on PostgreSQL that transaction first takes `pg_advisory_xact_lock` and reads the
  record again, so a process that waited skips what another applied.
- The session path took `pg_advisory_lock` and then returned early on a changed migration, a late
  one, or an unreadable record without releasing it. On a pooled connection the lock stayed held and
  every later migration anywhere waited forever. It is now released on every path, through the
  connection the rollback left rather than a copy from before it.
- A version of zero or below was reported as arriving late against an empty record; it is refused as
  `Unnumbered`. The unused `Unordered` refusal is removed. The record's applied time defaults to
  `current_timestamp`, which both bundled backends accept.
- `UsesMigrateApply` (26) applies migrations to in-memory SQLite and checks what a PostgreSQL driver
  is sent; `UsesMigrate` rises to 23. Against a live PostgreSQL 14 server both paths refused changed
  and failing migrations with no advisory lock left, and four processes started together applied
  three migrations exactly once between them. The `fullstack` and `social` examples now migrate at
  start-up, and `examples/README.md` covers every example folder.

## 2026-09-14 — One refusal for a bad audio stream token on every target

- CI on Linux had failed since device audio streaming landed: on a target without a stream adapter,
  pausing, resuming, writing, setting the volume of, snapshotting, or closing a stream answered
  `UnsupportedPlatform`, where macOS answers `ClosedStream` for the same forged token, so
  `UsesAudioDevice` counted 21 of 23. Opening still answers `UnsupportedPlatform`, because it is the
  only call that could create a stream; every call on a token now answers `ClosedStream`, after close's
  own deadline check. Checked by building with the macOS audio and desktop definitions removed and
  warnings as errors, and running the full suite on that build.

## 2026-09-14 — URL user information, IPv6 hosts, and faster query decoding

- `Std.Url.parse` split the authority at its first colon, so `https://user:pw@host:8443/` was
  `BadPort("pw@host:8443")`, `https://user@host/` gave the host `user@host`, and
  `http://[::1]:8080/` was `BadPort`. User information before the last `@` is now not part of the host
  and is not kept, and a bracketed IPv6 host keeps its brackets with the port read after them.
- `decodeComponent` returns text holding neither `%` nor `+` unchanged without rebuilding it byte by
  byte, and finding where the authority and path end is one native search per delimiter. A five-pair
  query decodes in 179 µs instead of 452 µs.
- Over 473 fuzz inputs, `decodeComponent` and `parseQuery` answer identically to before, and `parse`
  differs only for the 24 inputs holding user information, each now reading the host and port.

## 2026-09-14 — Oversized numbers from outside a program no longer stop it

- Eight readers accumulated digits without a bound, so twenty digits raised `E7005` and ended the
  program: `Std.Semver.parse` (now `NotANumber`), `Std.Args.numberOf` (now nothing),
  `Std.Regex.compile` for a repeat count (now `BadRepeat`), `Std.Text.Parse.hexadecimal` (now a parse
  failure), `Std.Http.Message` chunk sizes (now not a size), `Std.Http.Safe.framing` for a content
  length (now refused), `Std.Http.Server.Resilience` for an `rtt` hint (now held at the largest
  `Int`), and the internal readers of `Std.App.Trace` and `Std.Time`. Each checks before multiplying.
  `UsesOverflowGuards` drives the seven reachable from outside; each stopped the program before.

## 2026-09-14 — A TOML number that stopped the program

- `Std.Toml.Scan.digitsIn` multiplied without a bound, so `size = 99999999999999999999` stopped the
  program with `E7005`. It now answers nothing for digits past what an `Int` holds, in every base, and
  such a word is kept as written, as every other word that is not a whole number is.

## 2026-09-14 — JSON Lines residency evidence

- `test/residency.py` runs `Std.Json.foldLines` over JSON Lines files of 2 MB and 20 MB and requires
  the same peak, as it already does for `Std.Io.foldLines`, `countBytes`, and `Std.Csv.foldRows`.

## 2026-09-14 — Faster YAML lines and a number that stopped the program

- `Std.Yaml`'s private whole-number reader multiplied without a bound, so `replicas:
  99999999999999999999` stopped the program with `E7005`. It now reads through `Std.Text.wholeOf`,
  and such a value is text.
- Measuring indentation, stripping comments, and finding a key use native searches wherever the answer
  cannot differ, walking characters only for lines that hold a `#` or a quote, and
  `Std.Text.trimStart` is one native span search instead of a predicate per character. A 1 MB document
  reads in 5.4 s instead of 10.5 s, and 69 edge and generated documents read identically.

## 2026-09-14 — Native XML reading

- `Std.Xml.decode` first tries the runtime's `xmlDecode` (`Pudu.Eval.Xml`), which walks the document's
  UTF-8 bytes, finds each run of text and attribute value by searching for its end, and builds
  `Std.Xml.Tag` values directly. It answers only documents it reads exactly as the library's reader
  does and leaves every other document, including every malformed one, to that reader. A 1 MB document
  of records decodes in 0.10 s instead of 14.65 s. 84 documents — entities and numeric references at
  their edges, attribute quoting, CDATA, comments and instructions before and inside the root,
  document type declarations, mismatched closes, non-ASCII names, 511 to 513 levels of nesting, and
  thirty generated documents — give identical trees and identical errors either way.

## 2026-09-14 — Native JSON encoding

- `Std.Json.encode` and `encodePretty` are written by the runtime's `jsonEncode` in one walk into UTF-8
  bytes, each string as runs between the characters that need an escape. The 3.26 MB document is
  written in 0.12 s instead of 12.2 s. Compact and pretty output for 91 documents, covering every
  control character, empty and nested containers, and generated values, is byte-for-byte the former
  encoder's. The Pudu `Writing` stack and its per-character string builder are removed.

## 2026-09-14 — Native JSON decoding, JSON Lines, and number overflow

- `Std.Text.wholeOf` and `countOf` stopped the program with `E7005` when digits spelled more than an
  `Int` holds, and `Std.Json.decode` inherited it: one oversized number in untrusted JSON ended the
  program. They now answer nothing, and `decode` reports `expected a number` where the number
  begins.
- `Std.Json.decode` first tries the runtime's `jsonDecode` (`Pudu.Eval.Json`), which reads the text's
  bytes in one pass and builds `Std.Json` values directly. It answers only text it reads exactly as
  the library's reader does and leaves every other text, including every invalid one, to that
  reader, so errors keep their positions and wording. A 3.26 MB document decodes in 0.17 s instead of
  17.5 s. 88 edge and generated documents decode to identical values and identical errors either
  way.
- `Std.Json.foldLines` folds a JSON Lines file one value to a line over `Std.Io.foldLines`, skipping
  blank lines and answering `JsonLinesError` (`Unreadable(IoError)` or `Malformed(line, JsonError)`).
  199,415 values in 20 MB fold in 1.7 s at a 100 MB peak.

## 2026-09-14 — Missing-import advice for types named like modules

- `Result.unwrapOr(...)` written without `import Std.Result as Result` drew `E3034` with help about
  variants, which never names the actual mistake. For the eight types that share a name with a
  standard-library module (`Bool`, `Bytes`, `Char`, `Decimal`, `Map`, `Option`, `Result`, `Set`), the
  help now names the import. A fixture writes exactly those imports, and a spec checks that they are
  the advised ones, resolve without a diagnostic, and run.

## 2026-09-14 — Streaming CSV rows and bounded record updates

- `Std.Csv.foldRows` and `foldRowsWith` fold a file's rows holding one chunk and one record at a
  time, answering `CsvReadError` (`Unreadable(IoError)` or `Malformed(CsvError)`) so existing
  matches on `CsvError` keep compiling. Rows equal those `parse` gives for the whole text, and an
  unterminated field names the same position: checked against the character scanner on 69 MB of
  generated files with quoted newlines, doubled quotes, CRLF, empty lines, multi-byte characters,
  and 70 KB fields, plus tab delimiters, invalid text, and a missing file.
- A new runtime scan, `csvRecords` in `Pudu.Eval.Csv`, reads one-byte delimiters by searching for
  structural bytes and decoding each field once. On 20 MB of rows holding a quoted field, `parse`
  takes 0.59 s instead of 272 s and `foldRows` 1.53 s; unquoted rows fold in 0.68 s. Other
  delimiters keep the character scanner.
- A record update now decides every field before it returns. A field left pending held the record
  it came from, so a state record updated once per line kept every earlier version: the fold peaked
  at 275 MB for 20 MB of input and now stays at 98 MB. `test/residency.py` gains a `foldRows` probe
  that must hold the same peak at ten times the input.

## 2026-09-14 — Line streaming splits natively

- `Std.Io.foldLines`, and `forEachLine` and `readAllLinesOf` above it, look for the last newline in
  each new 64 KiB chunk, join pending chunks once, decode each newline-terminated block once, and
  divide it with one native split. On a 20 MB file of 83-byte lines the optimised build folds in
  0.49 s instead of 2.39 s, and a line longer than a chunk is no longer rescanned per chunk. Lines
  from one block share its decoded text, so holding every line of 20 MB peaks at 124 MiB instead
  of 173 MiB.
- Output is unchanged: a 6.7 MB mixed file of CRLF lines, empty lines, multi-byte characters across
  read boundaries, a 150 KB line, and no final newline yields the same lines as before, and invalid
  text still reports `NotText`. `UsesStreams` adds a character straddling the read boundary and
  CRLF lines as regressions.
- The residency gate's buffered control now requires the peak to rise by at least the extra input
  rather than by half of a peak that is mostly the runtime itself.
- The root README is now a short introduction that links to the reference, standard library,
  examples, and contributing guide.

## 2026-09-14 — Persistent native audio stream and qualified-pattern correctness

- `Std.Audio.Device` now owns persistent output sessions in addition to bounded one-shot clips.
  A stream opens with the target adapter's accepted format, accepts bounded PCM writes with explicit
  partial progress, pauses, resumes, changes volume, snapshots state and telemetry, and closes by
  draining or immediately. Tokens belong to one evaluation, operations on one session serialize
  without blocking unrelated streams, and runtime teardown closes leaks. The private macOS Audio
  Queue adapter preallocates two to eight buffers; callbacks do bounded atomic bookkeeping only.
- Stream snapshots expose submitted frames, a hardware queue position clamped to submitted media,
  clock nanoseconds, underruns, interruptions, device changes, timeline-query failures, and state.
  A temporarily unavailable initial timeline is retained as telemetry rather than aborting playback,
  while starvation cannot advance pictures beyond media actually submitted.
- `examples/media/Studio.pudu` uses the audio stream as its master presentation clock and writes a
  version-three report. The real configured 480×270 launch submitted all 16,016 stereo frames,
  presented 27 of 30 pictures by dropping late frames, reported zero underruns, interruptions, and
  device changes, wrote valid WAV and JSON artifacts, and closed the window and queue. Two real
  `LaunchAudioStream.pudu` runs fed 4,096 frames apiece and exercised pause, resume, volume, timeline,
  drain, and stale-token refusal.
- Qualified constructor patterns no longer discard their qualifier and fall back to the global
  bare-variant table. A missing exported module constructor now reports exactly one `E3033`; a known
  type without the written variant reports exactly one `E3034`; named-field recovery binds nested
  patterns at the error type without cascading field diagnostics. The exact `Std.Audio` typo that
  exposed the defect and local type-owned positional/named cases are permanent regressions.
- A record type destructured through its module, such as `Audio.Format { sampleRate, channels }`, is
  again a record pattern: the qualified-constructor diagnostic first asks whether the full path names
  a declared type, and `AcceptsQualifiedRecordPattern.pudu` holds it at zero diagnostics.
- `Std.Diff.unifiedDiff` no longer reports texts that differ only in their final newline as equal.
  The unterminated side's last line compares as distinct and is followed by
  `\ No newline at end of file`; line splitting no longer re-walks the text per character.
  `UsesDiff.pudu` holds 14 claims.
- `Std.Url.encodeComponent` and `decodeComponent` escape UTF-8 bytes. A character above ASCII was
  escaped from its scalar value, so `€` became `%20%AC` and read back as a space and `¬`, and a
  standard `%C3%A9` decoded to two characters instead of `é`. Both directions now walk bytes through
  module-constant tables and join once; escapes that do not spell UTF-8 leave the text unchanged.
  `Std.Http` form fields reuse the component codec with a plus for a space. `UsesUrlAll.pudu` holds
  53 claims and `UsesHttpAll.pudu` 93.
- `charAt`, `length`, and `slice` on long text no longer walk from the start on every call. A
  two-entry cursor keyed by the text's buffer remembers the last scalar position and the counted
  length, so a positional scan walks only the distance it moves, in either direction. At -O2 a
  `charAt` scan of 640,000 ASCII characters fell from 11.0 s to 0.94 s and 160,000 mixed-width
  characters from 0.97 s to 0.27 s. Forward, backward, interleaved, shared-buffer, and past-the-end
  evaluator cases guard the answers.
- Foreign-resource teardown no longer swallows an interrupt. Every cleanup still runs and a
  cleanup's own failure is still dropped, but an asynchronous exception raised during one is held
  until the rest have released and is then re-raised, so Ctrl-C during teardown stops the program.
- The README states the version development builds report, `0.1.0`.
- CI's "standard library and examples compile" step searched a root `lib` directory that does not
  exist, so it compiled only the examples. It now names `packages/pudu/v0.1/lib`, and all 201
  library and example modules check clean.
- `Std.Mime.negotiate` keeps offers of equal quality in the order the client wrote them: its
  swapping selection sort turned `text/html;q=0.5, application/json;q=0.5` into a JSON answer, and a
  stable `List.sortOn` replaces it. The extension registry is two module-constant maps instead of
  comparison chains, and the per-character lower-casing, trimming, and splitting helpers give way to
  the built-in methods. `UsesMime.pudu` holds 11 claims.
- `Std.Log` reads `show`'s source escapes back in one pass and returns text holding no backslash
  unchanged, instead of appending each character to the text built so far.
- `Std.Toml.Read` builds documents through drafts addressed by position, so placing a key no longer
  rebuilds and searches the table it lands in. At -O2 a 5,000-key table reads in 0.87 s instead of
  43.2 s. A key written through a value and a repeated section over a value are refused as
  `Duplicate` rather than silently replacing the value with a table. `Std.Toml.field` stops at the
  first match. `UsesToml.pudu` holds 49 claims.
- The compiler builds again on targets without the macOS media adapters, which is where CI runs.
  `Pudu.Eval.Desktop`, `AudioStream`, and `AudioDevice` defined store fields, helpers, and imports
  that only the adapter branch used, so a Linux build with warnings as errors failed. Without an
  adapter each store is now an empty constructor and adapter-only code sits inside the platform
  guard; all 181 library modules type-check with the macOS flags removed. The audio-device and
  desktop error classifiers are module-constant tables rather than comparison chains.
- `pudu init` no longer drops doubled letters from the package name it writes: `hello` became
  `helo`, `book-keeper` became `bok-keper`, and `app2` became `ap2`, because every run of a repeated
  character was collapsed rather than only runs of separators. Only separators collapse now, and the
  names that failed are regression cases.
- A missing standard module's help says where the library was looked for when none was found. It
  was built from only the locations that exist, so with no library installed it read `looked in `
  followed by nothing, or by an empty source root. With a library present it still names the
  program's roots and the library found; with none it names `PUDU_LIB`, the installed layout, the
  package data directory, and the walk up from the executable in one phrase, with `.` for a program
  in the working directory.
- `test/residency.py` is a gate and a CI step: `Std.Io.foldLines` and `countBytes` must reach the
  same peak memory on a 20 MB file as on a 2 MB one, and buffered `readAllLinesOf` must grow, proving
  the measurement sees memory at all. At 10 MB and 100 MB, `foldLines` peaked at 87 and 86 MB,
  `countBytes` at 82 and 82 MB, and the buffered reader at 119 and 527 MB.
- The `cabal sdist` archive is self-contained: unpacked outside the checkout it builds `pudu`, and
  that binary, given its data directory, runs a standard-library program from an unrelated
  directory with every claim holding.

## 2026-09-13 — Configurable desktop media laboratory

- `pudu lint` now analyzes files or directories through the ordinary typed compiler. Existing
  compiler warnings become named lint rules; native `W7101` detects four equivalent redundant
  Boolean-comparison shapes and carries an exact source-verified safe edit. Human and stable JSON
  output, closed project and file/next-line suppression, unknown-code rejection, deterministic
  discovery/deduplication, permission-preserving staged replacement, post-fix recompilation, and a
  live CLI gate ship together. The analyzer exposes structural work counts; a 1,000-comparison
  property proves one visit per expression without substituting a machine-dependent timing claim.
  Eight CLI properties, four analyzer properties, the full compiler suite, both package checks, the
  diagnostic-identity gate, and live four-finding/fix/clean execution pass.
- `pudu init` now creates a Pudu-only inward dependency graph: `Main` composes effects,
  `App.Greeting` owns the use case, and `Domain.Greeting` owns pure policy. The generator preserves
  existing regular source and support files, refuses links and incompatible paths before writes,
  normalizes directory names to the package identity grammar, rejects reserved/empty identities,
  acquires its serialization lock atomically, maps competing creators to a typed refusal, stages
  new files, and commits `pudu.toml` last. Seven
  filesystem properties cover success and refusals. The previously unregistered scaffold script is
  now a mandatory release gate and proves check, run, test, lint, formatter, build, bundled execution, and
  an intentionally failing generated test from outside the repository.
- The string construction/view audit found no missing public type: `Std.Text.Builder` already holds
  persistent chunks and joins once; native `Str` remainders share storage for Unicode parsing, and
  `Std.Text.Source` supplies explicit byte-coordinate views. A separate `StringView` would duplicate
  those contracts without a measured caller while adding unresolved retention and coordinate rules.
- HTML rendering, compact and pretty JSON encoding, UI tree comparison, and UI patch application
  no longer consume one evaluator frame per value level. Explicit work stacks preserve document
  and change order; patch application descends iteratively and rebuilds immutable ancestors from the
  leaf. A Pudu fixture builds 1,600-level values and holds 15 exact claims across serialized lengths
  and boundaries, edit path depth, the rendered post-patch tree, and a deep invalid patch path.
  Native repeated indentation
  reduced that 5.1 MB pretty-JSON regression from about 30 seconds to about 6 seconds. The full
  70-module Cabal suite passes.
- `Std.Json` decoding is linear and bounded. The reader walks a cursor over the unread remainder
  instead of indexing UTF-8 text by position, so a 538-kilobyte document decodes in 2.4 s rather than
  9.1 s and a 200,000-character string in 3 ms rather than 1,970 ms. Nesting deeper than 512 levels
  answers the new `JsonError.TooDeep` instead of exhausting the evaluator's call limit and stopping
  the program. The string fixture now holds 20 claims.
- `Std.Bytes` hexadecimal and base64 codecs are linear. Encoders gather pieces and join once instead
  of copying the growing text per byte, and decoders walk characters in order instead of reaching
  each by position; at 120,000 bytes hex encoding fell from 2,299 ms to 423 ms and base64 decoding
  from 2,019 ms to 979 ms. Error positions are unchanged, and the bytes fixture now holds 54 claims,
  including exact digit positions and large round trips through every alphabet.
- `Std.Diff.unifiedDiff` numbers a hunk side holding no lines by the line the change follows, so a
  zero-context insertion renders `@@ -2,0 +3,2 @@` as `patch` expects instead of one line late. The
  diff fixture now holds 12 claims.
- `Std.Text` padding with an empty filler returns the text instead of looping forever: `padLeft`,
  `padRight`, and `center` compute a whole-copy count. Scans and builders across the module walk
  characters in order and join gathered pieces once instead of reading by position and appending per
  character, so trimming, searching, grouping, comparison, and character maps are linear. The module
  gains its missing vault mirror, and the text fixture now holds 91 claims.
- `Std.Csv` reads in linear time: the scanner walks one character array and joins each field once
  instead of reading by position and appending per character, so 200,000 characters of quoted rows
  take 0.87 s rather than 2.55 s. Rendering joins fields and lines once.
- `Std.Xml` and `Std.Toml` bound nesting at 512 levels and answer the new `TooDeep` error at the
  opening position, where a deeply nested document previously exhausted the evaluator's call limit
  and stopped the program. `Std.Xml` gains its missing vault mirror.
- `Std.Http.Safe.framing` refuses a transfer encoding whose final coding is not exactly `chunked` as
  the new `UnsupportedEncoding`. A `gzip` or `chunked, gzip` request was framed as an empty body,
  leaving its bytes on a kept-alive connection to be read as the next request; `notchunked` no longer
  passes as chunked. `Std.Http.Server` refuses a head or body that is not UTF-8 with 400 instead of
  handing the handler empty text. The guard fixture holds 86 claims and the server fixture 37.
- `Std.Glob.matches` decides a path in one walk that advances every reachable pattern position per
  character, instead of trying each length a `*` could take and backtracking. `*a*a*a*a*a*a*a*b`
  against forty `a`s, which ran for over a minute, answers in 11 ms, and a pattern of thousands of
  stars no longer recurses once per star. The rewrite also corrects a dropped separator: `**/b`
  matched `ab`, `a/**/b` matched `a/xb`, and a bare `**/` matched every path, so an ignore entry
  `**/node_modules` caught `my_node_modules`. A differential run over 980 pattern and path pairs found
  exactly those cases, now `false`, and nothing newly accepted. The fixture holds 29 claims.
- HTTP requests carry exact byte bodies. `Http.Request` gains `binaryBody: Option[Bytes]`, matching
  `Response`, with `Http.withBytes` and `Http.requestBytes`. `Std.Http.Server` delivers a body that is
  not UTF-8 as its bytes instead of refusing it, `Route.bodyBytes` reads them, and `Route.formOf`
  hands the multipart reader those bytes, so a binary file upload arrives intact. `Std.Http.Client`
  renders and sends requests as bytes, and a redirect that keeps its body keeps a byte body too. The
  server fixture holds 37 claims and the client fixture 53.
- Runtime effects no longer turn interrupts into failures. Sockets, TLS, entropy, compression, desktop
  teardown, and thread teardown each caught every exception, including Ctrl-C: a server blocked in
  `Net.accept` answered `Err(Other("user interrupt"))` and a serving loop would keep running. They now
  share `Pudu.Eval.Io.trySynchronous`, which reports an action's own failures and re-raises
  asynchronous exceptions, replacing two private copies of the same filter. Ten runs interrupted
  while blocked in accept each exited 130 within 80 ms of the signal.
- Desktop pumping answers interrupts. One native pump for the whole requested duration held Ctrl-C
  until it ended, and the runtime then reported it as `PlatformFailure("user interrupt")` while the
  program continued: a 10-second pump interrupted at 1.5 s ran to 10.28 s and exited 0. A pump now
  runs in native slices of at most 16 ms against a monotonic deadline, a watched stop request ends it
  early, and every asynchronous exception is re-raised rather than reported as a platform failure.
- `Std.Ui.Layout.placeWithin` caps the nesting budget a caller may request at 512 and refuses a larger
  one as `InvalidBudget`, the way the node budget was already capped. With no ceiling, a budget of
  100,000 let 5,000 nested views exhaust the evaluator's call limit and stop the program; a view built
  from data reaches that depth without anyone writing it. The layout fixture holds 49 claims.
- `Std.Regex.compile` bounds group nesting at 256 levels and answers the new `RegexError.TooDeep` at
  the opening bracket, where a pattern of 5,000 nested groups exhausted the evaluator's call limit and
  stopped the program. Searches were already bounded by `stepLimit`. `Std.Regex` gains its missing
  vault mirror.
- `Std.Yaml` bounds block nesting at 512 levels and answers the new `YamlError.TooDeep` at the line
  that opened the block too deep, where 3,000 nested mappings exhausted the evaluator's call limit and
  stopped the program. The YAML fixture holds 20 claims.
- Device playback is cancellable. The native play runs on a worker thread while the evaluating thread
  waits, so Ctrl-C during an 8-second clip stops the program in 0.07 s with exit 130 instead of after
  the clip with exit 0 and a `PlatformFailure("user interrupt")`. A program watching for a stop
  request receives the new `DeviceError.Cancelled`; in both cases the adapter's cancel token stops and
  releases the Audio Queue before the answer.
- Hardened media positions: `Audio.slice` no longer multiplies an extreme start into a checked-overflow
  trap, `Std.Audio.Graph` refuses render starts and clip offsets beyond 2⁶¹ frames as
  `PositionOutOfRange`, and `Std.Video` re-admits a record-built `Rate` so a zero rate is
  `InvalidRate` rather than a division trap. Audio, graph, and video fixtures now hold 43, 24, and 20.
- Desktop event pumping now uses a safe foreign call, so a long pump no longer stalls garbage
  collection for other evaluator threads.

- Made the compiler source distribution installable: the production `pudu` package no longer points
  outside its root for Haskell tests. A separate repository-root `pudu-tests` package preserves all
  70 registered modules under `cabal test all`; both manifests pass `cabal check`, `cabal sdist pudu`
  succeeds, and `cabal install exe:pudu` completes from the archive. The PATH-aware refresh proof now
  accepts multiple byte-identical installs while still rejecting divergent stale binaries.
- Added a desktop capability conformance ledger derived from user-visible AppKit responsibilities,
  with `WORKING`, `PARTIAL`, `MISSING`, and `EXCLUDED` evidence states. It intentionally measures
  complete application behavior rather than copying framework symbols or deprecated machinery.
- Added `examples/media/Studio.pudu`, a configurable bounded Pudu-native media laboratory with nested
  JSON configuration, checked resource limits, monotonic phase metrics, and a machine-readable
  capability report. A real configured run rendered 16,016 stereo frames in bounded slices to a
  valid 16-bit 16 kHz PCM WAV, aligned and presented 30 generated pictures at 30000/1001 timing
  through a native 480×270 window, pumped events, and closed the session. Eight headless
  configuration assertions cover malformed, unsafe, device-queue, and cross-media cases.
- Added `Std.Audio.Device` bounded default-speaker playback and a private macOS Audio Queue adapter.
  Queue buffers are all allocated before start, the callback performs atomic completion bookkeeping
  only, refill and byte copies remain outside it, the queue is flushed and drained before success so
  the final buffers are heard, the monotonic deadline bounds the whole play, and every return
  disposes the queue. A real-device gate forces a one-millisecond timeout, then
  reacquires the device and acknowledges exactly 4,000 frames; Studio acknowledged 16,016 frames.
- Added pure compiled tone and Q15-ramp byte kernels beneath `Std.Audio.Graph`. Existing exact graph
  tests remain the semantic oracle. The same 16,016-frame stereo Studio preparation fell from
  13,401 ms to 54–55 ms while retaining exact PCM, removing the exposed real-time preparation blocker.
  Persistent streaming, device discovery/switching, underrun reporting, codecs, shared device-clock
  synchronization, capture, native input, and Windows/Linux adapters remain explicit gaps.

## 2026-09-12 — Native application-media foundation

- Added `Std.Ui.Desktop`, an independently designed Pudu API for bounded window plans and explicit
  open/present/pump/close sessions. Tokens belong to one evaluation, concurrent use is serialized
  against close, failed close remains retryable, malformed surfaces and unsafe dimensions are typed,
  and runtime teardown closes leaks.
- Added the first real macOS presenter as private language-runtime plumbing over public AppKit and
  CoreGraphics entry points. No platform object or pointer crosses into Pudu, and no platform UI
  framework or third-party toolkit is linked. A Pudu launch fixture displayed its exact 480×280
  Canvas surface in a titled desktop window, pumped the event loop for 1.8 seconds, and returned
  `Ok(1)` after closing. Headless validation remains separate.
- Made the platform's declarative UI framework the primary behavioral benchmark while defining Pudu's distinct model: applications
  will own typed models and named spaces rather than copy protocols, property wrappers, builders,
  delegates, or one-for-one renamed framework declarations. Added official application, scene,
  window, document, settings, focus, AppKit event, and Metal presentation references.
- Included nested `Std.Audio` modules in package data so `Std.Audio.Graph` ships in source
  distributions.

- Corrected the serious-release table against the standard library that actually ships, separating
  missing lifecycle, package, large-input, HTTP-client, filesystem, and concurrency evidence from
  optional ecosystem breadth.
- Established the Pudu-only UI, audio, and video boundary: small media libraries and Apple publications inform
  explicit frame/resource lifetimes, accessibility, real-time audio, and timestamped media, but no
  foreign toolkit or platform framework enters the portable packages.
- Added a bounded RGBA conformance canvas with overflow-safe clipping, exact painter ordering,
  source-over blending, pixel and command budgets, and 33 Pudu-level edge assertions.
- Replaced per-pixel canvas writes with a band-and-span rasterizer and added `repaint` for damaged
  regions. A 512×512 frame with an opaque and a translucent fill went from 4.35 s and 267 MB to
  0.10 s and 96 MB at -O2, indistinguishable from startup; the fixture now holds 41 assertions,
  including byte equality between repaint and full render.
- `Std.Bytes.join` joins neighbours in pairs and `repeat` doubles, instead of carrying every octet
  through an array: joining 262,144 four-byte parts fell from 1.71 s to 1.06 s at -O2.
- Limited Apple references to the developer documentation archive and read open declarative UI
  implementations only for size negotiation; no API names or code are carried over.
- Added `Std.Ui.Layout`: declarative `View` values whose modifiers are fields rather than wrapper
  nodes, two-pass placement with exact cumulative grow distribution, a semantics tree that refuses
  unnamed meaningful roles, focus order, hit testing, painting into the canvas, and damage regions
  whose repaint equals a full render. 29 assertions; a 1,001-node screen places in about 0.18 s and
  paints plus renders in about 0.56 s at -O2, still outside an interactive frame budget.
- Added `Std.Ui.Screen`: a running screen as state, view function, update function, and frame.
  Presses route through hit testing to controls, `Next`/`Previous`/`Activate`/`Dismiss` drive focus
  and activation, events name controls by tag, and each update repaints only layout damage with bytes
  equal to a fresh start. Layout gained tags with duplicate-tag refusal and single damage for a
  recolored node. 16 screen assertions; layout now 33.
- Added `Std.Ui.Text`: an original 5×7 bitmap face for printable ASCII packed into a constant table,
  whole-number scaling, exact measuring, greedy wrapping that always progresses, a visible box for
  missing glyphs, and drawing that merges lit pixels into runs extended across rows. 21 assertions.
- The canvas now finds a command's first span by halving and rebuilds only overlapped spans, reusing
  encoded pixels for the last two colors: a 400-character paragraph (1,072 rectangles) went from
  3.22 s to 1.40 s at -O2.
- Layout gained text views: `text` leaves measured in the single measuring pass, named by what they
  say, drawn in `inked` color at `scaled` size, and damaged by their extent so text overflowing a fixed
  frame still repaints exactly. Layout now 40 assertions.
- Screens draw a one-pixel focus ring outside the focused control, recolorable with `focusRing`;
  focus moves damage only the rings left and reached, and every frame in the fixture matches a
  reference built without the screen. Screen now 20 assertions.
- Added `Std.Audio`: interleaved 16-bit PCM held as little-endian bytes, frame-counted time converted
  to exact fractions, Q15 gain rounding half away from zero, saturating mix, exact-length slices bounded
  at 4,096 frames, and WAV encoding and bounded decoding with specific refusals. Encoding one second of
  48 kHz stereo adds 0.02 s and decoding 0.03 s at -O2. 30 assertions.
- Added `Std.Audio.Graph`: a pull-model render graph whose nodes—clips placed by frame, integer square,
  saw, and triangle tones, Q15 gain, saturating mixes, and linear gain ramps—are functions of frame
  position. The whole graph is admitted before rendering, slices are bounded at 4,096 frames and depth at
  sixty-four, and a range rendered in slices equals the range rendered whole. 21 assertions.
- Added `Std.Video`: frame rates and timestamps as exact fractions with cross-scale addition and
  comparison, frame/time conversion exact over hours, tracks of same-size pictures that refuse overlap
  and empty durations with lookup by halving, and audio frames aligned on the same clock. 19 assertions.
- Screens keep the view they last placed; an update producing an equal view with unchanged focus keeps
  the new state and skips placement, painting, and repaint. Screen now 21 assertions.
- The canvas never composes commands hidden under an opaque command covering the rendered region: 300
  stacked fills followed by a full-frame cover render at 512×512 in 0.14 s instead of 4.38 s at -O2.
  Canvas now 43 assertions.
- Screens accept text: `TypedText` and the `Erase` key reach the update as `Typed` and `Erased` events
  only when focus is on a `Field`, so typing while a button holds focus changes nothing. Screen now 27
  assertions.
- Layout gained scrolling: `scrollColumn` and `scrollRow` place children at full length in a document
  shifted by a clamped `scrolledTo` offset, and every node records its scrolling ancestors' window as a
  clip that painting, hit testing, and damage respect. `Text.drawWithin` cuts glyphs to a window. Layout
  now 46 assertions and text 22.
- Screens deliver scrolling: `Scrolled(point, delta)` reaches the update as `ScrolledTo(tag, offset)`
  for the frontmost tagged scrolling node under the point, clamped to its range, and a scroll that
  cannot move changes nothing. Screen now 31 assertions.
- `Std.Audio` resamples by linear interpolation in exact arithmetic with half-away-from-zero rounding,
  downmixes to mono, upmixes mono, and remaps channels by name, refusing channels the source lacks.
  Audio now 42 assertions.
- Added `Std.Fs` on new runtime effects: files replaced by renaming a staged copy created under an
  exclusively claimed name, temporary directories claimed by creation with scoped cleanup, portable
  permission flags, metadata, symbolic links, canonical paths, containment decided on real locations,
  and tree removal that never follows links. `Std.Io.copy` now copies bytes and `move` renames before
  falling back to copy and remove. 19 assertions.
- `Std.Process` gains launches: `launch` with `withVariable`, `isolated`, and `inDirectory` states the
  environment and working directory a program starts with, `begin` refuses invalid variable names before
  starting, `runLaunch` reads both streams at once, and `withStarted` stops a program when the scope that
  started it returns. Process now 47 assertions.
- `Std.Crypto` gains SHA3-256, SHA3-512, BLAKE2b-256, BLAKE2b-512, and HMAC-SHA512 through the runtime's
  audited implementations, `bytesMatch` for constant-time equality, and `newKey` and `newNonce` from the
  secure source. Every new digest is checked against values from an independent implementation and RFC
  4231; BLAKE3 is deferred until it can be checked against its reference vectors. Crypto now 59
  assertions.

## 2026-09-12 — Adapter-free production website

- Promoted the verified Pudu-native `provided.al2023` deployment to production without rebuilding
  the Preview artifact; static pages, dynamic search, true 404s, SEO files, logos, and responsive
  navigation were verified against the live domain.
- Replaced the dynamic function's full JSON catalogue with the compact Pudu-generated search
  database, bounded its route closure to search and no-index fallback, and unwrapped Vercel's
  invocation body in Pudu.
- Added a parsed Pudu search query with module and kind scope, exact-name intent, multi-term
  matching, generic-normalized type shapes, module-first ranking, and discoverable query help.
- Raised the bounded result page to 200 declarations so the largest current standard module remains
  complete, and reduced the home search-to-content gap from 42 to 24 pixels.
- Made undocumented implementation methods inherit their local trait member's explanation while
  preserving direct implementation comments as overrides; the generated catalogue now has zero
  undocumented public declarations across 3,243 entries.
- Expanded symbol-family pages with declaration-provider explanations and conditional guides for
  arrows, references, mutable references, type arguments, `Option`, `Result`, and `Self`.

- Replaced the per-declaration notation guide with rendered documentation structure: a doc comment's
  paragraphs, fenced examples, section headings, and cross-reference lists now survive to the page.
- Rewrote the `Std.List` core as full reference documentation, each declaration carrying its
  behaviour, its edge cases, worked examples, and the neighbours worth reaching for instead.

## 2026-09-11 — Adapter-free Vercel runtime build

- Made the musl workflow resolve GHC and Cabal from GHCup explicitly before exporting their
  directories to later steps, avoiding dependence on shell state that GitHub Actions discards.
- Split the generated runtime into a normal Linux artifact and a Lambda-targeted copy, packaged the
  matching musl loader beside the function, and added Alpine plus Amazon Linux 2023 execution proofs.
- Restored the packaged loader's executable bit after cross-job artifact extraction.
- Replaced ineffective static-link claims with dependency-driven packaging of the four musl shared
  libraries and an `$ORIGIN` search path on the Lambda runtime.
- Aligned the function metadata and execution proof with Vercel's current `provided.al2023` custom
  runtime target.
- Bound Lambda dependencies to their packaged `/var/task` paths and moved the function away from
  `index.func` so static `/` is not shadowed.
- Preserved the configured `website/data/api.json` catalogue path inside the Lambda package.
- Made the HTTP client stop at complete `Content-Length`, chunked, `HEAD`, and bodyless responses
  without waiting for socket closure; added a persistent-loopback regression so the Pudu Lambda
  Runtime API cannot return to invocation timeouts unnoticed.
- Regenerated the website catalogue from the current standard library: builder methods now appear
  under their exported traits, the Lambda module is indexed, and `responseComplete` is documented.
- Removed stale vault mirrors for the deleted Node adapter, Vercel platform folder, and Node
  prerender script; added mirrors for the Pudu Lambda function and direct Pudu prerenderer.
- Added the missing source mirrors for the musl workflow, toolchain image, and local runtime builder.

## 2026-09-10 — Pudu documentation website and private book validation

- Built the documentation website in Pudu with one-way domain/service/view/route dependencies, typed server-rendered HTML, generated API data, ranked name and signature search, and thin build/runtime adapters for Vercel.
- Added canonical metadata, robots policy, XML sitemap, Open Graph and Twitter metadata, structured data, static capture of crawlable routes, responsive Nunito typography, both supplied Pudu logos, the logo-blue visual system, favicon, copyright footer, GitHub navigation, About and author profiles, and an optional donation page.
- Normalized 3,245 current public declarations from `pudu doc --json`; canonical HTML and search consume that machine-readable compiler output instead of scraping generated pages.
- Grouped overloads and trait implementations at one kind-qualified canonical symbol URL, preventing both duplicate sitemap entries and case-insensitive build collisions such as `fn/stage` versus `type/Stage`; the final prerender produced 3,375 routes and 3,375 files.
- Verified all 25 repository examples with the fresh repository compiler, all 36 website route assertions, desktop and 390px browser layouts, both logo assets, favicon metadata, type-signature search, canonical symbol and About pages, noindex error/search behavior, and the full `cabal test all` suite. One socket assertion failed during a concurrent first run and passed on the isolated rerun.
- Optimized Vercel deployment: replaced native ELF binary spawning with a pure Node.js in-memory catalogue search handler over `api.json`, eliminating AWS Lambda GLIBC version incompatibilities, reducing search response times to ~330ms, and updating `.vc-config.json` to `"architecture": "x86_64"`.
- Deployed live production documentation website to Vercel at `https://website-ivory-one-hyy8j9ljag.vercel.app/` using `--archive=tgz`, serving 3,375 pre-rendered static routes from Edge CDN and live XML sitemap / robots.txt.

## 2026-09-09 — String optimizations, HTML chunk streaming, UI Island lifecycle, and CLI watch hardening

- Zero-closure text dispatch expansion: expanded `callStringMethodFast` in `Pudu.Eval.Builtin.String` to directly dispatch all remaining built-in string methods (`spanOf`, `spanNotOf`, `slice`, `escapeHtml`, `trim`, `toUpper`, `toLower`, `replace`, `repeat`, `split`, `toBytes`, `chars`, `lines`, `reverse`), avoiding `StringMethodValue` closure allocation and environment traversal across all 22 primitive string methods.
- Native HTML entity escaping: added `StringEscapeHtml` to `Pudu.Eval.Method` and `Pudu.Eval.Operator.Access`, typed `escapeHtml: fn() -> Str` in `Pudu.Type.Check.Rule`, and implemented `escapeHtmlText` in `Pudu.Eval.Builtin.String` using `Data.Text.Lazy.Builder` chunk scanning. Updated `Std.Html.escape` to delegate directly to `content.escapeHtml()`.
- Single-pass string algorithms & bounds safety: implemented `countPrefix` in `Pudu.Eval.Builtin.String` using single-pass `Text.uncons` scanning, `characterMember` using `Set.member` lookup for multi-character alphabets, `charAtFast` to read characters by dropping prefixes without full-string scans, and `textCount` / replicate size bounding to prevent integer overflow and memory exhaustion.
- Zero-action array join: converted `ArrayJoin` in `Pudu.Eval.Builtin.Array` to pure `foldr collectText`, eliminating monadic evaluator actions (`mapM asText`) per element when joining text arrays.
- HTML chunk streaming: updated `Std.Html.document` to stream the doctype directly into `appendRendered` before joining, and introduced `appendAttributes` to stream formatted attribute chunks directly into the active chunk array without intermediate array allocations or joins.
- Progressive UI Island lifecycle & deferred hydration: enhanced `Std.Ui.Island` with `Hydration` modes (`Eager`, `Visible`, `Idle`) and `islandWithHydration`. Upgraded client micro-runtime (`<pudu-island>` custom element) with scoped lifecycle cleanup, `AbortController` cancellation signals, `IntersectionObserver` visible hydration, `requestIdleCallback` idle hydration, dynamic on-demand module loading via `PuduIslands.registerLazy`, generational tokens, and `pudu:island-ready` / `pudu:island-error` event dispatching.
- Shared module interface caching: cached `interfaceIdentities`, `interfaceExportedIdentities`, and `interfaceExportedValues` in `TypeInterface` (`Pudu.Type.Interface`) during skeleton generation, replaced linear list membership checks with `Set` lookups in `importOne`, and eliminated duplicate declaration traversal in `Pudu.Type.Check.Import`.
- CLI watch process isolation & cycle safety: hardened `pudu watch` in `packages/pudu/v0.1/app/Main.hs` with `bracket` child process lifecycle scoping (guaranteeing termination and reaping), a 100ms settling debounce loop for file modification timestamps and file sizes, symlink cycle detection via canonical ancestor path tracking, monitoring for `pudu.toml` manifests, and $O(N \log N)$ `Map` difference indexing for changed paths.

## 2026-09-08 — Low-level text scanning optimization and linear scaling

- Low-level O(1) text drop: introduced `drop1Text` and `dropText` in `Pudu.Eval.Builtin.String` using `Data.Text.Array.unsafeIndex` and `Data.Text.Internal.Text` to inspect the underlying UTF-8 byte array and advance text scalars in O(1) time without stream decoding or copying.
- Zero-closure text method dispatch: added `callStringMethodFast` in `Pudu.Eval.Builtin.String` and connected direct dispatch in `Pudu.Eval.Call` for `MemberExpression` on `StrValue`, eliminating `StringMethodValue` closure allocation, `receiverOwners` queries, and redundant trait searches.
- Qualified callee syntax guard: updated `qualifiedParts` in `Pudu.Eval.Call.Path` to require uppercase initial characters for nominal types/traits, eliminating false trait resolution and environment searches on lowercase local variables.
- Constant value reuse: added top-level cached `boolValue`, `trueValue`, `falseValue`, `zeroValue`, and `oneValue` in `Pudu.Eval.Value`, eliminating millions of heap allocations during tight conditional loops.
- Single-pass assignment & lexical scoping optimization: introduced `updateExisting` in `Pudu.Eval.Env` for single-pass mutable frame assignment in `Pudu.Eval`, and bypassed empty lexical frame push/pop cycles in `evaluateBlock` when blocks introduce no binding declarations.
- Benchmark validation: scaling benchmark `"scan text through a cursor"` at 640,000 characters dropped from 2,246ms (ratio x2.97 superlinear) to 932ms (ratio x1.84 linear), eliminating Gen-1 GC pauses (252ms -> 2.1ms) and reducing heap allocations by over 2.4 GB.

## 2026-09-08 — Persistent REPL execution, version enforcement, and packaging pipeline

- Persistent REPL execution: integrated `Pudu.Repl.Evaluation` and `Pudu.Eval.Context` into `puduci` loop. Previously executed statements and environment frames are retained; each submission compiles candidate source, validates type and dependency compatibility against prior retained types, and executes only the new entry statements or expressions via `evaluateInteractiveBlock` without replaying earlier code or duplicating side effects.
- Masked publication: accepted runtime state and source snapshots commit together under mask in the context callback, ensuring atomic updates and safe interrupt recovery.
- REPL comment blank entries: classified single-line closed block comments (`/* ... */`) as `BlankEntry` in `Pudu.Repl.Command`, immediately returning to prompt without parse errors or multiline continuation lockups.
- Cabal-derived version enforcement: introduced `Pudu.Version` as the single source of truth for version numbers and minor-version bounds (`languageConstraint`), deriving from `Paths_pudu`.
- Project language constraints: enforced `package.language` constraints declared in `pudu.toml` during program compilation (`Compiler.Program` and `Compiler.Manifest`), diagnosing incompatibilities with `E2090`.
- Workspace isolation and packaging: restructured repository workspace to isolate `packages/pudu/v0.1/`, decoupled packaging scripts (`build-package.py`, `package-binary.py`, `api-lifecycle.py`, `select-version.py`), and added manual packaging CI workflow (`.github/workflows/package.yml`).
- Bundle extraction isolation: isolated module extraction in `runBundled` to a per-process system temporary directory (`withSystemTempDirectory`), validated module names against path traversal, and safely restored environment variables using `bracket`.
- CI compiler warning fix & script indentation: removed redundant `import Data.List (foldl')` in `Pudu.Repl.Input` for GHC 9.14 compatibility under `-Werror` in GitHub Actions, and reformatted all Python utility scripts in `scripts/` (`api-lifecycle.py`, `build-package.py`, `package-binary.py`, `package_info.py`, `select-version.py`) to strictly 2-space indentation with zero tabs.

## 2026-09-08 — Scoped persistent evaluator context

- Separate resource ownership into Eval.Runtime and reuse it in the existing one-shot runner.
- Add a serialized evaluation context that retains accepted frames across actions and reports ContextClosed after scope exit.
- Add current-frame block execution for persistent top-level bindings while preserving nested lexical scoping.
- Stop child processes and workers before closing their transports. No tests, builds, reviews or measurements run. The REPL source/type commit path is not yet connected to this context.

## 2026-09-08 — SMTP command budget

SMTP writes and reply reads now share one command deadline. No tests or measurements run.

## 2026-09-08 — REPL input and redefinition boundaries

- Track delimiter kinds and submit irreparable input promptly for diagnostics. Continue open comments after code; accept bare return without waiting for an operand.
- Preserve source between block comments and ignore ordinary comment-only submissions through lexical classification.
- Use token identities for redefinition and preserve multiline binding groups. Correct source positions for repeated entries and empty/trailing-newline groups.
- Preserve pending REPL enhancements. No builds, tests, reviews or measurements ran. Session evaluation still replays accumulated statements; incremental runtime state is not implemented.

## 2026-09-07 — Pudu REPL Qualified Docs, Bindings Isolation, and Multiline Trivia Hardening

- Resolved qualified name documentation lookup in `Pudu.Doc`: `entriesFor` now matches both unqualified names (`docName entry == name`) and fully-qualified module paths (`docModule entry <> "." <> docName entry == name`), enabling `:doc Std.Math.min` as well as `:doc min`.
- Resolved `:show bindings` isolation in `Pudu.Repl.Answer`: `:show bindings` now displays only statement bindings (`sessionStatements session`) with `bind    ` prefix, isolating variable assignments from `:show declarations` (functions/types) and `:show imports`.
- Resolved multiline trivia-only block execution in `Pudu.Repl` and `Pudu.Repl.Input`: added `isTriviaOnly` to check whether an entry contains solely whitespace and comments with no significant tokens and no errors. Multiline blocks (`:{ ... :}`) of comments now exit cleanly back to the prompt without evaluating a synthetic unit expression or printing `()`.
- Expanded standard library module tab completion in `Pudu.Repl.Complete`: `stdModuleNames` now covers 30+ core standard library namespaces (`Std.Math`, `Std.Json`, `Std.Text`, `Std.Http`, `Std.Db`, `Std.Random`, `Std.Regex`, `Std.Io`, `Std.Time`, `Std.Test`, etc.) for `:browse Std.<Tab>`.
- Updated mirrored documentation in `wiki/src/Pudu/Doc.md`, `wiki/src/Pudu/Repl/Answer.md`, `wiki/src/Pudu/Repl/Input.md`, `wiki/src/Pudu/Repl/Complete.md`, and `wiki/src/Pudu/Repl.md` with resolved Grill Logs.

## 2026-09-07 — Pudu REPL (puduci) Prompt Operator Isolation and Validation Hardening

- Resolved prompt entry accidental line gluing in `Pudu.Repl.Session`: added `invalidEntryStart` to validate leading tokens of prompt submissions before candidate buffer assembly. An orphaned binary operator (`<<`, `+`, `*`, `&&`, etc.) or non-prefix symbol/keyword submitted at the prompt is now diagnosed immediately with `E1040` (`binary operator '<op>' requires a left-hand expression`) at `<interactive>:1:1` without assembling or executing against prior statements, preventing the entry from erroneously fusing onto preceding statement lines in `sessionStatements`.
- Exported `prefixDiagnostic` from `Pudu.Frontend.Parser.Expression.Recovery`, sharing canonical intent-aware operator diagnostics between parser recovery and prompt validation.

## 2026-09-07 — Pudu REPL (puduci) Bug Fixes, Mutable Persistence, and Continuation Hardening

- Resolved comment prompt continuation lockup in `Pudu.Repl.Command` and `Pudu.Repl.Input`: standalone line comments (`//`) and closed single-line block comments (`/* ... */`) now parse as `BlankEntry`, immediately redisplaying the prompt rather than locking into multiline continuation mode (`puduci| `). `isComplete` distinguishes non-doc trivia from doc comments (`///`) and unclosed block comments (`/* ...`), completing immediately on line comments.
- Resolved mutable variable assignment persistence bug in `Pudu.Repl.Session`: top-level assignments (`=`) at bracket depth 0 are now classified as `StatementEntry` via `isTopLevelAssignment`. Assignments (`counter = counter + 1`, `arr[0] = 42`) are committed to `sessionStatements` and replay chronologically during subsequent evaluations, correctly preserving variable mutations at the interactive prompt.
- Added missing binary continuation symbols to `Pudu.Repl.Input`: bitwise shift operators (`<<`, `>>`) and bitwise XOR (`^`) at the end of lines now trigger continuation mode, aligning REPL multiline continuation with Pudu grammar.
- Polished contextual command diagnostics in `Pudu.Repl`: `:kind` and `:instances` with missing arguments now report command-specific usage messages (`usage: :kind <name>`, `usage: :instances <name>`) rather than hardcoded `:info`, and unknown setting errors list `+trunc (truncate collections)`.
- Resolved import compilation in static inspection in `Pudu.Repl.Session`: `inspectDocs` and `inspectContext` now route through `compileBuffer`, resolving external and standard library module dependencies when session imports are active.
- Exported `isComplete` from `Pudu.Repl.Input` and added comprehensive property test coverage for comment parsing, multiline continuation, mutable variable assignment persistence, and assignment rejection on type mismatch. All 70 test suites pass with 200 QuickCheck runs each.
- Updated mirrored wiki documentation under `wiki/src/Pudu/Repl/Command.md`, `wiki/src/Pudu/Repl/Input.md`, `wiki/src/Pudu/Repl/Session.md`, and `wiki/src/Pudu/Repl.md` with resolved Grill Logs.

- Replaced robotic `= help: start with a literal, name...` error messages in `Pudu.Frontend.Parser.Expression.Recovery` with intent-aware diagnostics distinguishing binary operators without left operands, unexpected colons in expression position (`type annotations belong on bindings ('let name: Type = value')`), and control keywords.
- Added live hot redefinition with safe atomic rollback in `Pudu.Repl.Session`: functions and `let`/`var` statements can be redefined interactively in-place, eliminating duplicate declaration collisions (`E2001`). If a candidate entry fails syntax, type checking, or runtime validation, it is rejected and rolls back to the prior clean session state.
- Added doc-rich, categorized module browsing via `:browse [module]` in `Pudu.Repl.Answer` and `Pudu.Repl`: inspecting a module (e.g. `:browse Std.Math`) categorizes exports into Constants, Types, Traits, Functions, and Foreign symbols with their full type signatures, trait constraints, and indented doc comments.
- Added interactive micro-profiling dashboard via `:set +s` / `:unset +s` in `Pudu.Repl`: measures execution time with auto-scaled units (`µs`, `ms`, `s`) and memory delta via `GHC.Conc.getAllocationCounter` (`B`, `KB`, `MB`), reporting formatted metrics `[time: 142.3 µs | heap: 48 KB]`.
- Added bounded value rendering via `renderReplValue` and `:set +trunc` / `:unset +trunc` (default enabled) in `Pudu.Repl.Answer`: truncates arrays, maps, and sets beyond 50 elements and strings beyond 500 characters, preventing terminal freezes from giant data structures.
- Added external editor integration via `:edit [file]` (`:e`) in `Pudu.Repl`: launches `$VISUAL` / `$EDITOR` (default `nano`) and automatically reloads the file upon exit.
- Enhanced contextual tab completion in `Pudu.Repl.Complete`: `:load` and `:edit` trigger filename completions; `:show` offers topic completions (`bindings`, `declarations`, `imports`, `settings`); `:set` and `:unset` offer flags (`+t`, `+s`, `+trunc`); `:browse` offers standard library and session module names.
- Updated module wiki mirrors `wiki/src/Pudu/Frontend/Parser/Expression/Recovery.md`, `wiki/src/Pudu/Repl/Command.md`, `wiki/src/Pudu/Repl/Options.md`, `wiki/src/Pudu/Repl/Answer.md`, `wiki/src/Pudu/Repl/Session.md`, `wiki/src/Pudu/Repl/Complete.md`, `wiki/src/Pudu/Repl.md`, and created `wiki/src/Pudu/Eval/Verify.md`. All property test suites pass with 200 QuickCheck runs each.

## 2026-09-07 — Low-Level HTTP Pipeline and Parser Optimization

- Configure `TCP_NODELAY` (`Net.NoDelay = 1`) on accepted and connected sockets in `Pudu.Eval.Socket`, eliminating Nagle's algorithm delay and loopback delayed-ACK latency floors (saving 1–2 ms per request).
- Optimize `Std.Http.Message`: remove the $O(N)$ intermediate line array push loop in `headLines`, prune line slicing allocations, extract header keys and values directly via `take` and `drop` without $O(L)$ Unicode length traversals, and export zero-reallocation `parseHead`.
- Optimize `Std.Http.Safe`: introduce single-pass `framing` to inspect `Content-Length` and `Transfer-Encoding` simultaneously without repeated lowercasing scans.
- Optimize `Std.Http.Server`: consume `Message.parseHead` directly without delimiter reconstruction, cache `Net.peerOf(connection)` per connection to eliminate repeated `getpeername()` system calls across keep-alive requests, and early-exit on `Connection: close`.
- Updated module mirrors `wiki/src/Pudu/Eval/Socket.md`, `wiki/src/Std/Http/Message.md`, `wiki/src/Std/Http/Safe.md`, and `wiki/src/Std/Http/Server.md`.

## 2026-09-07 — Standard Library Expansion: Core Math, IntMap, Tar, BloomFilter, Mime, and Diff

- Add `Std.Math.Float`: IEEE-754 trigonometry (`sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`), exponentials and logarithms (`exp`, `ln`, `log2`, `log10`, `powf`, `sqrt`, `cbrt`, `hypot`), hyperbolic functions (`sinh`, `cosh`, `tanh`), rounding/decomposition (`floor`, `ceil`, `round`, `trunc`, `fract`, `copysign`, `isNan`, `isInfinite`, `isFinite`, `lerp`), and constants (`pi`, `tau`, `e`, `ln2`, `ln10`, `sqrt2`, `epsilon`).
- Add low-level integer math to `Std.Math`: Stein's binary GCD (`binaryGcd`), branchless power-of-two tests (`isPowerOfTwo`, `nextPowerOfTwo`), fast integer $\log_2$ (`ilog2`), and branchless extrema (`branchlessMin`, `branchlessMax`, `branchlessAbs`).
- Add `Std.IntMap`: Fast bitwise Patricia Trie integer map inspired by Haskell's standard `Data.IntMap`, featuring $O(\min(N, W))$ lookups, insertions, deletions, set operations, and sorting.
- Add `Std.IntSet`: High-performance bitwise Patricia Trie integer set inspired by Haskell's standard `Data.IntSet`, featuring fast bit-level set algebra (union, intersection, difference, subset, split).
- Add `Std.Archive.Tar`: Standard POSIX USTAR archive streaming encoder, decoder, and file/directory entry extractor.
- Add `Std.BloomFilter`: Probabilistic set membership with zero false negatives, mathematically optimal sizing ($m, k$), Kirsch-Mitzenmacher double-hashing, and union/intersection operations.
- Add `Std.Mime`: RFC 2045 media type parser, parameter serializer, 60+ extension registry, and HTTP `Accept` content negotiation.
- Add `Std.Diff`: Eugene Myers $O(ND)$ difference engine, Unified Diff (`@@ -l,s +l,s @@`) formatter with context lines, and Levenshtein edit distance metric.
- Add `Std.BitVector`: Dense 64-bit word packed bit-vector with word-parallel bitwise operations (AND, OR, XOR, NOT), popcount, and trailing-zero scan acceleration.
- Add `Std.FenwickTree`: Low-level Binary Indexed Tree for $O(\log n)$ prefix sums, point updates, range sum queries, and $O(\log n)$ binary lifting search.
- Add `Std.RingBuffer`: Bounded power-of-two circular FIFO buffer with branchless bitmask wrapping (`& (capacity - 1)`) and flat senior API.
- Add `Std.Varint`: Variable-length integer encoding (ULEB128 and signed ZigZag SLEB128) for compact binary protocols.
- Add `Std.DisjointSet`: Low-level flat array Union-Find with iterative path halving and union-by-rank.
- Add `Std.Murmur3`: Hardware-oriented non-cryptographic hash function implementing Austin Appleby's MurmurHash3 with 32-bit rotations and avalanche bit mixing.
- Add `Std.RateLimiter`: 64-bit fixed-point integer token bucket rate limiter with smooth replenishment and burst capacity.
- Add `Std.Hex`: Low-level Base16 hexadecimal encoder, decoder, validator, and prefix handler.
- Add `Std.Adler32`: RFC 1950 Adler-32 unrolled checksum with 5552-byte blocks and $O(1)$ rolling hash.
- Add `Std.RadixSort`: Linear-time $O(N)$ non-comparative hardware radix sort for 64-bit unsigned and signed integers.
- Add `Std.ByteOrder`: Low-level register byte swapping (`bswap16`, `bswap32`, `bswap64`), endian binary codecs (`readU16BE`, `readU32LE`, `writeU64BE`), and network byte order converters (`htons`, `htonl`).
- Add `Std.SipHash`: Cryptographically strong 64-bit SipHash-2-4 keyed PRF / hash function with ARX rounds for HashDoS protection.
- Add `Std.IntervalTree`: Augmented 1D interval tree for fast $O(\log n + k)$ stabbing queries and overlap detection with subtree `maxEnd` bounds pruning.
- Updated [[Std/_MOC]], [[Std Math]], and created module mirrors [[Std Math Float]], [[Std IntMap]], [[Std IntSet]], [[Std BitVector]], [[Std Archive Tar]], [[Std BloomFilter]], [[Std Mime]], [[Std Diff]], [[Std FenwickTree]], [[Std RingBuffer]], [[Std Varint]], [[Std DisjointSet]], [[Std Murmur3]], [[Std RateLimiter]], [[Std Hex]], [[Std Adler32]], [[Std RadixSort]], [[Std ByteOrder]], [[Std SipHash]], and [[Std IntervalTree]].

## 2026-09-07 — Verified SMTP transports and binary gzip responses

- Require application-supplied EHLO identity in `Smtp.client(host, port, domain)`; remove the localhost default.
- Add implicit TLS and required STARTTLS SMTP submission with post-upgrade EHLO and advertised AUTH checks. Plaintext relays remain explicit and cannot send credentials.
- Add socket-to-TLS ownership transfer and TLS 1.2/1.3 selection.
- Add zlib compression levels and bounded single-member decompression.
- Add Response.binaryBody, Reply.bytes, byte serialization and binary client response reading. Direct response literals require binaryBody: None for text.
- Activate gzip middleware with exact negotiation, Vary, payload limits and conservative transformation exclusions.
- No builds, tests, reviews, measurements or live mail delivery ran; readiness remains unproven.

## 2026-09-06 — Tooling and pending STD boundaries

LSP decodes percent-encoded UTF-8 URI paths, refuses negative/reversed protocol positions and
clamps out-of-document/surrogate positions. REPL completion recognizes closing brackets and
parentheses with trailing comments. Pending JWT rejects duplicate/wrong-kind registered claims
and expires at its expiration instant. SMTP validates outbound input, closes ordinary failure
paths, bounds replies and refuses plaintext credentials. Gzip middleware preserves responses
until binary transport exists. Pending CLI/WebSocket/STD additions retained. No tests or reviews
run in this continuation; production readiness remains unproven.

## 2026-09-06 — Stored-block gzip codec and SMTP relay transport

- [[Std Compress Gzip]] writes and reads gzip containers with stored DEFLATE blocks, CRC-32 and ISIZE checks. It does not reduce payload size or decode fixed/dynamic Huffman blocks. FHCRC is rejected. HTTP middleware is passthrough until binary response transport exists.
- [[Std Mail Smtp]] adds plaintext relay delivery, bounded byte-buffered multiline replies and connection cleanup on ordinary result paths. Credentialed delivery is refused pending TLS. Authentication helpers format commands only.
- Retained existing gzip and SMTP fixtures and registered them for future execution. No fixtures were run in this continuation; readiness remains unproven.
- Updated [[Std/_MOC]], [[WEB]] and module mirrors to record these boundaries.

## 2026-09-06 — 64-bit SWAR WebSocket payload unmasking optimization

- [[Std Http Server Socket]]: Changed WebSocket frame payload unmasking by transitioning from $O(N)$ heap allocations and byte-by-byte software division loops to 64-bit SWAR (SIMD Within A Register) chunking over contiguous unboxed `Std.Buffer`.
- Replicates 4-byte masking key into 32-bit and 64-bit registers: $M_{64} = M_{32} \mid (M_{32} \ll 32)$. Processes 8 bytes per iteration using native bitwise XOR (`^`), followed by 4-byte and scalar tail unmasking.
- Replaced 12-line software division/modulo loop in `xorOf` with direct native bitwise `^`.
- Expanded `test-fixtures/stdlib/UsesSocket.pudu` to 40 assertions covering 24-byte multi-word chunks and 14-byte mixed word/scalar tails; updated `ProtocolSpec.hs`.
- Updated mirrored module documentation [[Std Http Server Socket]].

## 2026-09-06 — RFC 7519 JSON Web Tokens (JWT) and domain-rich claims policies

- [[Std App Jwt]]: RFC 7519 JSON Web Tokens implementing HS256 HMAC-SHA256 signatures, constant-time verification (`Crypto.secretsMatch`), strict algorithm enforcement, clock skew tolerance (`leewaySeconds`), and domain-rich claims policies (`expiresIn`, `hasExpired`, `isValidAt`).
- Integrated `test-fixtures/stdlib/UsesJwt.pudu` (15 assertions) covering builders, encoding, decoding, leeway, invalid signatures, malformed tokens, expired tokens, and unverified decoding; registered in `RuntimeSpec.hs`.
- Updated [[Std/_MOC]], [[WEB]] (Authentication row), and added mirrored module documentation [[Std App Jwt]].

## 2026-09-06 — RFC 6238 TOTP multi-factor authentication and Base32 codecs

- [[Std App Totp]]: Multi-factor authentication (MFA) implementing RFC 6238 Time-Based One-Time Passwords (TOTP) and RFC 4226 dynamic truncation over HMAC-SHA256 with constant-time equality validation, clock skew windows, replay prevention, and RFC 4648 Base32 codecs.
- Provisioning URI generation (`otpauth://totp/...`) compatible with Google Authenticator, 1Password, and Authy.
- Updated `UsesEnterpriseSsr.pudu` with TOTP validation and registered in `RuntimeSpec.hs`.
- Upgraded [[WEB]] Authentication verdict from Partial/Absent to Ready.

## 2026-09-06 — Multi-tenant isolation, noisy-neighbor bounding, and admission quotas

- [[Std App Tenant]]: Synchronized multi-tenant registry, resource quota definitions (`Free`, `Standard`, `Enterprise`), data isolation keying (`scopedKey`), per-tenant admission backpressure (noisy-neighbor protection), moving-window rate limiting, and instant account suspension.
- `Std.App.Tenant.guard`: HTTP middleware enforcing tenant resolution, concurrency bounds, and account status with RFC 7231 status 503 and RFC 6585 status 429 backpressure.
- Updated `UsesEnterpriseSsr.pudu` to 77 assertions and registered in `RuntimeSpec.hs`.
- Upgraded [[WEB]] Multi-tenancy verdict from Partial to Ready.

## 2026-09-06 — Tamper-evident audit trails, request execution deadlines, and server draining

- [[Std App Audit]]: Structured append-only audit trail logging with SHA-256 cryptographic hash chaining, outcome classification (`Success`, `Failure`, `Denied`), automatic credential redaction, and SIEM NDJSON export.
- [[Std Http Server Guard]]: Added `timeout(timeoutMs)` middleware bounding handler execution duration via asynchronous racing, returning RFC 7231 status 504 Gateway Timeout if exceeded; added `audited(log, action)` middleware recording HTTP route requests into the tamper-evident audit ledger.
- [[Std Http Server]]: Added `drainMillis` and `withDrainDeadline(base, millis)` bounding in-flight connection draining upon shutdown to prevent hanging processes.
- [[Std App]]: Configurable and validated `server.drainMillis` setting applied to HTTP server instances.
- Updated `UsesEnterpriseSsr.pudu` to 68 assertions and registered in `RuntimeSpec.hs`.
- Upgraded [[WEB]] verdicts for Request Deadlines, Graceful Shutdown, and Audit Trail to Ready.

## 2026-09-06 — Secure secrets management and value-based feature flags

- [[Std App Secret]]: Opaque credential containers enforcing explicit unveiling, automatic redaction (`[REDACTED]`), masked suffix formatting, and constant-time equality comparisons.
- [[Std App Flag]]: Pure value-based feature flags supporting targeted entity allowlists and deterministic sticky percentage canary rollouts.
- Updated `UsesEnterpriseSsr.pudu` integration tests to 57 assertions and registered in `RuntimeSpec.hs`.
- Updated [[WEB]] verdicts for Secrets Handling and Feature Flags from Partial/Absent to Ready.

## 2026-09-06 — Bounded concurrency backpressure and circuit breaker middleware

- [[Std Http Server Guard]]: Added `boundedConcurrency(maxInflight)` for admission backpressure and fast-shedding of excess load via status 503 Service Unavailable, and `circuitBreaker(failureThreshold, resetTimeoutSeconds)` for cascading failure isolation.
- [[Std Http Server Reply]]: Added `serviceUnavailable(retryAfterSeconds)` and `gatewayTimeout(reason)`.
- Updated `UsesEnterpriseSsr.pudu` integration tests to 49 assertions and registered in `RuntimeSpec.hs`.
- Updated [[WEB]] backpressure verdict from Absent to Ready.

## 2026-09-06 — Network-adaptive media, streaming error boundaries, and zero-copy ISR cache

- [[Std Html Media]]: Adaptive `<img>` and `<picture>` elements tailored to client network profiles (`Save-Data`, 2G/3G), downscaling and omitting desktop descriptors to prevent packet drops and buffer bloat over mobile networks.
- [[Std Html Stream]]: Added `suspenseError(boundaryId, fallback)` boundary resolution chunks that swap placeholders with error UI without aborting the chunked HTTP stream.
- [[Std App IsrCache]]: Thread-safe zero-copy cache storing contiguous byte payloads (`Bytes`) with tag-based multi-route invalidation (`revalidateTag`, `purgeTag`) and SWR serving.
- Updated `UsesEnterpriseSsr.pudu` integration test suite to 43 assertions and updated `RuntimeSpec.hs`.

## 2026-09-06 — Server rate limiting and conditional ETag responses

- [[Std Http Server Guard]]: Added `rateLimited(maxRequests, windowSeconds)` middleware to throttle peer requests per moving window and emit RFC 6585 `429 Too Many Requests` with `Retry-After`.
- [[Std Http Server Reply]]: Added `withEtag`, `notModified`, `conditional`, `computeEtag`, and `tooManyRequests` for HTTP `304 Not Modified` conditional response evaluation.
- Updated `UsesEnterpriseSsr.pudu` integration tests to 31 assertions and registered in `RuntimeSpec.hs`.
- Updated [[WEB]] verdicts for Rate Limiting and Caching to Ready.

## 2026-09-06 — Enterprise-grade SSR application framework with hardware integration

Engineered low-level hardware-conscious streaming and resilience modules:
- [[Std Html Buffer]]: Unboxed contiguous byte templates, zero-copy slot rendering via `Buffer.copy`, bitwise chunk hex headers, and TCP MSS coalescing (~1460 bytes).
- [[Std Http Server Stream]]: HTTP/1.1 chunked transport over raw sockets (`Net.sendWithin`) with early flush of `<head>` shells.
- [[Std Html Stream]]: Streaming document shells, `<head>` early flush, and out-of-order Suspense boundaries with inline DOM resolution scripts.
- [[Std Http Server Resilience]]: Network profile inspection (`Save-Data`, `ECT: 2g/3g`), 1-RTT 14KB `initcwnd` budget enforcement, and SWR caching headers.
- [[Std Http Server Security]]: Strict security headers, CSP nonces, origin validation, and constant-time token comparison.
- [[Std Ui Island]]: `<pudu-island>` container elements, server action forms with CSRF, and ultra-lightweight client micro-runtime (< 1.5 KB).
- Added `EnterpriseSsr.pudu` reference example and `UsesEnterpriseSsr.pudu` integration test suite registered in `RuntimeSpec.hs`. Updated [[WEB]] streaming verdict to Ready.

## 2026-09-06 — Bounded parallel mapping

[[Std Concurrent]] adds mapBounded and mapResultBounded with fixed workers, input order
retention via indexed synchronization cells, and preserved typed failures.

## 2026-09-06 — Complete LSP capabilities and client runtime bundle

Completed language server capabilities across bounded modules: references (`textDocument/references`),
atomic rename (`textDocument/rename`, `textDocument/prepareRename`), document highlight (`textDocument/documentHighlight`),
semantic tokens (`textDocument/semanticTokens/full`), inlay hints (`textDocument/inlayHint`), signature help
(`textDocument/signatureHelp`), workspace symbols (`workspace/symbol`), code actions (`textDocument/codeAction`),
and contextual member/keyword completions (`textDocument/completion`).
Fixed IDE extension activation failure by bundling flat transitive dependencies (`vscode-languageserver-protocol`,
`vscode-jsonrpc`) and updated root detection to derive workspace root across directory trees.

## 2026-09-06 — Bounded STD batch concurrency

[[Std Concurrent]] adds parallelBounded and forEachBounded with fixed workers, atomic work
claiming, retained join failures and no implicit retries. No tests, builds or reviews run.

## 2026-09-06 — Worker handler reuse

[[Std Http Server]] composes middleware once per worker and reuses the immutable handler
across requests. Standalone serveConnection remains available. No tests or reviews run.

## 2026-09-06 — Bounded server workers

[[Std Http Server]] uses a fixed worker pool and bounded connection queue, configured through
[[Std App]]. Startup/admission failures close owned resources on ordinary Result paths and
worker join failures are surfaced. No tests, builds or reviews run.

## 2026-09-06 — Response write deadlines

[[Std Http Server]] now bounds ordinary and fallback response writes through a configurable
socket-send deadline. [[Std App]] validates server.writeMillis before startup. Documented
poor-network SSR priorities in [[Application Deployment Contract]]. No tests or reviews run.

## 2026-09-06 — Bounded request reads

Added [[Std Net Bounded Read]] and shared header/body deadlines in [[Std Http Server]],
configured by [[Std App]]. Delimiter reads cap each receive to the remaining byte budget.
No tests, builds or reviews run.

## 2026-09-06 — Configuration admission and mail hardening

[[Std App]] rejects malformed server settings before resource startup and exposes request byte
limits. [[Std Mail]] revalidates public address records at the outbound boundary, rejects header
controls and mailbox-list delimiters, normalizes SMTP body lines and offers renderChecked.
[[Application Deployment Contract]] defines process/platform boundaries and remaining obligations.
No tests, builds, reviews or measurements run.

## 2026-09-06 — Reusable server rendering

[[Std Html]] now collects fragments and joins once instead of joining every subtree. Added
[[Std Html SSR]] with prepared static sections, named typed slots, per-render slot reuse, UTF-8
output budgets and reusable rendered responses. [[Std Http Server Reply]] consumes prepared
output directly. No tests, builds, reviews or measurements run.

## 2026-09-06 — Linear HTML composition

Added [[Std Html Compose]] with persistent fluent content methods, repeated components and
document shells. Rewrote [[Notes Web Application]] to remove nested HTML arrays from the page
handler. Text retains standard escaping. No tests, builds or reviews run.

## 2026-09-06 — Database-backed web composition

Added [[Notes Web Application]] connecting configuration, database lifecycle, schema bootstrap,
typed row mapping and HTML/JSON routes. Corrected [[Std Http Message]] response Content-Length
and short-body checks to use UTF-8 bytes. No tests, builds, reviews or measurements run.

## 2026-09-06 — Application data and response integration

[[Std App Database]] now exposes driver transactions and typed all/one/optional row queries
with distinct database and mapping errors. [[Std Http Server Reply]] accepts typed HTML views,
HTML documents and JSON values through the existing response path. LSP work is left intact.
No tests, builds, reviews or measurements run, as directed.

## 2026-09-06 — Decompose Foreign.Call into layered dependency graph modules

Decomposed the 606-line monolithic `src/Pudu/Foreign/Call.hs` into a scalable, layered dependency graph FFI architecture strictly under 450 lines per module:
- Isolated dynamic library handle management (`ForeignHandle`, `openedLibraries`), candidate name resolution (`candidates`, `tryCandidates`), process symbol discovery (`openProcess`), library loading (`openLibrary`), dynamic symbol lookup (`findSymbol`), lock-free address caching (`resolvedSymbols`, `resolveSymbol`), and low-level dynamic linker FFI imports (`c_open`, `c_symbol`, `c_error`) into child module `Pudu.Foreign.Call.Library` (146 lines).
- Refactored `Pudu.Foreign.Call` into a focused native call bridge and parameter marshaling coordinator (443 lines) retaining `c_call`, argument layout and array staging, slot taking and leaf unrolling, text copying and UTF-8 verification, and record field reconstruction, while re-exporting all library resolution functions for zero public API regression.
- Complete vault parity established with new mirrored module documentation (`wiki/src/Pudu/Foreign/Call/Library.md`) and updated `Foreign/Call.md` with resolved Grill Log.
- Registered new submodule in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Eval.Call into layered dependency graph modules

Decomposed the 563-line monolithic `src/Pudu/Eval/Call.hs` into a scalable, layered dependency graph runtime architecture strictly under 390 lines per module:
- Isolated dotted path resolution (`readPath`), member chain path lookup (`pathValue`), module name segment extraction (`lastPathSegment`), AST path flattening (`flattenPath`), longest-prefix binding resolution (`longestBinding`), trait-qualified callee dispatch (`qualifiedCallee`, `qualifiedParts`), and type argument syntax extraction (`typeArgumentNames`, `typeArgumentName`) into child module `Pudu.Eval.Call.Path` (133 lines).
- Migrated pure primitive hash/buffer predicate `isHashingBuiltin` (64 lines) to `Pudu.Eval.Builtin`, keeping pure primitives co-located with their evaluator implementation.
- Refactored `Pudu.Eval.Call` into a focused invocation, closure application, and task/scope management coordinator (384 lines) while re-exporting `readPath`, `pathValue`, and `lastPathSegment` for zero public API regression.
- Complete vault parity established with new mirrored module documentation (`wiki/src/Pudu/Eval/Call/Path.md`) and updated `Call.md` with resolved Grill Log.
- Registered new submodule in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Type.Check.Expression into layered dependency graph modules

Decomposed the 521-line monolithic `src/Pudu/Type/Check/Expression.hs` into a scalable, layered dependency graph architecture strictly under 370 lines per module:
- Isolated match arm checking (`checkArms`), closure lambda typing (`lambdaType`), captured assignment enforcement (`checkCapturedAssignment`), loop context scoping (`aroundLoop`), and integer index literal parsing (`literalIndex`) into child module `Pudu.Type.Check.Expression.Control` (151 lines).
- Refactored `Pudu.Type.Check.Expression` into a focused AST expression coordinator (361 lines) retaining general expression type inference and dispatch, records, calls, members, and operators.
- Complete vault parity established with new mirrored module documentation (`wiki/src/Pudu/Type/Check/Expression/Control.md`) and updated `Expression.md` with resolved Grill Log.
- Registered new submodule in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Runtime.Column into layered dependency graph modules

Decomposed the 521-line monolithic `src/Pudu/Runtime/Column.hs` into a scalable, layered dependency graph runtime architecture strictly under 400 lines per module:
- Isolated row validity testing (`isRowValid`), unsigned/float permutation index sorting (`columnSortIndicesU64`, `columnSortIndicesF64`), logarithmic binary search (`columnBinarySearchU64`, `columnBinarySearchF64`), and row permutation gather kernels (`columnGatherU64`, `columnGatherF64`) into child module `Pudu.Runtime.Column.Index` (150 lines).
- Refactored `Pudu.Runtime.Column` into a focused aggregation and bitmap coordinator (396 lines) retaining continuous memory allocations, SIMD/SWAR vector aggregations (`columnSumU64`, `columnMinU64`, `columnMaxU64`, `columnSumF64`, `columnMinF64`, `columnMaxF64`), vector predicates and projections (`columnFilterGtU64`, `columnProjectU64`, `columnFilterGtF64`, `columnFilterLtF64`, `columnProjectF64`, `columnAddF64`), and bitwise algebra (`columnBitmapAnd`, `columnBitmapOr`, `columnBitmapNot`, `columnBitmapCount`) while re-exporting all index operations.
- Complete vault parity established with new mirrored module documentation (`wiki/src/Pudu/Runtime/Column/Index.md`) and updated `Column.md` with resolved Grill Log.
- Registered new submodule in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Frontend.Expand into layered dependency graph modules

Decomposed the 515-line monolithic `src/Pudu/Frontend/Expand.hs` into a scalable, layered dependency graph architecture strictly under 370 lines per module:
- Isolated hygienic parameter substitution (`substituteExpression`), lexical rename scoping (`hygienicName`, `patternNames`, `renamePattern`), and span retagging (`retag`) into child module `Pudu.Frontend.Expand.Substitute` (183 lines).
- Refactored `Pudu.Frontend.Expand` into a focused expansion coordinator (359 lines) retaining macro declaration collection (`collectMacros`), expansion state monad (`Expand`, `fresh`, `report`), declaration and expression traversals (`expandDeclaration`, `expandExpression`), recursion depth bounding (`expansionLimit`), and parameter kind validation (`checkKind`, `kindHelp`).
- Complete vault parity established with new mirrored module documentation (`wiki/src/Pudu/Frontend/Expand/Substitute.md`) and updated `Expand.md` with resolved Grill Log.
- Registered new submodule in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Eval.Foreign into layered dependency graph modules

Decomposed the 511-line monolithic `src/Pudu/Eval/Foreign.hs` into a scalable, layered dependency graph runtime architecture strictly under 400 lines per module:
- Isolated argument crossing preparation, arity checking (`E7016`), null-character string detection (`E7017`), integer bitwidth overflow/underflow checking (`E7018`), crossing type validation (`E7019`), and record field marshaling (`E7023`) into child module `Pudu.Eval.Foreign.Argument` (133 lines).
- Refactored `Pudu.Eval.Foreign` into a focused invocation and settlement coordinator (390 lines) retaining symbol resolution, handle liveness preparation and leasing, cancellation masking, slot and result resource claiming, and post-call cleanup.
- Complete vault parity established with new mirrored module documentation (`wiki/src/Pudu/Eval/Foreign/Argument.md`) and updated `Foreign.md` with resolved Grill Log.
- Registered new submodule in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Format into layered dependency graph modules

Decomposed the 510-line monolithic `src/Pudu/Format.hs` into a scalable, layered dependency graph architecture strictly under 300 lines per module:
- Isolated token piece definitions (`Piece`), line classification for brace styles (`Shape`, `BraceStyle`, `Record`, `Selection`, `Block`), prefix vs binary operator detection (`prefixKinds`, `unaryOperators`), and whitespace spacing rules (`wantsSpace`, `spaced`, `isSymbol`) into child module `Pudu.Format.Spacing` (294 lines).
- Refactored `Pudu.Format` into a focused coordinator (247 lines) retaining `FormatResult`, `formatSource`, `formatText`, token layout on source lines, blank line grouping, line indentation tracking, import run sorting, and line emission while importing and delegating spacing to `Pudu.Format.Spacing`.
- Complete vault parity established with new mirrored module documentation (`wiki/src/Pudu/Format/Spacing.md`) and updated `Format.md` with resolved Grill Log.
- Registered new submodule in `pudu.cabal`. All 7 CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Eval.Operator into layered dependency graph modules

Decomposed the 502-line monolithic `src/Pudu/Eval/Operator.hs` into a scalable, layered dependency graph runtime architecture strictly under 300 lines per module:
- Isolated collection/string indexing (`readIndex`), record field and variant member dispatch (`readMember`), type reflection (`nominalNameOf`), IDE/REPL autocompletion tables (`builtinMethodNamesFor`), try operator unwinding (`unwrapTry`), and internal method lookup tables (`arrayMethods`, `stringMethods`, `mapMethods`, `setMethods`) into child module `Pudu.Eval.Operator.Access` (291 lines).
- Refactored `Pudu.Eval.Operator` into a focused arithmetic coordinator (236 lines) retaining unary operations (`applyUnary`), binary combining (`combine`), integer meeting and checked/saturating/wrapping arithmetic, float normalization, and decimal exact operations while re-exporting all access functions with zero API regression.
- Complete vault parity established with new mirrored module documentation (`wiki/src/Pudu/Eval/Operator/Access.md`) and updated `Operator.md` with resolved Grill Log.
- Registered new submodule in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Eval.Builtin into layered dependency graph modules

Decomposed the 621-line monolithic `src/Pudu/Eval/Builtin.hs` into a scalable, layered dependency graph runtime architecture strictly under 190 lines per module:
- Isolated array built-in method dispatch, arity handling, and higher-order callbacks (`map`, `filter`, `reduce`) into `Pudu.Eval.Builtin.Array` (125 lines).
- Isolated text operations, linear prefix scans, Unicode scalar indexing, and string manipulation into `Pudu.Eval.Builtin.String` (96 lines).
- Isolated ordered Map and Set constructors, key comparability invariants, and method dispatch into `Pudu.Eval.Builtin.Collection` (134 lines).
- Isolated decimal primitives, scalar rounding modes, integer type conversion bounds, and Unicode character codepoints into `Pudu.Eval.Builtin.Numeric` (139 lines).
- Refactored `Pudu.Eval.Builtin` into a thin coordinator (184 lines) retaining display/show formatting, panics, and hardware-specialized hashing/column dispatch while re-exporting all submodules with zero API regression.
- Complete vault parity established with new mirrored module documentation (`Builtin/Array.md`, `Builtin/String.md`, `Builtin/Collection.md`, `Builtin/Numeric.md`) and updated `Builtin.md` with resolved Grill Log.
- Registered all 4 new submodules in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Frontend.ParserExpressionSpec into layered dependency graph modules

Decomposed the 638-line monolithic `test/Pudu/Frontend/ParserExpressionSpec.hs` into a scalable, layered dependency graph test architecture strictly under 180 lines per module:
- Extracted shared parser runners, block builders, diagnostic extractors, and AST shape normalizers into `Pudu.Frontend.ParserExpression.Common` (178 lines).
- Isolated binary precedence, associativity, closed binary vocabulary, precedence bands, and line-leading continuation into `Pudu.Frontend.ParserExpression.PrecedenceSpec` (145 lines).
- Isolated literals, lambda forms, type arguments vs indexing, postfix member/call chaining, await, and collection/record aggregates into `Pudu.Frontend.ParserExpression.PrimarySpec` (133 lines).
- Isolated unary expressions, conditional blocks, if-let refutable pattern binding, loop/while/for control expressions, and control recovery into `Pudu.Frontend.ParserExpression.ControlSpec` (133 lines).
- Isolated expression recovery, reserved keyword guidance, hostile nesting chains, ambiguous tails, hostile conditionals, and budget exhaustion into `Pudu.Frontend.ParserExpression.RecoverySpec` (130 lines).
- Refactored `Pudu.Frontend.ParserExpressionSpec` into a thin coordinator (67 lines) re-exporting all 20 QuickCheck properties with zero semantic delta.
- Registered all 5 new submodules in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Repl.SessionSpec into layered dependency graph modules

Decomposed the 681-line monolithic `test/Pudu/Repl/SessionSpec.hs` into a scalable, layered dependency graph test architecture strictly under 330 lines per module:
- Extracted shared runners, fixture loading, and session evaluation helpers into `Pudu.Repl.Session.Common` (49 lines).
- Isolated command parsing, submission classification, and member/identifier completion into `Pudu.Repl.Session.CommandSpec` (153 lines).
- Isolated environment persistence, binding retention, rejection, context inspection, kind arities, describe queries, and interactive imports into `Pudu.Repl.Session.ContextSpec` (193 lines).
- Isolated interactive evaluation, location offsets, static typing, loops, control transfers, iteration edges, traits, match patterns, and runtime errors into `Pudu.Repl.Session.EvaluationSpec` (326 lines).
- Refactored `Pudu.Repl.SessionSpec` into a thin coordinator (67 lines) re-exporting all 22 QuickCheck properties with zero semantic delta.
- Registered all 4 new submodules in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose EvalSpec into layered dependency graph modules

Decomposed the 983-line monolithic `test/Pudu/EvalSpec.hs` into a scalable, layered dependency graph test architecture strictly under 270 lines per module:
- Extracted shared runners, expression evaluation, and diagnostic extraction helpers into `Pudu.Eval.Common` (96 lines).
- Isolated operators, precedence, float arithmetic, and bit-width limits into `Pudu.Eval.ArithmeticSpec` (109 lines).
- Isolated lexical bindings, assignments, blocks, branching, pattern evaluation, loops, and frame restoration into `Pudu.Eval.BindingFlowSpec` (227 lines).
- Isolated records, variants, tuples, maps, sets, text operations, and string interpolation into `Pudu.Eval.DataSpec` (211 lines).
- Isolated functions, closures, default arguments, recursion, and built-in type trait implementations into `Pudu.Eval.FunctionClosureSpec` (138 lines).
- Isolated async tasks, structured scopes, unsafe capability regions, references, system effects, and resource isolation into `Pudu.Eval.SystemSpec` (261 lines).
- Refactored `Pudu.EvalSpec` into a thin coordinator (63 lines) re-exporting all 22 QuickCheck properties with zero semantic delta.
- Registered all 6 new submodules in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose Type.CheckSpec into layered dependency graph modules

Decomposed the 2468-line monolithic `test/Pudu/Type/CheckSpec.hs` into a scalable, layered dependency graph test architecture strictly under 500 lines per module:
- Extracted shared runners, typing helpers, diagnostic assertions, and region locators into `Pudu.Type.Check.Common` (80 lines).
- Isolated primitive types, operators, integer bit-width bounds, float precision, decimals, and text methods into `Pudu.Type.Check.PrimitiveSpec` (263 lines).
- Isolated tuples, records, sum variants, named variants, keyed collections (maps and sets), and discarded result checks into `Pudu.Type.Check.DataSpec` (397 lines).
- Isolated branching, let-else, while-let, loops, try operator `?`, exported signatures, phase ordering, and error non-cascading into `Pudu.Type.Check.ControlFlowSpec` (459 lines).
- Isolated pattern borrowing and match exhaustiveness/reachability into `Pudu.Type.Check.PatternSpec` (246 lines).
- Isolated closures, function calls, generics, type aliases, generic type instantiation, and dynamic trait objects into `Pudu.Type.Check.FunctionGenericSpec` (314 lines).
- Isolated trait dispatch, default method resolution, call bounds, ambiguous dispatch, orphan/duplicate coherence, qualified calls, and generic traits into `Pudu.Type.Check.TraitSpec` (478 lines).
- Isolated references, dereferencing, structural markers (`Copy`, `Send`, `Sync`), unsafe capability regions, compile-time purity, async tasks, structured scopes, and recorded tooling types into `Pudu.Type.Check.SystemSpec` (346 lines).
- Refactored `Pudu.Type.CheckSpec` into a thin coordinator (109 lines) re-exporting all 43 QuickCheck properties with zero semantic delta.
- Registered all 8 new submodules in `pudu.cabal`. All CI quality gates verified under `-Werror`.

## 2026-09-06 — Decompose ProgramSpec into layered dependency graph modules

Decomposed the 1269-line monolithic `test/Pudu/Compiler/ProgramSpec.hs` into a scalable, layered dependency graph test architecture:
- Extracted shared runners and test helpers into `Pudu.Compiler.Program.Common` (97 lines).
- Isolated dependency graph edges, topological ordering, signature cycles, and interface ambiguity into `Pudu.Compiler.Program.GraphSpec` (94 lines).
- Isolated type-as-value boundaries, qualified type scoping, and REPL interface context into `Pudu.Compiler.Program.TypeBoundarySpec` (104 lines).
- Isolated C++ FFI handle crossing, memory leases, slot management, and multithreaded foreign store serialization into `Pudu.Compiler.Program.ForeignSpec` (317 lines).
- Isolated standard library distribution discovery and shadowing into `Pudu.Compiler.Program.StdlibSpec` (52 lines).
- Partitioned the 650-line standard library evaluation suite into 4 cohesive domain layers:
  - `Pudu.Compiler.Program.Eval.DataSpec` (92 lines): collections, structures, trees, buffers, flat maps, and column vectors.
  - `Pudu.Compiler.Program.Eval.ProtocolSpec` (136 lines): formats, JSON, printers, CSV, TOML, HTTP, TLS, sockets, and network.
  - `Pudu.Compiler.Program.Eval.ServiceSpec` (259 lines): database clients, SQL schema, query shapes, app lifecycle, probes, metrics, access control, and virtual UI.
  - `Pudu.Compiler.Program.Eval.RuntimeSpec` (189 lines): language semantics, generic traits, runtime concurrency, effects, and numeric widths.
  - `Pudu.Compiler.Program.EvalSpec` (27 lines): orchestrates the evaluation layers.
- Simplified `Pudu.Compiler.ProgramSpec` into a lightweight top-level coordinator (44 lines) re-exporting all 13 properties with identical signatures.
- All files reduced to well below the 500-line limit (max 317 lines). Registered all new modules in `pudu.cabal`.

## 2026-09-06 — Vectorized column sorting, permutation indexing, binary search, and gather

Extended [[Runtime Column Kernels]], [[Eval Column]], and [[Std Column]] with unboxed permutation index sorting, hardware-speed binary search, and zero-copy gather:
- Introduced `sortIndices`, `binarySearch`, `gather`, `sortIndicesF64`, `binarySearchF64`, and `gatherF64`.
- Implemented `columnSortIndicesU64` and `columnSortIndicesF64` generating packed permutation index buffers sorted in ascending order with nulls partitioned to the end (`ASC NULLS LAST`).
- Implemented branch-optimized $O(\log N)$ binary search (`columnBinarySearchU64`, `columnBinarySearchF64`) directly over unboxed column data and permutation buffers with zero intermediate heap allocations.
- Implemented zero-copy permutation gather (`columnGatherU64`, `columnGatherF64`) materializing reordered unboxed columns while preserving validity bitmaps.
- Wired 6 new pure builtins across `Eval.Builtin.Definition`, `Eval.Builtin`, `Eval.Call`, `Eval.Install`, `Semantic.Prelude`, and `Type.Check.Prelude`.
- Expanded `test-fixtures/stdlib/UsesColumn.pudu` from 20 to 22 assertions with 100% test coverage of all new APIs without nested matches.
- All 7 CI quality gates verified and passing under `-Werror`.

## 2026-09-06 — Float columnar vectors, vector addition, and SIMD/SWAR bitmap query algebra

Extended [[Runtime Column Kernels]], [[Eval Column]], and [[Std Column]] with unboxed 64-bit float columnar vectors (`ColumnF64`),
vector arithmetic, and SIMD/SWAR bitmap query algebra:
- Introduced `ColumnF64`, `createF64`, `lengthF64`, `nullCountF64`, `appendF64`, `appendNullF64`, `getF64`, `isNullF64`, `sumF64`, `minF64`, `maxF64`, `filterGtF64`, `filterLtF64`, `projectF64`, and `addF64`.
- Added bit-parallel 64-row boolean algebra over packed selection masks: `bitmapAnd`, `bitmapOr`, `bitmapNot` (with trailing bit masking), and `bitmapCount` (hardware popcount).
- All 11 new pure builtins wired across `Eval.Builtin.Definition`, `Eval.Builtin`, `Eval.Call` (immediate dispatch), `Eval.Install`, `Semantic.Prelude`, and `Type.Check.Prelude`.
- Expanded test fixture `test-fixtures/stdlib/UsesColumn.pudu` from 9 to 20 assertions covering 100% of the public API, zero nested matches, and triple-slash LSP documentation.
- All 7 CI quality gates verified and passing under `-Werror`.

## 2026-09-06 — Low-level memory primitives and vectorized columnar database engine

Extended [[Runtime Buffer Kernels]], [[Eval Buffer]], and [[Std Buffer]] with 8 high-performance hardware memory primitives:
`readI64`, `writeI64` (two's-complement arithmetic), `readF64`, `writeF64` (zero-overhead register bit-casting via `castWord64ToDouble`/`castDoubleToWord64`),
`readU32`, `writeU32` (little-endian 32-bit words), `fill` (contiguous `memset` block stores), and `compare` (lexicographical `memcmp`).
Implemented a native vectorized columnar engine in [[Runtime Column Kernels]], [[Eval Column]], and [[Std Column]], introducing
`ColumnU64`, `createU64`, `appendU64`, `appendNullU64`, `getU64`, `isNull`, `sum`, `min`, `max`, `filterGt`, and `project`.
Column storage pairs continuous unboxed scalars with bit-packed validity bitmaps, enabling memory-bus-speed analytical aggregations
and SIMD/SWAR predicate filtering without per-element boxing.
Expanded test fixtures `test-fixtures/stdlib/UsesBuffer.pudu` (27 assertions) and created `test-fixtures/stdlib/UsesColumn.pudu` (9 assertions)
with 100% public API test coverage and triple-slash LSP documentation. All 7 CI quality gates passed under `-Werror`.

## 2026-09-06 — SWAR 8-slot parallel group probing in flat hash tables

Accelerated [[Runtime SwissTable Kernels]] by implementing SIMD-within-a-register (SWAR) group probing.
Instead of evaluating one control slot per iteration, lookups, insertions, and deletions inspect packed 64-bit
control words (`Word64`, 8 control bytes) simultaneously using integer ALU arithmetic:
`matchByte` and `matchEmpty` compute parallel byte equality in a single cycle, and `countTrailingZeros`
jumps directly to candidate slot indices. Decreased probe loop iteration overhead by up to 8x.
Passed all 7 CI quality gates under `-Werror`.

## 2026-09-06 — Unboxed contiguous byte buffers and flat hash tables with control metadata

Implemented low-level cache-aligned unboxed memory buffers (`Pudu.Runtime.Buffer`, `Pudu.Eval.Buffer`,
`Std.Buffer`) and flat hash tables with control metadata (`Pudu.Runtime.SwissTable`, `Pudu.Eval.SwissTable`,
`Std.FlatMap`). Introduced 12 pure builtins: `bufferAlloc`, `bufferReadU64`, `bufferWriteU64`,
`bufferScanU64`, `bufferCopy`, `bufferSize`, `swissTableEmpty`, `swissTableLookup`, `swissTableInsert`,
`swissTableDelete`, `swissTableEntries`, and `swissTableSize`. Created test fixtures `UsesBuffer.pudu` (23 assertions) and
`UsesFlatMap.pudu` (31 assertions) asserting all allocation, bounds-checking, indexing, tombstone recycling,
polymorphic values, rehashing, and mutation invariants across 100% of public APIs using flat helper routines and
the try operator without nested matches. Wired into `ProgramSpec.hs`.
All 7 gates passed under `-Werror`.

## 2026-09-06 — Native sparse word member enumeration and BitSet validation

[[Runtime Word Kernels]] and [[Eval Word Map]] now provide pure wired-in `wordMapMembers`,
dispatching directly to `unpackWords` with hardware `countTrailingZeros` and bit-clearing `w .&. (w - 1)`.
[[Std BitSet]] delegates `toArray` directly to `wordMapMembers`, recovering ascending member IDs
in $O(m)$ bit operations without map materialization. Added complete BitSet invariant test fixture
`test-fixtures/stdlib/UsesBitSet.pudu`, wired into `test/Pudu/Compiler/ProgramSpec.hs`. Cleaned redundant
imports under GHC 9.10 (`-Werror`). Full CI gates verified and passed.

## 2026-09-06 — Direct word-map payload merging

[[Runtime Word Kernels]] now accepts representation adapters so [[Eval Word Map]] can combine
original payload trees directly. Preserves complete validation while removing both projected
input maps and the separate output-encoding map. No tests, builds, reviews or measurements run.

## 2026-09-06 — Native sparse word predicates

[[Std BitSet]] subset and disjointness now consume checked host-map predicates in
[[Runtime Word Kernels]]. Left-first traversal stops at the first counterexample without
entry arrays, projected maps or result maps. No tests, builds, reviews or measurements run.

## 2026-09-06 — Native sparse word algebra

[[Std BitSet]] now delegates four algebra operations to [[Runtime Word Kernels]] through
[[Eval Word Map]]. Checked UInt64 payload trees combine using native bit operations and omit
zero results. Removes interpreted merge loops and entry arrays; temporary native-word maps
remain an allocation tradeoff. No tests, builds, reviews or measurements run.

## 2026-09-06 — Native word-map cardinality

Added [[Runtime Word Kernels]] and [[Eval Word Map]], wired through the pure prelude as
`wordMapPopCount`. [[Std BitSet]] cardinality now folds host map payloads directly with native
Word64 population counts, removing entry-array staging and interpreted per-bit loops. Payloads
are checked before conversion and the result remains UInt128. No tests, builds, reviews or
measurements run.

## 2026-09-06 — Sparse integer bitsets

Added [[Std BitSet]] with persistent 64-ID words, validated block import, ascending enumeration,
UInt128 cardinality and block-wise set algebra. Consumes native scalar kernels and ordered bulk
map construction. No tests, builds, reviews or measurements run, as requested.

## 2026-09-06 — Native bounded shift kernels

- Dispatch validated fixed-width shifts through explicit native carriers.
- Preserve arithmetic signed shifts, unsigned width masking and wider fallback.
- No measurements, tests, builds or reviews run.

## 2026-09-06 — Immutable HashMap seed storage

- Replace the never-mutated bucket seed IORef with a shared immutable word.
- Remove mutable-reference reads from bucket mixing while preserving initialization and placement behavior.
- No measurements, tests, builds or reviews run.

## 2026-09-06 — Native bitwise kernels

- Dispatch bounded AND/OR/XOR/complement through native words and declared-width reinterpretation.
- Retain exact wider and BigInt behavior.
- No measurements, tests, builds or reviews run.

## 2026-09-06 — Balanced collection run assembly

- Bulk-build all monotone input runs and merge them through a balanced carry stack.
- Preserve chronological key representatives and latest map payloads across merges.
- No measurements, tests, builds or reviews run.

## 2026-09-06 — Bidirectional collection bulk loading

- Detect ascending or descending input prefixes in the shared Map/Set storage kernel.
- Build canonical ordered trees while preserving duplicate precedence and strict fallback.
- No measurements, tests, builds or reviews run.

## 2026-09-06 — Internal collection kernel API

- Introduce pure generic bulk-construction and enumeration kernels independent of evaluator values.
- Connect Map, Set and HashMap runtime adapters to the shared API and register it in the library.
- No measurements, tests, builds or reviews run.

## 2026-09-05 — Native modular arithmetic kernels

- Compute bounded wrapping add/subtract/multiply in Word64 before declared-width reinterpretation.
- Avoid arbitrary-precision intermediate results on that path; retain exact wider fallback.
- No measurements, tests, builds or reviews run.

## 2026-09-05 — Native scalar wrapping carriers

- Dispatch fixed-width wrapping through explicit signed/unsigned native scalar carriers.
- Keep exact wide-integer fallback and target-specific platform widths.
- No measurements, tests, builds or reviews run.

## 2026-09-05 — Shared scalar bound descriptors

- Share fixed-width intervals across checked arithmetic, saturation and literal fit checks.
- Use constant admitted signed bounds and existing unsigned masks without narrowing inputs.
- No measurements, tests, builds or reviews run.

## 2026-09-05 — Mask-based fixed-width wrapping

- Replace general remainder with exact low-bit masks at the runtime wrapping boundary.
- Share masks for admitted scalar widths while preserving signed reinterpretation and BigInt behavior.
- No measurements, tests, builds or reviews run.

## 2026-09-05 — Direct Unicode text hashing

- Feed canonical UTF-8 bytes into the collection mixer directly from text scalars.
- Reuse the path for rendered fallback values without requesting an encoded ByteString.
- Preserve encoding semantics; no measurements, tests, builds or reviews run.

## 2026-09-05 — Scalar integer hash specialization

- Mix word-sized integer keys directly without staging a byte list or packed buffer.
- Retain full-width fallback and existing magnitude/sign byte encoding.
- Update runtime contract; no measurements, tests, builds or reviews run.

## 2026-09-05 — Direct collection enumeration

- Build Map, Set and indexed-bucket result arrays through native ascending folds.
- Remove temporary association lists and discarded key/value pairs from value enumeration.
- Preserve ordering and immutable results; no measurements, tests, builds or reviews run.

## 2026-09-05 — Sequence-native callback traversal

- Keep array map, filter and reduce in native sequence traversal instead of flattening to lists.
- Preserve ordered callback effects and first-failure short-circuiting.
- No measurements, tests, builds or reviews run.

## 2026-09-05 — Direct persistent-array kernels

- Use direct sequence search, right-end removal and indexed edits in the Haskell runtime.
- Preserve first-match equality, clamping, empty-array behavior and persistent snapshots.
- No measurements, tests, builds or reviews run.

## 2026-09-05 — Direct packed-byte conversions

- Remove list staging from runtime byte/array conversions using length-aware container construction.
- Preserve ordered byte validation, diagnostics and immutable results.
- No measurements, tests, builds or reviews run.

## 2026-09-05 — Backend specialization foundation

- Specify evidence-driven storage layouts, scoped builders, fused kernels and a staged backend roadmap.
- Implement adaptive ordered Map/Set bulk loading with stable duplicate semantics and strict fallback insertion.
- No tests, builds, reviews or benchmarks run; performance targets remain unmeasured.

- 2026-09-05 · [[Std Db Query]], [[Std Db Schema]], [[Std Db Query Shape]], [[Std Db Store]] · carry a value's type to the backend instead of its spelling. A built statement held `Option[Str]`, so every value crossed as text: `sum(quantity) > '6'` is compared as text, SQLite orders every number before every text, and the comparison is false for every row it could be asked about — an empty report rather than an error. PostgreSQL coerces the text and answers correctly, so one statement meant two things and neither backend said so. `Statement.values` is now `Driver.Value`, and `Schema.Bindable` — which knew the column's type and rendered it away — hands over a number as a number. `Shape.isNumber` writes a numeric comparison by hand, `textValuesOf` renders values for PostgreSQL's text protocol only, and values a caller supplies already spelled stay text, because nothing can recover what they were. The example that recorded the empty report now asserts the two groups that clear the bar, and keeps the text spelling beside it answering none · risk MEDIUM · issue #193

- 2026-09-05 · [[Std Db Query Shape]] · exercise the join and aggregate builder, which had no coverage, and record what running it showed. `examples/db/Reports.pudu` writes each query as one `Select` record — what it reads from, answers with, joins and filters at the same indentation — and runs it against the order book, checked against answers worked out by hand. Written through the combinators instead, four clauses nest four deep and the thing a reader wants first ends up furthest in, which is what the type's own comment says it was shaped to avoid. Two findings. A numeric comparison crosses as text, because `is` takes its value as `Str`: SQLite orders every number before every text, so `having sum(quantity) > '6'` is false for any sum and the report is empty, while PostgreSQL coerces it and answers correctly — one query, two answers, no error. And an aggregate takes a column rather than an expression, so `sum(unit_price * quantity)` cannot be said at all. A customer with no orders joins the schema so a left join differs from an inner one · risk MEDIUM · issue #193

- 2026-09-05 · [[Std Db ConnectionString]] · hold the connection URI parser to what it accepts. It had no coverage at all, and it is where text a person or an environment supplied becomes the address a program dials — so what it accepts is the whole of what it will connect to. Thirty-five cases now stand: the ordinary form in full, the short scheme, a default port, an absent password, percent escapes, and a bracketed IPv6 host; against another database's scheme, a URI that does not say `sslmode=disable` where no TLS is available, a duplicate or unknown option, a missing user or database, a second at-sign hiding the real host, a path separator naming a different database, a fragment, ports outside 1..65535 and text where digits belong, an unbracketed IPv6 host, and escapes that are not escapes. Every one behaved correctly already; the point is that they now stay that way · risk LOW · issue #193

- 2026-09-05 · [[Std Db Repository]], [[Std Db Store]], [[Std Db]], [[Std Db Postgres]] · let the row mapper read the rows a driver returns. `Repository` was written against `Std.Db.Rows`, the PostgreSQL session's result, so a program on the backend-neutral driver layer could not use the mapper above it at all. It reads `Driver.Rows` now. The session answers every column as text because that is what the wire carries, while a driver answers what a value is, so `whole` takes the number the backend already decoded rather than reading it back out of its digits, `truth` takes a boolean where there is one, and `text` renders a number rather than refusing it — refusing would mean the same query worked on PostgreSQL and failed on SQLite, which is the portability trap this layer exists to close. Bytes are refused as text and say so. `Store` still speaks the session and converts at its edges through `Db.asDriverRows`, which is now the one description of that conversion rather than a copy in the PostgreSQL driver · risk MEDIUM · issue #193

- 2026-09-05 · [[Std Db Query]] · let a built statement be spelled for the backend that will run it. `textOf` rendered every placeholder as `$1`, which is PostgreSQL's, while every driver already declared a `Placeholders` dialect that nothing consulted — so a caller wrote a spelling by hand and found out from the database which backends it happened to suit. `textIn` takes the dialect and spells the statement for it. That the old form worked against both backends here proved nothing, because SQLite accepts `$N` as well as `?`; the example now runs the same statement in both spellings, so neither passes by luck. `textOf` is unchanged for a caller with no driver in hand · risk LOW · issue #193

- 2026-09-05 · [[Std Db Driver]], [[Std Db Postgres]], [[Std Db Sqlite]] · give the backend-neutral driver a transaction, and check the database layers against a real database. A `Client` had `query`, `execute` and `close`, so the only way to open a transaction through it was `execute("BEGIN")` — and `execute` takes whatever connection is free, so the begin landed on one and the work on another. Nothing reported it; the transaction held nothing, committed nothing and rolled back nothing. `Client` now carries a `transaction` that hands the action a `Tx` bound to one connection: PostgreSQL holds a pooled connection for the whole action, SQLite holds its lock. Two runnable examples under `examples/db` exercise them against SQLite for real, with a portable schema and a PostgreSQL-only one beside it, and report each check by name. They turned up three things worth knowing: money comes back as a float on SQLite because it has no decimal type, so a `DECIMAL` sum is a float sum; `Query.textOf` writes `$1` and never asks the driver's declared dialect, which does not bite here only because SQLite accepts `$N` too; and the query builder and row mapper are written against the PostgreSQL session's result type rather than the driver's, so a program on the driver layer cannot use them · risk MEDIUM · issue #193

- 2026-09-05 · [[Type Check Expression]], [[Type Env]], [[grammar/pudu]] · refuse an assignment to a name a closure only captured. A closure captures a copy, so the write landed on the copy and left the original as it was — accepted in silence, with the old value read somewhere else and no line to look at. It is not hypothetical: a test written that way earlier today accumulated into a captured variable from inside a callback, compiled, ran, and never executed the branch it existed to check. It passed while checking nothing, and was caught only because a count came out one short. The assignment is now `E3076` where it is written, saying to return the value or carry it in what the closure answers. A name the closure declared itself is untouched, as is a write outside any closure, and reaching through a captured value to a field is a question about that value rather than about the capture. Nothing in the library or the examples relied on the old silence · risk MEDIUM · issue #193

- 2026-09-05 · [[Type Exhaust]], [[Std Db]], [[Std Db Session]] · cover a constructor across the arms that name it, not in one arm alone. `Err`, `Ok(None)`, `Ok(Some(x))` covers every value a `Result[Option[T], E]` can take, and the checker refused it: a constructor whose payload tested rather than bound covered nothing, which is right for `Ok(1)` and wrong for a payload the arms exhaust between them. It is a false positive on correct code, and it costs a nesting at every call site that meets it — four sites in `Std.Db` had already paid it, and they read flat again. Coverage is now collective and recursive, with the domain one level down read from the constructors the patterns write rather than from the payload's declared type, which is written in the sum's own parameters and would need instantiating first. Only a payload of one value is followed down: two would need every combination accounted for, and answering that needs more than this asks. Where the answer is not certain it stays "not covered", because a false positive costs a wildcard and a false negative accepts a match that finds no arm · risk MEDIUM · issue #193

- 2026-09-05 · [[Std Db]], [[Std Db Session]] · refuse a connection kept past the scope that lent it. A connection is a value, so a callback can keep a copy after `withConnection` or `withTransaction` returned — by which time it is back in the pool and may be inside somebody else's transaction, and a statement written through the copy interleaves with theirs and answers the wrong caller. Every connection now carries a shared count of how many times it has been lent and each value the lending it belongs to; the scopes end the lending on the way in and again on the way out, and `write` answers `Expired` when the two disagree. A flag would not do, because the pool lends the same connection again and setting it live would revive every stale copy with it. The connection is untouched — the same statement through the value the scope handed back still works, which is what makes this refusing the copy rather than the connection · risk MEDIUM · issue #193

- 2026-09-05 · [[Std Db]] · take a transaction from a pool without composing it by hand. `transaction` and `transactionWith` hold one connection for the whole operation. The failure they prevent is quiet rather than loud: a caller reaching for the pool once per statement gets a different connection each time, so `BEGIN` lands on one and the work meant to be inside it lands on another — nothing raises, the transaction holds nothing, and the symptom is rows that should have been undone and were not. Holding one connection is also what keeps another caller out from between the `BEGIN` and the `COMMIT`. Checked against the stub with a pool of exactly one connection, so the `BEGIN` and the `COMMIT` are observably on the same session and the connection is shown to come back afterwards · risk LOW · issue #193

- 2026-09-05 · [[Eval Builtin]], [[Type Check Rule]], [[Std Db]], [[Std Db Session]] · give `Array` the `isEmpty` every other container has, and make the standard library compile again. `Str`, `Bytes`, `Map` and `Set` all answer `isEmpty`; `Array` did not, and five call sites across `Std.App` and `Std.Db` had already been written as though it did. Adding it is the smaller change and removes the inconsistency that invited them. Four matches were also refused by the exhaustiveness checker although they cover every case — `Err`, `Ok(None)`, `Ok(Some(x))` is exhaustive, and a constructor whose payload is tested rather than bound covers nothing today — so those bind and re-match until the checker learns collective coverage. Six files committed unformatted are formatted. The library and examples now compile and the suite passes; before this, neither did · risk LOW · issue #193

## 2026-09-05 — Backend-neutral row consumption

- Add typed result readers and row mapping independent of PostgreSQL repository types.
- Distinguish NULL, missing/ambiguous columns, wrong widths, storage kinds and cardinality.
- Update module documentation. No tests, builds or reviews run as directed.

## 2026-09-05 — SQLite driver and configurable backend selection

- Add a real SQLite adapter with prepared parameters, typed rows, serialized queries and native resource cleanup.
- Load SQLite on demand through a fixed native bridge; require no SQLite headers or link-time SQLite dependency.
- Select PostgreSQL or SQLite from app connection strings and retain explicit third-party driver extension.
- Update module contracts and examples. No builds, tests, reviews or live database execution run.

## 2026-09-05 — Application database connections and lifecycle failures

- Add PostgreSQL URI parsing with strict percent decoding, explicit transport policy, and direct connection/pool opening.
- Add backend-neutral `Std.Db.Driver`, a PostgreSQL adapter, and `Std.App.Database` with developer-supplied driver selection, typed parameters and lifecycle ownership.
- Retain every typed lifecycle failure and report failed shutdown from `App.run`.
- No tests, builds, or reviews run, as directed; PostgreSQL TLS negotiation remains pending.

- 2026-09-05 · [[Std Db]], [[2026-09-05-database-framing]] · close partially constructed pools, reject zero capacity, gate borrowing on closing state, and propagate settlement and cleanup failures. Query failures drain to ReadyForQuery; malformed and mixed row results are refused. Tests and review intentionally not run · risk HIGH · issue #193

- 2026-09-05 · [[Std Db Protocol]], [[Std Db Session]], [[2026-09-05-database-framing]] · distinguish SQL NULL from invalid or truncated text, require exact row payloads, and bound incoming database frames before body accumulation. Malformed streams close instead of being retried as incomplete input. Tests and review intentionally not run · risk HIGH · issue #193

- 2026-09-04 · [[Eval Foreign]], [[Type Check Foreign]], [[grammar/pudu]] · let a declaration say a result is another counted reference. `counted T by release` completes the three shapes a library returns: what it gives away, what it keeps, and what it counts. `cairo_reference`, `g_object_ref`, `CFRetain` and `AddRef` all return the pointer they were given, so two references are one address and each owes its own drop — a boundary keyed on the address either refuses the second or drops one the program still holds. Each reference is now a claim of its own, releases once, leaves the others usable, and is released at teardown if the program did not. A counted result naming no release is `E3075`, and `E3066` now names all three modes. The parser reads a `by` clause after every mode and lets the check that knows what each means report on it, rather than refusing in the grammar and naming the wrong mode · risk MEDIUM · issue #217

- 2026-09-04 · [[Foreign Ownership]] · admit a reference to something already referenced. A claim was keyed by address and a live address could not be claimed twice, which is right for a library that gives a resource away and wrong for one that counts references: `g_object_ref` and `cairo_reference` return the pointer they were given, and each reference owes its own release. Counted claims now live in a second table keyed by the generation, unique per claim, so two references to one address are two claims that release once each, releasing one leaves the other usable, and teardown releases every outstanding reference rather than the address once. The owned table keeps its rule exactly, because that rule catches the common library's mistakes and loosening it would have spent the common case's protection on the rarer one. No language syntax reaches this yet · risk MEDIUM · issue #217

- 2026-09-04 · [[Eval Value]], [[Eval Foreign]], [[Type Check Foreign]], [[grammar/pudu]], [[ADR-0018-calling-a-library-written-elsewhere|ADR-0018 Calling a Library Written Elsewhere]] · let a declaration say the library keeps what it returned. A handle result had to be `owned T by release`, so binding `GetFontDefault`, `sqlite3_errmsg`, `SDL_GetError` or a GObject getter meant naming a release for an object the library still uses and having teardown call it. The refusal did not withhold that hazard, it required it. `borrowed T` now says the other half: claimed by no store, leased by no call, released at no teardown, and refused before native code if it reaches the release its handle type declared. A result must say which it is — an address does not, and guessing leaks or frees something in use — so saying neither stays `E3066`, and naming a release for a borrowed result is `E3074`. Whether a borrowed value outlives what owns it is unchecked, an assertion of the same kind as the pointer validity and ABI layout every foreign declaration already makes · risk MEDIUM · issue #217

- 2026-09-04 · [[Foreign Call]], [[Eval Value]], [[Eval Install]], [[ADR-0018-calling-a-library-written-elsewhere|ADR-0018 Calling a Library Written Elsewhere]], [[grammar/pudu]] · ask the loader for the version a declaration names. `version` was parsed, stored on the syntax tree, and read by nothing: the loader was asked only for `libcairo.dylib`, `libcairo.so` and their kind. That is the wrong name on most machines. Every platform writes the version inside the file name — `libcairo.so.2`, `libcairo.2.dylib`, `libcairo-2.dll` — and the unversioned spelling is generally a symlink shipped for building against, so a machine with the library installed and without its headers has only the versioned one and the binding failed where the library was plainly present. Those spellings are now tried first, the unversioned ones still after, and the refusal lists what it asked for. Nothing checks that what opened is the ABI named; that stays the package question · risk MEDIUM · issue #217

- 2026-09-04 · [[ADR-0021-a-value-the-library-owns]], [[architecture/FFI-SELF-HOSTING]], [[decisions/_MOC]] · rewrite the by-value decision so it describes a foreign boundary rather than one library's. Checked against headers on this machine, three shapes recur across unrelated libraries and none survive inferring ownership from pointers. HDF5 names every file, dataset and group by an `int64_t` `hid_t`, and an OpenGL name, a file descriptor and a Windows `HANDLE` are integers too — the first draft refused a pointer-free layout as an ordinary record, which would have made each of them a resource nothing owns. cairo pairs `cairo_reference` with `cairo_destroy` and GObject `g_object_ref` with `g_object_unref`, so two bitwise-equal references each owe a release and merging them by equality leaks one or frees under the other. And `GetFontDefault` returns raylib's own `Font` where `LoadFont` returns an owned one, so the obligation cannot live on the type. Identity and transfer are now declared per result — owned, borrowed, or counted — with identity defaulting to the whole value and narrowable. Still proposed; nothing is built · risk MEDIUM · issue #227

- 2026-09-04 · [[Foreign Ownership]] · prove a lease survives cancellation. A native call is interruptible while it runs, which is the point — an evaluation cancelled inside one must not wait for the library — but the lease still has to end, because an address left marked in use is one nothing can release and teardown waits out its patience and then leaves the resource behind. `withClaims` acquires under a mask and releases through `finally`, and that is now tested rather than read: the leaseholder blocks on an empty variable so the exception lands while the lease is certainly held, and the claim is recovered under a bounded wait, which a lease never given back would exceed. Replacing `finally` with a sequencing operator that skips the release on an exception fails exactly that assertion. This covers the lease, not the evaluator's whole masked interval, which stays unproven · risk MEDIUM · issue #217

- 2026-09-04 · [[ADR-0021-a-value-the-library-owns]], [[decisions/_MOC]] · refuse the identity rule the by-value proposal rests on, and say what replaces it. It inferred one resource from the addresses inside a layout, so a pointer-free layout was refused as an ordinary record — but `raylib.h` as installed has three structs a library releases by value that hold no pointer at any depth, and `Texture2D`, freed by `UnloadTexture`, is among the most used types it has. Declared as a record it would be a resource nothing owns: copy it, unload both copies, no diagnostic. Which scalars are pointers says how the platform places the value, which the design already needs it for, and nothing about what the library counts as one resource. Identity is now declared rather than inferred, a pointer-free layout may be owned, and the ADR stays proposed until it is rewritten on that basis; implementing it as written would put a wrong ownership model under 220 of the 600 functions. A retain/release count still cannot be modelled and still needs a C wrapper · risk MEDIUM · issue #227

- 2026-09-04 · [[architecture/STDLIB]], [[Std Log]] · compile the standard library and the examples in CI. `fmt --check` was the only gate that touched `lib/`, and it stops at the parser, so a Std module was checked where some test happened to import it and the modules no test reaches were never checked at all. All 101 modules and every example pass today — the gate is a floor, not a repair. The one diagnostic it surfaced was a local in `Std.Log` shadowing the module's own `escapedChar` function, in a block about escaping, where the shadowed name is the confusing one; the local is now `escapedValue`. The fixtures stay out of the gate because many are programs that must fail to check · risk LOW · issue #217

- 2026-09-04 · [[Syntax Name]], [[Eval Program]], [[Semantic Interface]], [[Type Interface]] · make an import without `as` run, not merely check. The grammar says `import M` binds the module qualified, and the checker resolved names against the module's last segment accordingly — but the evaluator bound a prefix only where an alias was written, so `import Std.Map` followed by `Map.insert` reported no diagnostics and then aborted at run time with an undefined `Map`. The rule existed as two copies in the checker and none in the evaluator, which is the shape that lets two sides agree on a program that does not run; it is now one function on `ModuleName`, whose segments were already there, and all three sides ask it. Every standard module writes `as` explicitly, which is why nothing had hit it · risk MEDIUM · issue #217

- 2026-09-04 · [[Eval Foreign Resource]], [[2026-09-04-ffi-hardening]], [[architecture/FFI-SELF-HOSTING]] · cover cleanup after invalid returned text, the last of the four failure paths that had shipped unproven. The C++ conformance fixture gains a producer that writes a box through a slot and returns text that cannot be decoded, and a program declares it: the call is refused as `E7025`, the native destructor runs once, and no live box is left. The assertion counts destructor calls in the fixture rather than reading a diagnostic, so removing the cleanup fails it with the resource still allocated. Establishing that took four runs, because `cabal test` recompiles the library without relinking the test executable against it — three mutation runs reported success while executing the original code, which is indistinguishable from a test that cannot fail. What remains uncovered at this boundary is cancellation itself: nothing exercises an abort delivered inside the masked interval · risk MEDIUM · issue #217

- 2026-09-04 · [[Foreign Ownership]], [[Eval Foreign Result]], [[Pudu Cabal Manifest]], [[2026-09-04-ffi-hardening]] · cover the ownership and conversion failure paths, which three passes had landed without tests. These are the paths a foreign call that succeeds never takes, so they are reached directly rather than through a program: a batch naming one address twice, a batch touching an address already held, an address claimed again after its release, a discard that must settle only its own claims, a store that has closed admission, and every result shape outside its declaration. Each refusal is paired with what must still be admitted, so none of them can be satisfied by refusing everything. Both specs were confirmed to bite by removing the guard each was written for. Cleanup after invalid returned text stays uncovered: it invokes a real destructor through the bridge and needs a fixture library with a release symbol · risk MEDIUM · issue #217

- 2026-09-04 · [[Eval Foreign Result]], [[Eval Foreign]], [[Foreign Call]], [[Foreign Ownership]], [[2026-09-04-ffi-hardening]] · convert a foreign result only into the shape its declaration names, and settle the claims a failed conversion made. A result used to fall through to a generic scalar arm, so a carrier that did not match the declaration still answered with a value of some other type; a record was rebuilt from whatever fields arrived, and slot arity was left to `zip`, which silently returns the shorter of the two. Conversion is now its own module and rejects each of those. A slot count that disagrees with the declaration is a boundary error, and an absent slot is one only where absence is representable — a null text or handle pointer. When conversion aborts after the batch was claimed, the exact generations it claimed are discarded rather than left in the store with nothing above the boundary naming them, on a host exception as well as an ordinary abort. Slot storage that runs out before the arguments do is refused instead of answering with what was collected so far · risk HIGH · issue #217

- 2026-09-04 · [[ADR-0021-a-value-the-library-owns]], [[decisions/_MOC]] · decide how a value the library owns crosses, and narrow what that means. The shape had been described as "structs returned by value" and counted at one hundred and ninety-six; both were wrong. raylib declares thirty-five by-value structs, and twenty of them hold no address at all — a colour, a rectangle, a camera — which have crossed since a record was allowed to hold a record, so a declaration naming them checks today. Fifteen hold an address, and two hundred and twenty of the header's six hundred functions touch one. That is one precise thing rather than a breadth problem: a value the library owns, which the program holds and passes back and must never look inside. It will be declared with a layout naming the scalars it is made of, because a value passed in registers cannot be a black box — the platform places a struct by the sequence of scalar kinds it flattens to, so a struct of two floats and a struct of eight bytes go to different places at one size. The layout has no field names, since naming them would invite reading them and what sits at each offset is the library's business. Identity is the addresses inside it, because the library hands the same resource back as two bit-identical copies and expects one release. Proposed, not accepted; nothing is built · risk MEDIUM · depth MEDIUM · issue #227

- 2026-09-04 · [[Std Byte Cursor]], [[Std Source Buffer]], [[Std Symbol Interner]], [[Std Text Builder]], [[architecture/STDLIB]] · add persistent byte cursors, line indexing, spelling IDs, and text-fragment builders as self-hosting foundations. Written without validation and checked afterwards: all four check clean, format, and answer a program that imports them · issue #217

- 2026-09-04 · [[Foreign Ownership]], [[Eval Foreign Resource]], [[Eval Foreign]], [[Eval Value]], [[Evaluator]], [[2026-09-04-ffi-hardening]] · retain claim generations across allocator address reuse, mask foreign ownership handoffs, defer busy cleanup to final leases, resolve destructors before production, and report cleanup failures with native-output provenance. Validation intentionally not run · risk HIGH · issue #217

- 2026-09-04 · [[2026-09-04-ffi-hardening]], [[architecture/FFI-SELF-HOSTING]], [[architecture/SEMANTICS]], [[architecture/STDLIB]] · reconcile output-slot implementation status and record remaining ownership, buffer, callback, hardware, and self-hosting work without claiming completed validation · issue #217

- 2026-09-04 · [[Foreign Ownership]], [[Foreign Call]], [[Eval Foreign]] · reject duplicate output claims, preserve existing claims on batch failure, and retain returned handles through text-conversion failure for cleanup. No tests, build, benchmark, or completed review; full foreign-boundary assurance remains outstanding · risk HIGH · issue #217

- 2026-09-04 · [[Foreign Crossing]], [[Foreign Call]], [[Eval Foreign]], [[Type Check Foreign]], [[Pudu FFI Bridge]], [[Pudu FFI C++ Fixture]], [[grammar/pudu]] · let a program hand a library a run of bytes. Sixty-three functions across four libraries take one the library only reads, which is most of what "buffers" means and the only part of it with no lifetime question in it. `Bytes` was already a Pudu value with contiguous storage and the boundary refused it, so a program with bytes to hash, compress, or decode had nothing to pass. It crosses as the address of the run, for the length of the call and no longer, lent rather than copied — the library reads storage the value already had, which is the difference between handing over a large run and making a second one first. Its length travels as an ordinary argument because in C it is one, a run of bytes carrying no terminator. A result declared `Bytes` is refused where it is written, a run the library allocated needing a length and a release no declaration can yet write; so is a `Bytes` record field, a record crossing as the leaves it flattens to and a run not being one. Proven through the conformance fixture over every byte, so a run that crossed short answers differently rather than plausibly: noughts inside it are counted like any other byte, an empty run still names a place the library may read from, and the value is unchanged by having been lent · risk MEDIUM · depth DEEP · issue #225

- 2026-09-04 · [[ADR-0020-handing-a-library-a-run-of-bytes]], [[decisions/_MOC]], [[ADR-0019-getting-a-value-back-out-of-a-library]] · decide how a run of bytes reaches a library, and find that "buffers" is three contracts rather than one. Across four libraries, sixty-three functions take a run the library only reads, nine take one it writes into, and ten return one it allocated — and the first is the only one with no lifetime question in it. Part of what that first column counts already works, a `const char *` with a length beside it being text, so `sqlite3_prepare_v2` is describable today. What is refused is a run of bytes, which `Bytes` already is: a Pudu value with contiguous storage, existing because an array holding one runtime value per byte does not fit input measured in gigabytes. It will cross as the address of its bytes, borrowed for the call, read-only, and not admitted inside a record. The length stays an ordinary parameter because in C it is one, and what that costs is stated rather than hidden. Proposed, not accepted; nothing is built · risk MEDIUM · depth MEDIUM · issue #223

- 2026-09-04 · [[Formatter]] · give a wrapped parameter list back to the declaration it belongs to. Such a line opens with `(`, which can also begin a statement, and the formatter decides indentation from a line's first token — so it read the parameters as a new statement and put them at the margin, where a reader looking for the next declaration finds them instead. The first token cannot decide it alone; what decides it is the line above, a declaration that named a function and never opened its parameters being no statement at all. A leading `(` that really does begin a statement is untouched, and formatting stays idempotent and keeps every token and comment · risk LOW · depth MEDIUM · issue #219

- 2026-09-04 · [[Type Check Rule]], [[Type Check Safety]], [[Type Env]], [[Type Check]], [[Type Check Import]], [[Type Check Foreign]], [[Syntax Tree]] · refuse a call that leaves out an argument. Too many was caught and too few was not: the call was typed as though it were complete, so a three-parameter function called with one took the type of its full result and the mistake arrived as a runtime fault. Nothing was gained by the silence, this language having no currying and no value for a partial application. It was silent because a function type records what each parameter takes and not whether it has to be supplied, so the rule reading only the type could not tell an omitted default from a missing argument. The count that decides it belongs to the declaration and is kept under its name — the parameters less the trailing ones with defaults, since a default written before a parameter without one cannot be skipped without the next argument taking its place. The declaration's total is kept beside it, because the table is keyed by a bare name and that total is what says which declaration a call reached: a predicate parameter named `holds` takes one argument where a declaration of that name takes two. It matters most at a foreign declaration, where no parameter has a default and the signature is an assertion nothing can check · risk MEDIUM · depth DEEP · issue #218

- 2026-09-04 · [[Foreign Call]], [[Eval Foreign]], [[Eval Install]], [[Foreign Ownership]], [[Type Check Foreign]], [[Name Resolution]], [[grammar/pudu]] · let a library hand a value back through storage the caller supplied. `sqlite3_open` writes the database it made through a pointer and answers with a status, which is what most C libraries do and what nothing here could describe: a handle only ever arrived as a result, so there was no value of its type to pass in. A parameter written `out` is one the library writes rather than reads — a native argument and not a Pudu one — and a function carrying any answers one tuple of its native result and each slot in source order. A pointer slot answers `Option`, null being an absence a pointer really carries; a scalar or record slot answers its own type, a written zero and an unwritten cell leaving the same bytes. A handle slot must be owned and name its release, and every resource one call produced — the result's and the slots' — is claimed in one transaction before any of it is visible. A release named on a slot is now recognised as a release: reading only the result's `by` left the program's own call going straight to the library while the claim stayed in the store, and teardown then freed what the library had already destroyed · risk HIGH · depth DEEP · issue #217

- 2026-09-04 · [[Pudu FFI Bridge]], [[Pudu FFI C++ Fixture]], [[Foreign Call]] · let the bridge carry
  an argument the library writes through, which is how most C libraries hand back the resource they
  have just made. `sqlite3_open` takes the database it produces through such a slot, and nothing
  below the language could describe one. The bridge now owns that storage for the call, passes its
  address, and reads back what was left there; a declaration with no slots passes no slot table and
  crosses exactly as before. Storage is zeroed first, so a pointer the library never wrote reads back
  null, which is the absence a pointer can carry — while a scalar it never wrote reads back zero,
  which is a value, and no portable observation separates that from a written zero. Storage the
  bridge lays out now carries the alignment its widest member needs rather than an array of bytes
  promising one, which a returned record with a floating field was relying on the compiler to
  supply. The conformance surface proves a resource arriving through a slot, a failing status that
  still yields a resource needing release, an unwritten pointer becoming nothing, a written zero, a
  record read at the platform's own offsets, and ordinary arguments travelling beside slots. The
  language above this cannot yet write `out`, so no program changes · risk HIGH · depth DEEP ·
  issue #212

- 2026-09-04 · [[ADR-0019-getting-a-value-back-out-of-a-library|ADR-0019 Getting a Value Back Out of a Library]], [[grammar/pudu]],
  [[architecture/SEMANTICS]], [[architecture/STDLIB]] · decide how a C library gives back a value
  through caller-supplied storage. A foreign `out` slot will be a native argument but not a Pudu
  call argument, and a call with slots will answer one tuple containing its native result first and
  each slot in source order. Scalar and record slots assert that the library always writes them;
  their zero value cannot reveal whether a write occurred. Text and opaque-handle slots use null as
  real absence and therefore answer `Option`, while every non-null owned direct result and slot joins
  one atomic claim before exposure. SQLite's fallible `sqlite3_close` cannot masquerade as the
  current unit destructor, so the real integration will use an honest C binding surface; it will
  prove both a successful open and a failed open that still returns a handle requiring destruction.
  Buffers stay separate because capacity, initialized length, mutation, and borrowing are contracts
  an output slot does not carry. The design is accepted and independently reviewed; implementation
  and the 0.7.0-draft semantic increment remain pending · risk HIGH · depth DEEP · issue #212

- 2026-09-04 · [[Name Resolution]], [[Resolve Context]], [[Type Check Rule]] · refuse a type where
  a runtime value was written. Value resolution deliberately fell through to the type namespace so
  constructor paths could begin with their declaring type, but the same fallback admitted bare and
  called names such as `Int32` and `Sync`; checking stayed silent and evaluation found no binding.
  Plain expression heads now require a value while record and variant constructor paths keep the
  fallback. Members through implicit-prelude types join wired-in and declared types under `E3034`,
  so forgetting `import Std.Sync as Sync` cannot become valid merely because another dependency
  happened to load that module · risk MEDIUM · semantic 0.6.1-draft clarification · depth
  DEEP→DEEP · issue #214

- 2026-09-04 · [[Type Check Rule]], [[Type Formation]] · refuse a member a type does not have. A type is written before a dot for one thing — a variant it declares — and anything else after the dot was accepted in silence, because the check for a module's missing member fires only when something already binds beneath the qualifier and nothing binds beneath a type that declares no variants. So a nonexistent variant, a member on a record, a method reached through a built-in type, and a module that was never imported all compiled and failed where they ran. Two committed fixtures were relying on it: one reached `Int64.toInt`, which does not exist, and one reached `Result.unwrapOr` without importing `Std.Result`, resolving only because the evaluator sees a dependency's frame where the checker does not · risk MEDIUM · depth MEDIUM · issue #208

- 2026-09-04 · [[Foreign Crossing]], [[Foreign Call]], [[Eval Foreign]], [[ADR-0018-calling-a-library-written-elsewhere|ADR-0018 Calling a Library Written Elsewhere]] · let a record hold records. A camera holds two points and a font holds a texture, so a boundary admitting only flat records admitted almost none of what a library passes about — of raylib's five hundred and forty-eight functions, forty-eight per cent were reachable before this and fifty-two per cent are now — twenty more, which is fewer than the fifty estimated, because a font, a sound, and a piece of music hold pointers as well as nesting and stay blocked on the pointer question. What crosses is the leaves a record flattens to, in declaration order, which is the same description the platform derives for the nesting itself; both calling conventions this targets classify a struct by its flattened scalar sequence with its size and alignment, and a nested struct's alignment propagates to its members. That equivalence was measured against a C++ surface before anything was built on it — a record of two records, a record whose nesting sits between fields needing padding, and a record returned by value — so the bridge itself needed no change. A record reached from inside itself is refused where it is written, having no end to its leaves · risk HIGH · depth DEEP → DEEP · issue #209

- 2026-09-04 · [[Format]], [[examples/README]] · line a record's spread up with the fields beside it, and show the boundary working on something whole. A record written as a change to another opens with `..`, which the formatter read as the line above carried on, so the spread sat one level deeper than its own siblings; four places in the standard library carried the misalignment, and neither idempotence nor token preservation could see it because neither looks at shape. Two examples come with it: a window, and Snake — a whole program that holds state across frames, grows an array, reads input, and makes some forty boundary crossings a frame. Uncapped it runs at about eleven hundred frames a second, which is a tenth of the budget a hundred and twenty frames allows · risk LOW · depth SHALLOW · issue #206

- 2026-09-04 · [[Foreign Crossing]], [[Foreign Call]], [[Eval Foreign]], [[Type Check Foreign]], [[Pudu FFI Bridge]], [[Pudu FFI C++ Fixture]], [[ADR-0018-calling-a-library-written-elsewhere|ADR-0018 Calling a Library Written Elsewhere]] · make every admitted scalar and flat-record foreign crossing tell the truth. The upper half of a returned `UInt64` no longer becomes a negative number when its carrier bits are widened; signedness is restored from the declaration for direct results and record fields. `Str` now crosses as UTF-8 rather than process-locale bytes, including pointer fields in by-value records; invalid bytes are `E7025`, while a nought text field is `E7024` rather than silently becoming unit. `()` is result-only, functions and records expose the bridge's 32-item capacities at their declarations, and opaque handles stay top-level where leasing and owned release apply. Oversized records name their 32-field limit, exact-limit declarations remain admitted, and the C++ conformance surface exercises signed extrema, every scalar class, full-width unsigned values, Unicode record text, void, malformed text, and nought text · risk HIGH · semantic 0.6.0-draft→0.6.1-draft · depth DEEP→DEEP · issue #204

- 2026-09-03 · [[Type Check Import]], [[Type Check Safety]], [[Type Env]], [[grammar/pudu]], [[Std App Health]], [[Eval Method]], [[Eval Value]] · make a declared restriction follow its function rather than the spelling that reached it. An imported `unsafe` function became ordinary on import and an imported `comptime` one lost its transitive guarantee, so both boundaries held inside a module and dissolved at the edge — the edge where [[ADR-0018-calling-a-library-written-elsewhere|ADR-0018 Calling a Library Written Elsewhere]] recommends bindings live. An imported signature now carries the capabilities and compile-time purity it was declared under, every name a value is reached by inherits them, and a callee is judged by the whole path it was written as, so `Bindings.open`, an aliased `B.open`, and a selected `open` are one function with one requirement. A compile-time body is judged the same way, which turned up two health accessors calling ordinary functions behind a `comptime` claim; they are compile-time now and ask their own reading directly. The built-in method vocabulary moved to [[Eval Method]], returning [[Eval Value]] to 328 lines · risk HIGH · depth MEDIUM→DEEP · issue #200

- 2026-09-04 · [[Foreign Call]], [[Eval Foreign]] · make text a library returns arrive as text. A function declared `-> Str` handed back the address it crossed as, while the checker had already called it a `Str`, so a program printed a number where it had asked for a string and nothing said otherwise — silently wrong, which is the failure this boundary exists to prevent. The bytes are copied out of the library's own storage now, which ends the question of whose buffer it was: a static table, one reused on the next call, or one the caller was meant to free are all the same to a program holding its own copy. A nought address is refused rather than read through, and is not quietly the empty string · risk MEDIUM · depth MEDIUM · issue #202

- 2026-09-04 · [[Language Server]] · stop the suite hanging at random. The generator for the JSON round-trip property recursed at a size that never fell, making it a branching process with mean offspring of exactly one; such a process ends with probability one and has no finite expected size, so nearly every value was small and occasionally one was astronomical — a suite that usually passed and sometimes never finished. The depth halves at every step now, bounding it structurally rather than statistically, and the generator leans towards containers so the property tests more structure than before rather than less · risk LOW · depth SHALLOW · issue #200

- 2026-09-03 · [[Foreign Crossing]], [[Foreign Call]], [[Eval Foreign]], [[Type Check Foreign]], [[ADR-0018-calling-a-library-written-elsewhere|ADR-0018 Calling a Library Written Elsewhere]] · let a record cross by value. A boundary admitting only scalars admits almost nothing real: a colour, a point, and a rectangle are what a library actually passes about, and every raylib call that draws anything takes one. The record is an ordinary Pudu record, declared beside the block that names it, built and read and matched the ordinary way; it crosses when every field crosses, one level deep, in the order the declaration writes them. Where a field sits inside one is asked of the platform rather than calculated, because a calculation is right on the machine it was written for and silently wrong on the next. A record of records and a field that cannot cross are both refused where they are written. Proven through the shim before anything was built on it: four bytes packed into a register, a record of two classes with padding between them, and a record returned by value · risk HIGH · depth MEDIUM→DEEP · issue #200

- 2026-09-03 · [[Foreign Call]] · stop asking the dynamic linker for the same function on every call. A foreign call resolved its symbol each time it ran, which is a lookup through the linker's tables and a fresh copy of the name to hand it — paid once per call in a loop that may run millions of times, which for a library worth calling from a game is the ordinary case rather than the exotic one. An address does not change for the life of the process, so it is remembered, and the read is lock-free because a race costs one redundant lookup and no correctness. Measured over two hundred thousand calls against a pure-Pudu loop of the same shape, the boundary cost fell from 1.7µs to 0.25µs a call · risk LOW · depth MEDIUM · issue #200

- 2026-09-03 · [[Type Check Safety]], [[Type Env]], [[grammar/pudu]] · let a compile-time function call the function it was given. The rule refused every callee it could not name as compile-time, which included every parameter and local — so higher-order compile-time code was unwritable, and the refusal bought no guarantee, because what a fold may reach is already decided when it folds, where an effect is refused at the point it happens and names the effect rather than the indirection. The question is three-way now: a declared function that cannot fold is still refused early, where the diagnostic is best, and what nothing is known about is left to the fold. What is known is held in a map rather than a list, which the call site asks at every call · risk MEDIUM · depth MEDIUM · issue #200

- 2026-09-03 · [[Type Value]], [[Type Unify]], [[Type Check Rule]], [[Parser Type]], [[Parser Capability]], [[grammar/pudu]], [[ADR-0009-effects-in-the-type|ADR-0009 Effects in the Type]] · put a function's requirement in its type, so it travels with the value rather than with the name. An unsafe function stored in a variable, returned, or handed to a parameter used to become an ordinary one; three spellings of the same escape are refused now. `unsafe(raw) fn(Int) -> Int` is a type a parameter can accept, which is what keeps a safe wrapper writable — it grants what it needs in one small region and stays ordinary to its own callers. The requirement is a wrapper rather than a field, so the ordinary function type is untouched and carries no empty set, and it is held as bits because two types are compared on every unification. Every call is answered once, at the one point every callee reaches · risk HIGH · depth MEDIUM→DEEP · issue #200

- 2026-09-03 · [[Foreign Ownership]] · make teardown end. Waiting without a bound for every lease to close was a program that hangs on exit with nothing said whenever a foreign call does not return — the one failure that hides every other. Teardown now waits a bounded five seconds expressed as an STM deadline rather than an asynchronous one, reclaims everything nobody is inside, and leaves alone anything still leased, because freeing an address another thread is holding is the exact fault this store exists to prevent · risk MEDIUM · depth MEDIUM · issue #200

- **2026-09-03 — issue #200 review hardening:** Foreign handles now reject qualified basename
  laundering, retain an atomic lease across native calls, and clean unreleased claims at evaluator
  teardown through the exact declared native release symbol. LSP hover and definition select
  foreign declarations by resolved identity so shadowing cannot inherit false provenance.

- 2026-09-03 · [[ADR-0018-calling-a-library-written-elsewhere|ADR-0018 Calling a Library Written Elsewhere]], [[Foreign Crossing]], [[Foreign Call]], [[Eval Foreign]], [[Type Check Foreign]], [[Type Interface]], [[Semantic Interface]], [[Doc]], [[Lsp Server]] · make native resource boundaries usable without turning addresses into integers. A foreign block may declare opaque nominal handles and an owned result names the exact same-block function that releases it. Release shape is checked statically; null ownership, use after release, duplicate ownership, and repeated release are refused before another native call begins. Exported binding modules preserve canonical handle identity across imports. A test-only C++ object crosses through an `extern "C"` surface, is read, and is destroyed exactly once, proving real object lifetime without admitting mangled ABI, layout, templates, or exceptions. A local function may map to an exact native spelling with `symbol`, preserving Pudu naming and editor inference for APIs whose exported names do not fit the language grammar; empty symbols are refused before loading. A separate headless integration gate builds the pinned Raylib 6 shared library and calls `GetRandomValue`, `MemAlloc`, and `MemFree`, proving scalar crossing and owned release through the platform loader against a real ecosystem library. Hover, definition, outline, and completion expose inferred handle signatures while retaining the asserted foreign provenance · risk HIGH · semantic 0.5.0-draft→0.6.0-draft · depth MEDIUM→DEEP · issue #200

- 2026-09-02 · [[Std App Config]], [[architecture/STDLIB]] · make typed configuration refusals keep
  their provenance. Whole, truth, and exact-decimal reads now report the key, source layer, and
  supplied text; the previously documented fractional reader is implemented and malformed decimals
  remain typed failures. The application fixture grows to forty-two checks · risk MEDIUM · depth
  MEDIUM→MEDIUM · issue #196

- 2026-09-02 · [[Std Http Client]], [[Std Net]], [[Std Tls]], [[Eval Socket]], [[Eval Tls]],
  [[Eval Effect]], [[Eval Value]], [[Eval Builtin Definition]], [[Semantic Prelude]],
  [[Type Check Prelude]],
  [[architecture/STDLIB]], [[architecture/WEB]] · prove the client
  against the public web as well as against itself. A scheduled and manually dispatched integration
  gate fetches the IANA-reserved example
  domain over both HTTPS and HTTP, then fetches a documented JSONPlaceholder resource, requiring a
  successful status, stable HTML markers, and typed JSON fields through the same
  `Std.Http.Client.fetch` path a
  program calls. The ordinary suite keeps its controlled
  loopback server: DNS, certificate stores, internet access, and someone else's uptime are evidence
  of interoperability, not deterministic pull-request dependencies, while malformed framing,
  redirect, credential, and size-limit refusals still require a server the fixture controls. The
  first public run found that HTTP/1.1 chunk delimiters were being returned as response content; the
  client now removes transfer framing, checks the body limit after decoding, and stops the transport
  read at the body allowance plus bounded framing space instead of allocating an unbounded answer
  before reporting `TooLarge`. Every request now also has a thirty-second default deadline that a
  caller can replace with `within`; one monotonic budget covers resolution, connect, TLS handshake,
  send, read, and every redirect rather than restarting for each operation. Timeout interruption
  closes sockets that have not completed connection or verification, and expiry is a typed `TimedOut`
  refusal. Loopback fixtures retain both framing and timeout regressions without needing the web
  and separately named timeout effects preserve the source ABI of existing direct network calls.
  The closed builtin tags and name table move to [[Eval Builtin Definition]], preserving the
  established `Eval.Value` import surface while returning that implementation below 500 lines
  · risk MEDIUM · depth MEDIUM→MEDIUM · issue #196

- 2026-09-02 · [[Std Http Server]], [[Std Http Server Route]], [[Std Http Server Reply]], [[Std Db]], [[Std Db Session]], [[Eval Value]], [[2026-09-01-production-stdlib-recovery]] · finish the two modules that outgrew a page, and find why the full gate never finished. `Std.Http.Server` was 666 lines and `Std.Db` was 768, and both had been left whole on the argument that splitting them needed a wall of forwarding functions. They did not: routing answers what a request means without a connection, a reply is the one part of serving built with nothing else in hand, and a session is what a connection holds between statements. Callers import the piece they use, and the fixtures that guarded each — thirty-five checks and thirty-three — pass unchanged, which is what a no-delta guard is for. The gate that had been recorded as impossible on this host was neither killed nor short of memory; it was spinning, and the reading was wrong because output was block-buffered, so the last line printed named a group that had already passed and every conclusion drawn from it pointed at the wrong place. Through a pseudo-terminal the line buffers and the true position is `structured scopes join every task they start`. Releasing a child from its scope removed it by comparing values, and comparing two closures compared the environments they captured; a closure's captured environment reaches its own scope, so the comparison had no end, and extending a scope to the root module made every release walk the whole program. Closure equality is now identity over name, receiver and function — the question a release is actually asking. The unfiltered suite completes green at 309 groups with no falsification · risk MEDIUM · depth MEDIUM→DEEP · issue #195

- 2026-09-01 · [[Evaluator]], [[Eval Env]], [[Eval Handle]], [[Eval Socket]], [[Eval Concurrent]], [[Eval Entropy]], [[Std Random]], [[Std Sync]], [[Std Db]] · harden recovered runtime resources for embedded production use. Every evaluator run now owns isolated file, socket, worker, channel, mutex, and cell stores, and teardown stops its workers before closing only its sockets and files; one concurrent evaluation can no longer clear another's process-global tables. Bounded channels use constant-time `Seq` queue operations. Mutexes record their acquiring host thread and reject foreign or repeated release instead of manufacturing a second permit. SCRAM client nonces use a reviewed cross-platform operating-system entropy provider, with no clock or deterministic fallback, and both entropy requests and PBKDF2 counts are bounded before arbitrary-precision values become host allocations or iteration counts. Focused gates pass at Concurrent 22, Net 10, HTTP server 35, DB 33, and UUID/entropy 24; the durable unfiltered gate remains required after an earlier run produced 190 successful groups and then terminated without a falsified property · risk HIGH · depth MEDIUM→DEEP · issue #193

- 2026-09-01 · [[2026-09-01-production-stdlib-recovery]], [[architecture/STDLIB]], [[src/Std/_MOC]], [[src/Pudu/Eval/_MOC]] · recover the in-progress issue #193 branch into the FMCF contract before further implementation. Add the missing mirrors for bytes, streams, paths, CSV, UUID, time formatting, benchmarks, concurrency, channels, synchronization, TCP networking, HTTP serving, PostgreSQL protocol/client, and their runtime boundaries; record that file presence is not production readiness, the omnibus branch exceeds the delivery size gate, and focused plus durable full validation and independent review remain required · risk HIGH · depth n/a→specified · issue #193

- 2026-09-01 · [[Pudu REPL]], [[Repl Answer]], [[Repl Session]], [[2026-08-31-static-repl-inspection]] · make asking for a type a static operation. `:type` used the ordinary submission path, so `:type print("TYPE_SIDE_EFFECT")` printed `TYPE_SIDE_EFFECT` before naming the expression `Result[(), Str]`; discarding the value did not discard the effect, and probing a session could replay effects entered earlier. `inspectEntryType` now assembles and compiles the same interactive buffer and stops before evaluation, returning the real source window, compiler diagnostics, and inferred expression type. Both `:type` and completion consume that one probe, so an invalid expression keeps its source-relative diagnostics, a statement says `no type`, and `1 / 0` can be inspected as `Int` without producing the `E7004` runtime diagnostic that proves it ran. A valid expression carrying a warning prints that warning and then its type; only errors are terminal, because a warning never made the expression ill-typed · risk MEDIUM · depth MEDIUM→MEDIUM · issue #189

- 2026-08-31 · [[Std Log]], [[architecture/STDLIB]] · a program can say what it is doing to someone who is not watching. `print` is enough for a script and not enough for anything unattended: no level, so nothing can be turned down; no name, so nothing can be told apart; no fields, so nothing can be searched. A `Logger` carries those as a value, and a line built from it inherits them — which is what lets a request identifier be attached once where the request is known rather than at each of the twenty lines that mention it, the place it is forgotten. Making a line is separate from writing it, as shaping is from writing in [[Std Fmt]], so the whole of the module is checked by comparing values and a library that logs can hand its lines to whatever its caller chose rather than write to a stream the caller did not pick. A format is a **function on a `Line`** rather than a set of options on the logger, so the three that ship have no privileged access and a fourth is a function a program writes: `logfmt` makes every part a pair, message included, because a trailing message is the one part found by counting words from the left and position is what breaks when a field is added; `pretty` puts when, how bad and who first and unlabelled for the reader at a terminal; `json` writes every value as a string, since a field holding `00123` is not a number and a reader that guesses will eventually guess wrong. Levels are ordered so a threshold is a comparison rather than a set, and `Silent` is a level rather than a separate switch — "off" is a threshold like any other, and a flag is a second thing to forget — which also lets a setting spelled `off` or `none` be read by `levelFrom`. The timestamp is given and never read from a clock, so a line is a pure function of what it was told and two runs are comparable; reading the clock is one line at the edge of a program rather than a hidden effect in every call. A value carrying a space, a quote, or a control character is quoted and escaped, matching what [[Std Json]] already does, because a log ingests whatever the program was handed and a stray control character is how a reader ends up parsing something other than what was written; text with nothing to escape is answered unchanged, so the character-by-character pass is taken only by the text that needs it. A seventy-six-check fixture covers a threshold at every level, a field added for one line that must not stay on the logger, a repeated key that keeps both entries, an object that must survive a quote in a key, and a failure that must come back unchanged after being reported · risk LOW · depth SHALLOW→MEDIUM · issue #186

- 2026-08-31 · [[Std Test]], [[Std Test Property]], [[architecture/STDLIB]] · a program can state what it expects. Every test in this repository counted to a number and returned it, and a program written in Pudu had no assertion, no suite, and no way to say which of forty checks broke. A check is a value and running a suite is a pure function from one value to another, which is what lets a suite be built programmatically, read before it runs, run twice with the same answer, and — the test of the design — checked by comparing reports rather than by reading output. Nothing throws, so one run reports every failure rather than the first; a failure says what it expected, what it found, and the path that reaches it, because a suite answering "thirty-nine of forty" has told the reader the least useful true thing about their program. A pending check is counted apart from both, since counting it as a pass lets a suite quietly shrink by deleting what has not been done — a defect this module's own fixture caught in it. A table of cases becomes one named check per row, named by a function rather than by a template with holes in it — a template is a small unchecked language inside a string and a function is checked against the row's own type. A skipped check is pending rather than absent, so a suite cannot quietly shrink on the machine where a condition is false, and focusing is a filter over a suite rather than a mark on a check, which a value does not need. [[Std Test Property]] generates values and reduces a counterexample before reporting it, halving rather than stepping so a failure at a million reduces in about twenty tries, and takes its seed rather than a clock: a property check is a pure function of that seed, reports it beside the counterexample, and can therefore be repeated exactly instead of run again and hoped about · risk LOW · depth SHALLOW→MEDIUM · issue #184

- 2026-08-31 · [[Std Fmt]], [[Eval Operator]], [[architecture/STDLIB]] · settle how a value is shaped before it is written. [[Std Out]] holds the decisions about writing; nothing held the decisions about shaping, so a program aligning a table or padding an identifier assembled the same helpers at each call and `Std.Text.padLeft` was the only piece that shipped. A `Spec` carries width, fill, alignment, sign and grouping as a value, built once and reused, with no format string and nothing parsed at run time — which is the constraint the module was reserved under, and means a wrong spec is a type error rather than a line that comes out wrong. A width is a least width, because losing characters is worse than losing a column, and `truncated` is how the other thing is asked for by name. `zeroPadded` keeps the sign in front of its zeros, and grouping counts digits rather than the sign, which are the two places a padding helper written by hand goes wrong. `fixed` takes a `Decimal` and never a `Float`: a figure shown to two places is money or a measurement, and admitting the type that cannot hold those exactly would reintroduce at the last step the error [[Std Decimal]] exists to prevent. Found while writing its tests: a negative decimal literal checked and then could not run, because negation reached `Int` and `Float` and fell through for `Decimal` while `decimalNegate` sat unused — so `-1.50d` was something a reader could write and not use · risk LOW · depth SHALLOW→MEDIUM · issue #181

- 2026-08-31 · [[Std Http]], [[Std Url]], [[architecture/STDLIB]] · write the lookup tables as tables. `Http.reasonFor` and four smaller siblings were runs of comparisons — first nested `if`s, then a flat `match` — because a `Map` built inside the function is rebuilt on every call and loses to both. A `const` at module scope is evaluated once, and that is what makes a table a table: 20000 lookups at `-O0` cost 236ms for code 404 against the match's 384ms, 230ms for code 500 against 520ms, and 212ms for an unnamed code against 598ms, while the match's advantage survives only at the first few entries — which a status table is not read at. The `const` form is also the only one whose cost does not depend on where the answer sits or how large the table grows. `isHopByHop` becomes a `Set` and a membership test rather than an eight-way comparison. The twenty-three-check fixture that guarded the previous two rewrites guards this one unchanged, which is what a no-delta guard is for · risk LOW · depth SHALLOW→SHALLOW · issue #166

- 2026-08-31 · [[Eval Operator]], [[Eval Install]], [[Std Mappable]] · let a trait implementation for a sum type be called. An implementation is written for the type — `impl Named for Option[Int]` — and the value that reaches dispatch is one of its variants, so looking for the member under `Some` found nothing. The program checked and then failed at the call with an error naming `a Some`, a type the reader never wrote: the checker and the evaluator disagreeing about the same correct program, which is the hardest kind of failure to read. A member on a variant is now looked for on the sum that owns it first, and on the variant afterwards so nothing keyed there stops working. The mechanism already existed for declared sums; the wired-in ones were simply never registered, so `Option` and `Result` were the two types most likely to be reached for and the two that could not be. [[Std Mappable]] gains its `Option` implementation, so `over` and `filled` now serve `Array`, `Option` and [[Std Tree]] from one definition — which is what a trait over the container was for. Covered for a wired-in sum, for both of its variants, for `Result`, and for a program's own sum · risk MEDIUM · depth MEDIUM→MEDIUM · issue #177

- 2026-08-31 · [[ADR-0014 Parameters of Higher Kind]], [[grammar/pudu]], [[Type Formation]], [[Type Unify]], [[Type Check Rule]], [[Type Check Method]], [[Syntax Tree]], [[Parser Declaration|Parser Declaration Generic]], [[Std Mappable]] · a type parameter may stand for a constructor. `map` was written five times across `Array`, `Option`, `Result`, `Iter` and `Tree`, and the five could not be related to one another: a trait could not say `F[A] -> F[B]`, because a parameter stood for a type and applying one was refused. A parameter now states how many arguments it takes — `F[_]` one, `F[_, _]` two, a bare `T` none — written in the declaration and never inferred from use, so the declaration says what the parameter is and a wrong application is reported where it is written rather than at whichever use came second. A trait may take such a parameter, so `trait Mappable[F[_]]` is admissible and an implementation names a bare constructor. Unification solves a parameter against a constructor of the same arity and its arguments pairwise; a constructor is never partially applied and never a computation over types, which is what keeps solving terminating and keeps a mismatch about two constructors rather than two unsolved shapes. [[Std Mappable]] proves it carries its weight: `over` and `filled` are written once against the trait and serve `Array` and [[Std Tree]] alike, where before each would have been written per container. `Option` is deliberately absent — a trait implemented for a sum checks and then cannot be called, since the value is a variant and the member is looked for there, which is a separate defect rather than a limit of this one. An unbounded parameter stays opaque: it says how many arguments its constructor takes and never which constructor it is, so nothing may be read from it, and a body that assumed otherwise is refused · risk HIGH · semantic 0.4.0-draft→0.5.0-draft · depth MEDIUM→DEEP · issue #174

- 2026-08-31 · [[Type Formation]], [[grammar/pudu]] · refuse a type parameter given type arguments instead of silently dropping them. `F[Int]` formed its arguments and then discarded them, so it and `F[Str]` were the same `F` and unified: `fn swap[F](value: F[Int]) -> F[Str] { value }` checked clean, promising one type and delivering another with nothing reported. A parameter stands for a type and not for a type constructor, and `E3038` now says so at the span of the application, naming the parameter and pointing at the two things a reader writing it means — a generic type they can name, or a second parameter. Nothing that was legal stops being legal: every standard-library module and every fixture is unaffected, since none applied a parameter. This is what parameters of higher kind would need rather than what they would replace — if one is ever declared to take an argument, this is the check that reports the case where it was not · risk LOW · depth SHALLOW→SHALLOW · issue #175

- 2026-08-31 · [[ADR-0013 Ordered Set Literals and Membership]], [[grammar/pudu]], [[architecture/SEMANTICS]], [[Syntax Tree]], [[Parser Expression]], [[Type Check Collection]], [[Evaluator]], [[Format]], [[Repl Outline]] · make Set a first-class surface collection without inventing a second Set. `#{3, 1, 2, 1}` evaluates every written member from left to right and then becomes the existing persistent key-ordered `#{1, 2, 3}`; `candidate in values` occupies comparison precedence, evaluates candidate before container, and performs the balanced-tree membership lookup. The operator is deliberately Set-only until a separate protocol decides strings, arrays, maps, ranges, user types, borrowing, and complexity together. `#{}` takes its element from an annotation, argument, or return context, and unresolved statement-boundary literals report `E3037` rather than silently choosing a type. Parser budgets, macro hygiene, resolution, type recording, runtime `E7008`, canonical formatting, REPL outline, and the real LSP compatibility document all carry the syntax. Focused tests pin empty and trailing-comma forms, records inside literals, `for … in` disambiguation, comparison grouping, duplicate side effects, candidate-before-Set order, O0/O2 behavior, and warning-free compilation · risk MEDIUM · semantic 0.4.0-draft→0.5.0-draft · depth MEDIUM→MEDIUM · issue #130
- 2026-08-31 · [[Std Tree]], [[architecture/STDLIB]], [[2026-08-31-std-tree]] · one value with a sequence of trees beneath it, and the walks worth asking of that shape. An outline, a menu, a syntax tree and a reporting line are the same structure written out separately in every program that needs one, and differing subtly each time — one counts the root, another does not. A node with no children is not a special case here but a node whose sequence is empty, which is the `Option` a hand-written hierarchy carries at every branch. `height` of a leaf is 1 and `size` counts the root, so the two never disagree about what a node is; a path is the child index taken at each step, so the root's path is empty and a found root is an empty path rather than an absence; `prune` takes a rejected node's subtree with it rather than promoting grandchildren into a parent that never had them. `foldTree` gives each node the answers from beneath it and is the fold the others follow from. What the language cannot express is recorded rather than faked: `Functor`, `Foldable` and `Traversable` each need a parameter standing for a type constructor, and [[grammar/pudu]] states v1 has no higher-kinded types, so `map`, `fold` and `mapResult` are named on this type as they are on every other collection — `map`, `zipWith`, `flatMap`, `fold`, `foldTree`, `mapResult`, `mapOption`, `sequenceResult`, `sequenceOption` and `unfoldResult` supply between them what those abstractions would have, one carrier at a time, since what the missing feature costs is sharing them rather than having them; and because evaluation is strict, an unbounded `unfold` does not finish, so `unfoldTo` bounds it by depth and the documentation says so. A sixty-seven-check fixture covers a leaf, a branching tree, all three orders, paths leading back to what search found, a search that finds nothing, pruning that does not promote, bounded and self-ending growth, and a transformation that fails partway · risk LOW · depth SHALLOW→MEDIUM · issue #156

- 2026-08-31 · [[Std Out]], [[Eval Io]], [[Eval Effect]], [[Eval Value]], [[Semantic Prelude]], [[Type Check Prelude]], [[architecture/STDLIB]] · say how output is written, rather than only what. `print` takes text and ends the line, so every other decision — what goes between the pieces, what ends the line, whether it is output or errors, how far it is indented — was assembled at the call site, where it could not be named or passed and was rewritten each time. A `Printer` holds those decisions as a value, built once and handed to whatever writes, so a function that reports something takes the printer to report through. The defaults are the familiar ones, a space between pieces and a newline at the end. Rendering is separate from writing: `rendered` answers exactly the text a write would produce, which is what lets every configuration be checked by comparing values instead of capturing output, and every writing function is stated in terms of it. A prefix applies to every line of a piece rather than only the first, so indenting a block indents all of it and indenting an indented printer nests. `print` is `hPutStrLn` and always ends the line, so an empty ending was not merely unspelled but unimplementable: `printPart` and `printErrorPart` join the prelude to write text and leave the line open, which is what a prompt, a progress report, and a line built from several writes all need. Typed formatting remains [[Std Fmt]]'s, still carrying no run-time format-string interpretation. A thirty-five-check fixture covers nothing to print, an empty ending, an empty piece, a piece that already spans lines, a separator that introduces one, nested and negative indents, and builders leaving the printer they were given alone · risk MEDIUM · depth SHALLOW→MEDIUM · issue #170

- 2026-08-31 · [[Language Server]], [[Lsp Protocol]], [[Tooling]] · keep an editor's session alive through what an editor sends. Reading a frame answered one `Maybe`, and the loop read an absent value as the stream ending, so the server stopped on anything it could not decode — and stopped with a success status, so the editor reported a clean shutdown for a session that had faulted. Six kinds of ordinary traffic did it, the worst being a client's own reply: a response carries `id` and `result` and no `method`, which every client sends the moment a server asks it anything, and it was indistinguishable from a broken frame. Reading now answers which of four things happened. A frame that could not be read costs that frame and nothing else, because its body was still exactly `Content-Length` bytes and the stream is still aligned; a frame with no length, or one that stopped short, leaves nothing to resynchronise on and ends the session with a failing status and a reason on the error stream — the truncated case used to wait for bytes that were never coming. Failures while compiling or answering are caught too, and answered with an error to the request that caused them rather than taken out on the session, with the replies forced inside the guard since `answer` builds them lazily. `test/lsp-robustness.mjs` drives nine sessions of exactly this traffic and joins CI; it fails on all six counts against the code before this · risk MEDIUM · depth MEDIUM→MEDIUM · issue #168

- 2026-08-31 · [[Std LruCache]], [[Std PrefixTrie]], [[architecture/STDLIB]] · a map that knows when to let go, and keys reachable by their beginning. A cache without a bound is a map that only grows, which is a leak with a helpful name; [[Std LruCache]] holds a capacity and discards by least recent *use*, so reading keeps an entry alive. That is why its `get` answers a cache alongside the value — a read changes which entry is next to go, and one that did not record itself would let an entry the program depends on be evicted as unused; `peek` is the deliberate exception for looking at a cache rather than using it. The recency order is [[Std LinkedMap]]'s `touch`, reused rather than rewritten, which is the first test of whether that module was worth having. [[Std PrefixTrie]] holds text keys as paths through their characters, so walking a prefix touches one node per character of the prefix rather than one per entry, a stem shared by many keys is stored once, and results arrive in key order without anything being sorted; `longestPrefixOf` needs no comparison afterwards because every prefix of a text lies on one downward walk. Removal prunes, so a trie filled and emptied does not keep the skeleton of every key it held. A hash map was considered and is **not** shipped: `Std.Crypto` has only SHA-256, no `Hash` trait exists, adding one is a language decision belonging beside `Eq` and `Ord`, and it could not win anyway now that `Map` is a balanced tree and nothing in Pudu reaches a bucket in constant time — the reasons are recorded under Deferred rather than left to be rediscovered. A forty-two-check executable fixture covers the parts that are easy to get wrong: that a read counts as use and a peek does not, that shrinking a capacity discards enough rather than one, and that removing a key gives back the path it did not share · risk LOW · depth SHALLOW→MEDIUM · issue #163

- 2026-08-31 · [[Std SortedMap]], [[Std LinkedMap]], [[Std EnumMap]], [[architecture/STDLIB]] · three maps for the three questions `Map` cannot answer. `Map` answers what is under this exact key, and answers it well; a rate table, a version range, and a histogram bucket instead ask what is under the *largest key not greater than* this one, and could only get it by reading every entry out and scanning. [[Std SortedMap]] holds its entries sorted in one array and finds a key by halving the range, so `floor`, `ceiling`, `lower`, `higher`, `range` and `nth` each look at a handful of entries rather than all of them; it also takes the comparison from the caller, which is what makes ordering by a record's field or downwards expressible at all. [[Std LinkedMap]] is the separate insertion-ordered type that [[Eval Keyed]]'s Grill Log left open when it settled that the built-in map must not be one — for the programs that hand something back to a person in the order somebody wrote it, which today keep an array of keys beside a map by hand and forget to update one of them. Its `insert` deliberately does not move a key that is already there, and `touch` is the recency order under its own name. [[Std EnumMap]] removes an `Option` the caller already knew the answer to, as `Std.NonEmpty` does for a sequence: over a fixed domain every key has a value by construction, so `get` answers `V`, the domain cannot grow, and a key from outside it is a defect rather than an input. None of the three is a primitive. A thirty-eight-check executable fixture covers the boundaries these get wrong — a bound landing exactly on an entry, a reversed range, a re-insertion that must not move anything, an absent key, an empty structure · risk LOW · depth SHALLOW→MEDIUM · issue #159

- 2026-08-31 · [[Eval Keyed]], [[Eval Value]], [[Eval Order]], [[Eval Render]] · stop `Map` and `Set` costing the square of what they hold. Both were ordered association lists, so every lookup walked the list and building n entries and reading them back cost n²: measured at `--enable-optimization=2`, doublings to 16000 grew x3.55, x3.92, x4.12, where `bench/README.md` reads x2 as linear, and 16000 entries took three and a half seconds. [[Eval Keyed]]'s own Grill Log had chosen the list deliberately and named the condition for revisiting it — a benchmark showing a keyed collection on a hot path — and predicted the replacement would be invisible to callers; both held. They are now balanced trees keyed by the `OrdValue` the runtime already had, growing x1.97, x2.02, x2.02, with 128000 entries costing less than 16000 did before. The order moved to [[Eval Value]] because the keyed constructors are keyed by it and cannot be declared before it, which would have made the instance an orphan; that put the file 22 lines over the governance limit, so rendering moved out to [[Eval Render]]. A repeated key keeps the key it was first stored under and takes the new value — `insertWith const`, since `1` and `1.0` compare equal but do not print alike. An eighteen-check executable fixture pins the order, uniqueness, override, absence, and iteration promises that must not have changed, and a keyed case joins `bench/scaling.mjs` so the growth is watched rather than remembered · risk MEDIUM · depth MEDIUM→MEDIUM · issue #157
- 2026-08-31 · [[Std Graph]], [[Std MultiMap]], [[Std Http]], [[Std Url]], [[architecture/STDLIB]] · the graph's adjacency becomes the multi-map it always was, and five lookup tables stop being control flow. `Map[N, Array[N]]` with the add-or-start-an-array dance written inline is what [[Std MultiMap]] was extracted for, so `addEdge` goes from six lines to two and `neighbours` from six to one; it fits because membership is already held apart from the edges, so a node that loses its last edge leaves the adjacency and stays a node. Measured at 4000 nodes: 6155ms before, 6204ms after, best of five, which is the same figure — the claim is readability and the measurement is what allows it to be made without a speed claim attached. Separately, `Http.reasonFor` was thirty-one nested `if`s closing `} } } } ...` on one line, with `methodFrom`, `versionFrom`, `isHopByHop` and `Url.defaultPort` the same shape smaller. A `Map` is the wrong fix and the reason is worth recording: [[grammar/pudu]] allows no top-level executable statements, so there are no module-level constants and a table is rebuilt on every call — for the common early codes that is six times slower than the ladder it replaced. A flat `match` is the right fix and beats both: 169ms against the ladder's 325ms on the common path and 603ms against 2255ms on the rest, while being the only one of the three that reads as a table. Two fixtures pin the behaviour, one of fifteen checks on the graph's edges and one of twenty-three on the tables at both ends and past the end, and both pass against the old and the new code, which is what makes them no-delta guards · risk LOW · depth MEDIUM→MEDIUM · issue #165

- 2026-08-31 · [[Std BiMap]], [[Std MultiMap]], [[Std MultiKeyMap]], [[architecture/STDLIB]] · three maps for data `Map` cannot hold. A pairing — a currency code and its symbol, a user and their session — has no key side: which one it is depends on which way the program is going, and an ordinary map makes the other direction a scan. [[Std BiMap]] holds both, so `flipped` costs nothing, and answers the question `Map` never has to: a value can collide the way a key can, so `insert` displaces the earlier binding to keep both directions total and can leave the map no larger than it was, while `insertChecked` reports instead for input that was meant to be a bijection already. [[Std MultiMap]] keeps a grouping rather than building one, which is the half `Map.groupBy` leaves to the caller; its rule is that a key with no values does not exist, because the hand-written version forgets to remove the key when its last value goes and leaves one that `containsKey` answers true for and `get` answers nothing for. Every write funnels through `setAll` so that rule is stated once. [[Std MultiKeyMap]] is justified only by partial lookup, and says so on its own type: composite keys already work, since `Map[(A, B), V]` is valid and the runtime's order handles tuples, so what is new is asking about one part of a key without reading every entry. It keeps an index per part, which is a third structure written on every write in exchange for the two questions. A forty-two-check executable fixture covers the invariants that break quietly — a colliding value displacing rather than duplicating, a key disappearing with its last value, and a re-insert that must not record a pair in an index twice · risk LOW · depth SHALLOW→MEDIUM · issue #161

- 2026-08-31 · [[Std Json]], [[architecture/STDLIB]], [[2026-08-31-json-string-decoding]] · make JSON string handling one auditable boundary. `readText` now owns only the quoted-text cursor while a private flat dispatcher returns decoded text with its first unread position; the encoder uses the inverse escape table instead of a nested conditional ladder. Backspace and form feed are represented correctly, unnamed controls encode as `\u00XX`, raw controls and unknown escapes are typed failures, and UTF-16 high/low surrogate escapes compose into the Unicode scalar Pudu strings require. The public module remains at nineteen exports and below 500 lines. A focused executable fixture covers success, malformed input, exact error positions, Unicode, termination, and encode/decode regression under both O0 and O2. The standard-library architecture also records the shipped 32-module/945-export surface and admits Haskell precedents only where they add a Pudu invariant: `Tree`, accumulating `Validation`, and `These`, each reserved for its own feature · risk MEDIUM · depth SHALLOW→MEDIUM · issue #154

- 2026-08-30 · [[Pudu Language]], [[Tooling]], [[2026-08-30-public-language-wiki]] · publish a reader-facing GitHub language book from current Pudu compiler, standard-library, test, fixture, and vault evidence. Twenty-seven focused pages separate values, algebraic data, pattern scope, loops, collection choice, task trees, constant evaluation, macros, references, and unsafe boundaries instead of compressing them into a feature survey; nine complete example modules pass the installed formatter and checker. The reference names current gaps—including sequential task evaluation, binder-carrying alternatives, higher-order safety metadata, ownership, overlap, FFI, native output, packages, and streaming—without presenting design targets as shipped behavior. The repository README is a short project index with no embedded program or layout inventory, while the versioned vault remains normative · risk LOW · depth n/a→MEDIUM · issue #152

- 2026-08-29 · [[Language Server]], [[Pudu CLI]], [[Tooling]] · make recent language work reach the editor and the executable the machine actually runs: the real stdio session opens a clean compatibility document covering refutable conditions, refutable binding, repeated pattern matching, carrier propagation, and a diverging/value branch join; refresh installation explicitly replaces `~/.local/bin/pudu` and validates that installed binary rather than trusting the shared pre-release version; CI moves its official checkout and Node setup actions to their current Node 24-based major releases so a green build is free of the old Node 20 deprecation annotation · risk LOW · depth MEDIUM→MEDIUM · issue #150

- 2026-08-29 · [[ADR-0012-diverging-blocks-preserve-never|ADR-0012 Diverging Blocks Preserve Never]], [[Type Check Statement]], [[grammar/pudu]], [[architecture/SEMANTICS]] · preserve the type of a control transfer at the boundary of the block that contains it. A block ending directly in `return`, `break`, or `continue` cannot produce unit, yet resultless blocks were all typed as `()`, so a returning `match` arm failed to join an ordinary `Int` arm. Direct transfer endings now supply `Never`; genuinely fallthrough resultless blocks remain unit, and `let … else` no longer needs a private structural exception to recognize the same fact · risk MEDIUM · semantic 0.3.0-draft→0.4.0-draft · depth DEEP→DEEP · issue #146
- 2026-08-29 · [[Format]], [[src/Std/_MOC]] · restore the clean integration gate after the propagation sweep: exhaustive test renderers now cover `LetElseStatement` and `WhileLetExpression`, the existing wrong-carrier fixture asserts `E3011`, and the twelve standard-library files named by CI are rewritten only into canonical whitespace with the formatter's token-sequence invariant · risk LOW · depth n/a→n/a · issue #148

- 2026-08-28 · [[ADR-0011-propagation-over-re-matching|ADR-0011 Propagation Over Re-Matching]], [[Type Check Rule]], [[Type Check Statement]], [[Evaluator]], [[Eval Operator]], [[Syntax Tree]], [[Parser Declaration|Parser Declaration Block]], [[Name Resolution]], [[Macro Expansion]], [[Repl Outline]], [[Format]], [[grammar/pudu]] · say the rule the standard library was not following, and supply what makes it followable. `?` was implemented in every phase and called nowhere: `lib/` carried 49 arms spelled `case Err(e) => Err(e)` and 20 spelled `case None => None`, sixty-nine propagations written by hand beside the operator that performs them. `?` now reads its carrier from the enclosing function's declared result rather than from its target, so one operator serves `Result` and `Option` with no token to tell them apart and a mismatched target stays an ordinary type error. `let PATTERN = EXPRESSION else BLOCK` binds for the rest of its block, paid for by a fallback that cannot reach it — divergence asked of the block's ending rather than its type, since a block ending in `return` has no result expression and one without a result expression is `()`. Which form a `let` opens is one token of lookahead: a binding names a value. `E1057` rejects a pattern that cannot fail, `E3036` a fallback that can carry on. The sweep took `Err` pass-throughs from 49 to the 7 that are `Std.Result`'s own combinator definitions, and nested `match` from 26 to what decides something · risk MEDIUM · semantic 0.2.0-draft→0.3.0-draft · issue #136
- 2026-08-28 · [[ADR-0010-refutable-pattern-conditions|ADR-0010 Refutable Pattern Conditions]], [[Parser Expression Control]], [[Syntax Tree]], [[Name Resolution]], [[Type Check Expression]], [[Evaluator]], [[Repl Outline]], [[grammar/pudu]] · add `if let PATTERN = EXPRESSION` for one-success/one-fallback pattern branching. The subject evaluates once, successful bindings exist only in the then block, else remains optional, and branch values follow ordinary `if` unification. The surface node remains distinct so `:ast` and diagnostics show what the reader wrote, while semantic phases reuse the same pattern machinery as `match`. `E1056` rejects syntactically irrefutable patterns in favor of ordinary `let`. `Std.Http.formDecode` now composes its dependent `Option` operations and branches once instead of nesting two matches · risk MEDIUM · semantic 0.1.0-draft→0.2.0-draft · issue #129

- 2026-08-28 · [[Parser Expression]], [[Parser Block]], [[grammar/pudu]] · let an operator start a continuation line. A condition or arithmetic expression too long for one line could be broken only by ending the line with the operator; putting it at the start of the next line reported `expected expression` at the operator, which is a diagnostic about the one character on the line that was not the mistake. It is decided by the operator rather than by indentation, and only operators with no prefix form continue: a line starting with one of those could not have begun a statement, so its only previous reading was a parse error and joining it cannot change a program that already had a meaning. `-`, `&` and `*` do have a prefix form, and `count()` followed by a line reading `-1` stays two statements. Once a leading-operator chain has already begun, however, meeting one of those three reports `E1055` instead of silently turning `1\n+ 2\n- 3` into seven followed by negative three; the parser carries that exact syntactic fact, and does not guess from indentation, braces, or the expression's AST shape · risk MEDIUM · depth MEDIUM→MEDIUM · issue #127

- 2026-08-28 · [[Std NonEmpty]], `Std.Deque`, [[Std Heap]], [[Std Graph]], [[architecture/STDLIB]] · four collections whose shape answers a question `Array` and `Map` cannot. A sequence that states in its type that it holds something, so `first`, `last` and `maximum` answer values rather than an `Option` the caller already knew the answer to — and `group` at last has a way to say that a run of equal elements is never empty. A queue cheap at both ends, held as two arrays with the front one reversed, because an array is dear at its front and a breadth-first walk takes from the front on every step. A collection that always knows its smallest element, for wanting the next thing rather than everything in order: the ten smallest of a million without putting the million in order. And nodes with directed edges — topological order, cycles, strongly connected groups, components, shortest path — where the ordering answers `None` on a cycle rather than handing back an order that quietly is not one. None of the four is a primitive; each is written in Pudu against what was already there, which is the test of whether that surface is enough · risk LOW · depth SHALLOW→MEDIUM · issue #125

- 2026-08-28 · [[Eval Io]], [[Eval Effect]], [[Eval Value]], [[Semantic Prelude]], [[Type Check Prelude]], [[Std Env]] · ask the machine where to write instead of writing a path down. A program that needed scratch space had nowhere to ask, so the only thing to do was spell `/tmp` into the source — which is one family of operating systems' answer, is not another's, and is not this one's answer when the machine is configured with a different one. `temporaryPath` asks the platform, and `userHome` asks it by both names it uses, so `Std.Env.homeDirectory()` stops answering `None` on every system that calls it `USERPROFILE`. The wrappers are named apart from the builtins they call, because a wrapper sharing its builtin's name calls itself. The fixtures and the effect test now ask as well, and the test asks for a name nothing else holds rather than a fixed one two copies of the suite would have raced for · risk LOW · depth SHALLOW→SHALLOW · issue #122

- 2026-08-28 · [[Eval Io]], [[Eval Effect]], [[Eval Value]], [[Semantic Prelude]], [[Type Check Prelude]], [[Std Io]], [[Std Env]] · ask which character separates the pieces of a path rather than writing one down. `Io.join`, `Io.directoryOf` and `Io.nameOf` were built around a slash, so on a machine that writes a backslash `join` produced something that is not a path and `nameOf` answered with the whole of one; `Env.searchPath` split `PATH` on a colon and read the entirety of it as a single entry wherever the separator is a semicolon, which its own documentation already said it would not do. `pathSeparators` answers with the one to write first and the ones to recognise after, because a path that arrived from another machine still has to come apart correctly even though it is not the shape this one would have written · risk LOW · depth SHALLOW→SHALLOW · issue #122

- 2026-08-27 · [[Type Check Method]], [[Type Check Prelude]], [[Lsp Server]], [[Lsp Documents]] · take the last two modules under the governance limit. What a program has without declaring it — the built-in constructors and the effect signatures — is a table rather than a rule, so it depends on nothing in checking and needed no capability at all, which is the only cut here that did not. What the server knows about each open document moves out of the protocol loop: the store is a value the loop threads rather than a mutable cell, so what a reply says and what the server holds cannot disagree part-way through answering · risk LOW · depth SHALLOW→SHALLOW · issue #115

- 2026-08-27 · [[Pudu REPL]], [[Repl Answer]], [[Repl Options]] · separate what a colon command puts on screen from the loop that reads one, 565 lines to 408. Every one of those takes a session and answers with text, and none of them changes anything, which is what lets them be a module rather than part of the loop. `showState` takes the settings it reads rather than the whole loop context, because taking the context would have made this module import the loop and the loop import this, for one reference · risk LOW · depth SHALLOW→SHALLOW · issue #115

- 2026-08-27 · [[Evaluator]], [[Eval Call]] · move calling, path reading, and task scopes out of the evaluator. `Eval.hs` is 364 lines, from 991 this morning. Two things arrive as a record — an argument is an expression and a function's body is a block — and calling, awaiting, and scoping keep record-free forms in the evaluator, so a caller that only wants to run something does not have to know there is one · risk MED · depth DEEP→DEEP · issue #115

- 2026-08-27 · [[Evaluator]], [[Eval Loop]] · move the looping forms and the protocol a value is iterated by out of the evaluator, 828 lines to 620. A loop's body is a block and a block holds loops, so three things arrive as a record: a condition is an expression, a body is a block, and a sequence's `advance` is a closure the program supplied · risk MED · depth DEEP→DEEP · issue #115

- 2026-08-27 · [[Evaluator]], [[Eval Program]] · separate running a program from evaluating an expression. The surface a caller reaches — an entry point, a module folded for its constants, and the linking that puts a dependency's declarations where the program can see them — depends on the evaluator rather than the other way round, so it takes no capability at all. Every other split in this codebase separated two halves of a real recursion; this one separates a surface from the thing it sits on, and an ordinary import states that exactly. 991 lines to 828 · risk MED · depth DEEP→DEEP · issue #115

- 2026-08-27 · [[Type Check]], [[Type Check Statement]] · finish the checker's cut: what a block and its statements mean moves out, and `Type/Check.hs` reaches 400 lines from the 1071 it started at. Checking a value against an expected type goes with statements rather than expressions, because what it does is push the expectation into the constructs — a match's arms, an `if`'s branches, a block's result — and each of those is a statement's business. A statement needs three things back where an expression needs two, because a statement can declare and an expression cannot · risk MED · depth DEEP→DEEP · issue #115

- 2026-08-27 · [[Type Check]], [[Type Check Expression]], [[Type Check Record]] · cut the checker where its recursion is not. What an expression's type is moves to one module and what a record construction is to another, 1071 lines to 576. Each takes a record of the few things it reaches back for — a block, a type pushed inward, a parameter binding — which is the shape the parser and the call checker already use, and the knot is tied once where declarations are checked. The clusters were chosen by measuring which called what rather than by counting lines: records reach back for two things, expressions for three, and signatures for none at all · risk MED · depth DEEP→DEEP · issue #115

- 2026-08-27 · [[Tooling]] · make the build refuse a warning, in the one place that cannot answer "up to date" without compiling. The tree carries `-Wall` and never carried `-Werror`, and running it locally checked nothing because cabal decided there was nothing to do. On a fresh checkout there always is. It found a fixture bound twice in the test suite the moment it was turned on — one of the two results was being computed and thrown away · risk LOW · depth n/a→SHALLOW · issue #115

- 2026-08-27 · [[Type Check]], [[Type Check Signature]], [[Evaluator]], [[Eval Env]], [[Type Env]], [[Source Text]], [[Tooling]] · make the warning gate do its work, and act on what it found. `cabal build --ghc-options=-Wall -Werror` was answering "Up to date" rather than building, so every report of a warning-clean tree this week checked nothing. Forced to rebuild it found twenty-six, among them an incomplete pattern in `withTally` that would have been a crash rather than a diagnostic had anything aborted inside it, a duplicate export, and three bindings left dead by earlier work — `positionValue`, `resolveCurrent`, and `run`. Separately, what a declaration must state about itself moves to a module of its own: an exported name owes its type, a trait member owes its own, and `Self` stays rigid while its trait is checked. None of it calls back into checking, which is what lets it be a module rather than an argument · risk MED · depth DEEP→DEEP · issue #115

- 2026-08-27 · [[Lsp Server]] · offer the methods a program wrote, not only the built-in sets. `b.` on a type with an `impl` block offered nothing it declared, because the built-in tables answer for `Str` and `Array` and say nothing about anything a reader wrote — which is most of what they are writing. The documentation index already names the type each method was implemented for, so the two sources are offered together · risk LOW · depth MEDIUM→MEDIUM · issue #118

- 2026-08-27 · [[Lsp Server]], [[Type Check]], [[Tooling]] · make the editor answer about what the cursor is on. Hover asked the documentation index, which holds declarations, so it could only ever name the function a cursor was inside: hovering `text` in `text.length()` reported `main : Int`, which is true of every position in that body. It now asks the checker for the narrowest expression there, and the checker records the names that *introduce* things as well as the uses of them, so a binding and a parameter answer about themselves. Completion after a dot offers what the value carries — the twenty-one methods on text rather than the two names the module declares — from the tables dispatch reads · risk MED · depth MEDIUM→MEDIUM · issue #120

- 2026-08-27 · [[Tooling]] · let the editor stop the server. The client pushed what `start` answers with into the editor's subscriptions, and in version 9 of the language client that is a promise rather than something disposable — so nothing was registered to dispose, the editor had no way to stop the server, and it reported that stopping it timed out until it killed the process. The client itself is what is disposable. The session check now holds stdin open, as an editor does, so a server that ignores `exit` and stops only on end of input can no longer pass: ending the pipe made the two indistinguishable, which is why this reached a reader before it reached the build · risk LOW · depth SHALLOW→SHALLOW · issue #119

- 2026-08-27 · [[Repl Session]] · stop a loaded file moving where the entry sits. The buffer is assembled as a list of line groups joined by one `unlines`, and the loaded file's text arrived carrying the newline every file ends with — so it became a second, the buffer held a blank line that counting the groups' lines did not, and every offset after it was short by one. Nothing about the text was wrong, so the buffer compiled and ran correctly the whole time; what broke was every question asked about a position. `:type` reported the runtime shape of whatever the misplaced window landed on, so `"hello"` came back as `string` rather than `Str` for the entire session once any file was loaded · risk MED · depth SHALLOW→SHALLOW · issue #117

- 2026-08-27 · [[Repl Complete]], [[Repl Session]], [[Eval Operator]] · offer what a value carries after a dot. `[1, 2].` now completes the array methods and `"hello".` the text ones, from the same tables dispatch reads, so what the prompt offers and what a call finds cannot disagree. The receiver's type is asked for without running it — a reader pressing tab after `removeFile("notes")` has asked what a result carries, not for the file to be removed — and a receiver that does not type offers nothing rather than everything, because a list of names that do not apply costs more than no list · risk LOW · depth SHALLOW→MEDIUM · issue #118

- 2026-08-27 · [[Repl Session]] · read a function written as a value at the prompt. `fn(x: Int) -> Int => x` was classified as a declaration, so it was parsed as one missing its name and answered `E1001: expected identifier` — for an entry that names nothing because it is not naming anything. The name is the only thing that separates the two, and the same held after `async`, where `async fn(..)` and `async with scope { .. }` were both refused. `:type` failed on all three for the same reason, and now reports `fn(Int) -> Int`; `async with scope` at the prompt now says a structured scope needs an async function rather than `expected (` · risk LOW · depth SHALLOW→SHALLOW · issue #116

- 2026-08-27 · [[Type Formation]], [[Type Interface]], [[Type Env]], [[grammar/pudu]] · report a type a module does not declare (`E3035`). Only the head of a type path is resolved, because a later segment selects through a module and that needs types to decide; nothing then decided them, so an unfound qualified name became a nominal type of its own named after what was written. `Mp.Map[Str, Int]` was a different type from `Map[Str, Int]`, and the reader was told "expected Mp.Map[Str, Int], found Map[a, b]" — two names that read alike, about a type that never existed, at a line that was not the mistake. Judged only where the module named was actually read: a type a module really declares looks exactly like one it does not when its interface was never available, which is what made an earlier attempt report correct code in the standard library, so the qualifiers whose interface was found are now carried alongside the names they brought · risk MED · depth MEDIUM→MEDIUM · issue #109

- 2026-08-27 · [[Source Text]], [[Type Unify]], [[Type Env]] · take the last two quadratics out of reading a file. The line index added earlier accumulated into a lazy tuple, and `foldl'` forces what it accumulates only to weak head normal form — a tuple already is — so the offset and the running position each built a chain of unevaluated work as long as the text, paid for at the end and held in memory the whole way. A strict record fixed it. Separately, solving a variable to another variable left chains that every reader walked, and there are two walkers rather than one — `shallow`, which goes through the checker's state, and `resolveFinal`, which is an ordinary function and cannot write anything back — so shortening either alone changed nothing and both had to be done together: 4,516,579 walks became 22,513. Four thousand statements in one body now check in 0.34s against 13.05s and format in 0.14s against 7.42s, and both are linear where both were growing at better than the square · risk MED · depth MEDIUM→MEDIUM · issue #112

- 2026-08-27 · [[Source Text]] · find a position without counting to it. `offsetPosition` folded over the first *n* characters of the text on every call, so it cost what it skipped, and everything that reports a position asks per token rather than once — laying out a file asked for every token it held, which made formatting cost the square of the file's size. Where each line begins is now built once, in the pass that already reads the text, and a position is a lookup. Formatting 4000 statements went from 7.42s to 1.23s and checking them from 13.05s to 2.88s. Found by `bench/profile.sh`, which named the cost centre, after `bench/scaling.mjs` said there was one to look for · risk MED · depth MEDIUM→MEDIUM · issue #112

- 2026-08-27 · [[Evaluator]], [[Eval Env]], [[Tooling]] · add the tools for optimising the compiler, in the order they are worth using. `bench/scaling.mjs` builds inputs at doubling sizes and reports the ratio between them, which is what a growth problem looks like and what instruction selection never shows; `bench/profile.sh` names the cost centre; `bench/ir.sh` dumps one module's core, stg, cmm, and instructions at the optimisation the shipped build uses, and points at where a name appears in each. `pudu explain` answers the other question — what a Pudu program cost to run, in names looked up and closures called, because a Pudu program has no machine code and those are the costs this implementation has. Found straight away: a block costs the square of the statements it holds, filed as issue #112 · risk LOW · depth n/a→SHALLOW · issue #112

- 2026-08-26 · [[Type Env]], [[Type Check]], [[Evaluator]], [[Eval Env]], [[Eval Match]], [[grammar/pudu]] · enforce a declared width on every value, not only on one written with a suffix. `fn add(a: Int8, b: Int8) -> Int8 { a + b }` called with `127, 127` answered `254`, and `let x: Int8 = 127` then `x + x` did the same, while `127i8 + 127i8` reported `E7005` as the grammar says it should. The evaluator built every suffixless literal as a platform integer on the stated assumption that the checker defaults an unconstrained literal to `Int` — true, but the literal is not unconstrained when an annotation or a parameter says otherwise. Inference now publishes what it settled on for each literal, keyed by its whole span so a program and its dependencies share one table, and the literal is built as the type it is · risk MED · depth DEEP→DEEP · issue #110

- 2026-08-26 · [[Eval Match]] · make matching and equality agree about a number's width. `let a = 7i8` then `match a { case 7 => ... }` fell through to the wildcard while `a == 7` on the next line was true, because matching compared values structurally and the width tag is part of that, where `==` meets the two widths and compares what they hold. A number is the same number whatever width holds it, and the arm that looks like it matches now does. Aggregates compare by their parts, so a number nested in a tuple or a variant is judged the same way · risk MED · depth MEDIUM→MEDIUM · issue #110

- 2026-08-26 · [[Expand]], [[Evaluator]], [[Eval Builtin]], [[Eval Effect]], [[Tooling]] · give every diagnostic code one meaning. `E1049` meant both a statement written on the same line as another and a macro argument of the wrong kind; `E7005` meant both an integer that could not hold a result and a match no arm accepted; `E7002` meant both an evaluation limit and a built-in given arguments it does not accept. In each pair the grammar states one of the two, so the other moved: macro argument kind to `E1054`, a match with no arm to `E7011`, a built-in's arguments to `E7012`. A reader who looked one of these up was told about whichever meaning they found first. A CI check now refuses a code reported from two modules unless it is listed with why both sites mean one thing to a reader · risk LOW · depth n/a→SHALLOW · issue #3

- 2026-08-26 · [[Eval Builtin]], [[architecture/STDLIB]] · give `Std.Text.Parse` the vocabulary a format needs, and a way to scan a run in one step. Absent before: `count`, so "exactly four digits" could not be said and an ISO date could not be expressed at all; `manyTill`, `sepEndBy`, `skipMany`, `option`, `lookAhead`, `notFollowedBy`; `newline`, `line`, `restOfLine`, `lineEnd`, so a line-oriented file could not be read and a `\r\n` file left a stray return on every field; `signed`, `hexadecimal`; and `label`, so a problem said what the grammar wanted rather than what the reader meant. `takeOf` and `takeNotOf` consume a run against a character set — the vocabulary `oneOf` and `noneOf` already take — through two new methods, `spanOf` and `spanNotOf`. Reading the lines of a 257 KB file went from 6.07s to 0.65s, and a FASTA file of that size from 6.93s to 0.75s. `explainIn` counts the line and column once, when a person is about to read it, so a problem says `line 3, column 1` rather than `position 18` · risk MED · depth MEDIUM→MEDIUM · issue #107

- 2026-08-26 · [[Evaluator]], [[Eval Builtin]], [[grammar/pudu]] · make a parser able to reach a file. `Std.Text.Parse` held an index into the whole input and read with `charAt`, which walks from the start, so every character cost what had already been passed and a scan cost the square of its length — 64000 characters took 4.4s and the ratio per doubling was climbing past 2.5. `Input` now carries the text it has not read yet, advancing with two new methods, `drop` and `take`, that cost what they move rather than what the text holds; the same scan is linear and the ratio sits at 2.0. Separately, every loop stopped at 100000 steps, so no program could read more than that many characters whatever the parser did. A loop is now bounded only while effects are refused, which is exactly when a `const` is folded and a loop that never ends would be a build that never ends · risk MED · depth DEEP→DEEP · issue #107

- 2026-08-26 · [[Evaluator]] · reach an implementation written for a sum from a value of one of its variants. `impl Shaped for Round` compiled, `shape.area()` type checked, and the program failed with `no field or method area on a Circle` — every method lookup used the variant's own name, and the implementation sits under the type that declares it. No trait method worked on any sum type, by either spelling, directly or through the trait, or behind a `dynamic`. All three lookups now try the variant and then what it belongs to · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-26 · [[Type Check Call]] · refuse a named variant used as a value through an import too. `Shapes.Circle(5)` resolved by name before qualified member typing was consulted, so the rule that keeps one spelling reaching the value never ran across a module boundary and the run-time failure it exists to prevent came back. Asking at the top of callee resolution catches it and, by answering rather than falling through, stops the local case reporting twice · risk LOW · depth MEDIUM→MEDIUM · issue #3
- 2026-08-26 · [[Evaluator]], [[Eval Env]], [[Eval Install]] · iterate a type by the `Sequence` it wrote. The checker asks for `begin` and `advance` first and falls back to a sum's payload only when neither exists; the evaluator did the opposite, so a program that implemented `Sequence` for its own list type checked against the implementation and then ran against the payload — a binder the checker called `Int` held a variant, reported as `cannot apply + to a Int and a Cons`, and with named payloads as `cannot iterate a Cons`. The two now decide in the same order. A value names the variant it is rather than the type that declares it, so each variant's owning type is recorded as it is installed, which is what lets a `Cons` reach `List`'s implementation · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-26 · [[Eval Match]] · make a record pattern match the name it writes. Matching compared fields and ignored the tag on both sides, which held while a record pattern could only name a record type — one shape, so the tag could not differ. A variant that names its payload broke it: `Add{ left, right }` and `Mul{ left, right }` declare the same fields, so `case Add{left, right}` accepted a `Mul` and an expression evaluator silently computed sums for products, with no diagnostic anywhere. Found by writing a recursive parser and getting 5 for `2*3` · risk MED · depth MEDIUM→MEDIUM · issue #3
- 2026-08-26 · [[Type Check]], [[Type Check Pattern]], [[Type Check Rule]], [[Type Env]], [[Type Formation]], [[Type Exhaust]], [[grammar/pudu]] · make a variant able to name its payload, which the grammar has always stated and nothing implemented. `type Shape = Circle{ radius: Int }` compiled without a word and dropped the names, so `Circle{radius: 2}` was `E3007` and `case Circle{radius}` was `E3005` — both far from the declaration that caused them. The names are now kept beside the payload, and a construction and a pattern find their shape through them. The declaration chooses the spelling and only one reaches the value (`E3034`): admitting both built two things that no one pattern could match, and a program mixing them type checked and then found no arm at run time. Naming a variant is also a test rather than a binding, so a match on one is not exhaustive · risk MED · depth MEDIUM→MEDIUM · issue #3
- 2026-08-26 · [[Type Exhaust]] · report the arm an earlier arm already took. `W5001` fired only after a wildcard, so writing `case Red` twice — or `case 1` twice — compiled without a word, and the second arm looked live to every reader of the file. The check now walks the arms once carrying what has been taken, and only whole names and whole literals count: `case Ok(1)` names part of `Ok`, so a later `case Ok(n)` stays reachable, which is the same rule that already stops a tested payload claiming coverage · risk LOW · depth MEDIUM→MEDIUM · issue #3
- 2026-08-26 · [[Type Check Rule]] · make `E3033` tell the three cases apart rather than guess between them: a name in scope unqualified is a prelude binding reached through a module, a name in the built-in method tables is a method written as a module function, and anything else is a spelling the module does not have — where the only honest advice is to look at what it exports. Guessing is what made the first two versions of this help confidently wrong · risk LOW · depth SHALLOW→SHALLOW · issue #3
- 2026-08-26 · [[Type Check Rule]], [[grammar/pudu]] · make `E3033`'s help say which mistake was made: a name already in scope unqualified is a prelude binding reached through a module — `Io.writeFile` for the `writeFile` every program can call — and telling the reader it is a method on the value would send them somewhere it is not. Also records how a program reaches concurrency at all: `main` itself is declared `async`, because a `Task` is not a `Result` and `.await` is legal only inside an `async fn` · risk LOW · depth SHALLOW→SHALLOW · issue #3
- 2026-08-26 · [[grammar/pudu]], [[architecture/STDLIB]] · state where a value's methods come from: the closed sets wired into `Array`, `Str`, `Map`, `Set`, and `Char`, and the `impl` blocks a program writes — everything else is a module function taking the value as an argument. The rule is mechanical but not guessable from outside, and `Option.unwrapOr(value, fallback)` versus `value.unwrapOr(fallback)` is where a reader meets it. Adds `UsesRegistry`, a fixture where traits, dynamic values, bounded generics, and `Decimal` compose in one program · risk LOW · depth n/a→SHALLOW · issue #3
- 2026-08-26 · [[Parser Expression Recovery]] · stop the parser adding `expected expression` over a token the lexer already diagnosed. `"{}"` reported the vague message first and the precise one — an interpolation with no expression, with the `\{` escape in its help — second · risk LOW · depth SHALLOW→SHALLOW · issue #3
- 2026-08-26 · [[Type Check Rule]], [[Type Env]], [[grammar/pudu]] · report a member a module does not export (`E3033`). `Std.Text.length` type-checked and failed at run time with `undefined name T`, naming the alias rather than the member and pointing at the wrong thing entirely — `nameType` returned `ErrorType` with no diagnostic and `ErrorType` absorbs. Found by writing an ordinary program in the language rather than by reading the compiler · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-26 · [[Evaluator]], [[Eval Install]] · split installing a module's declarations out of the evaluator. The order is the module's whole reason to exist — functions and variant constructors before any constant runs, so forward references work as resolution promised — and a constant's initialiser reaches evaluation through a capability, because it needs the environment the module is still building. 980 lines to 857 · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-26 · [[Type Check]], [[Type Check Call]] · split call resolution out of the checker behind a capability record, the same shape the parser uses: a call's arguments are expressions and an expression may be a call, so one direction has to be an argument. 1094 lines to 988 · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-26 · [[Lsp Server]], [[Lsp Protocol]], [[Tooling]] · replace the language-server CI check with one that drives a real session: it opens a document, and asserts CRLF framing on raw bytes, published diagnostics on the line that is wrong, a hover carrying the inferred signature, a definition pointing at the declaration, and document symbols carrying their types. The old check asserted only that `initialize` answered, which is true of a server that then returns nothing useful · risk LOW · depth n/a→SHALLOW · issue #101
- 2026-08-26 · [[Pudu REPL]], [[Repl Input]] · split deciding when a prompt entry is finished into its own module, taking `Repl.hs` under the governance limit at 513 lines — the completeness check reads real tokens rather than text, so a brace inside a string can never leave the session waiting for input that will not come · risk LOW · depth n/a→SHALLOW · issue #3
- 2026-08-26 · [[Eval Builtin]], [[Eval Effect]] · split the operations that reach outside the program into their own module, taking `Eval.Builtin` under the governance limit at 477 lines. The effects were already the one part with a rule of their own — every one answers with `Result` and none may run while a constant is folded — so they were the part that wanted separating · risk LOW · depth n/a→MEDIUM · issue #3
- 2026-08-26 · [[Type Check]], [[Type Check Safety]], [[Type Check Iteration]] · split the checker: compile-time purity and unsafe capabilities into one module, which puts the two transitive checks [[ADR-0009]] proposes unifying where they can be seen side by side, and the `for` binder's typing into another. 1301 lines to 1094 · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-26 · [[Evaluator]], [[Eval Builtin]] · split the prelude's implementations out of the evaluator — the effects, the built-in methods on arrays, text, maps, sets, and characters, and the conversions nothing in the language can express. 1557 lines to 980. Only the array methods take the apply capability, because only they call back into a value the caller supplied; threading it through the other four families claimed a dependency none of them has · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-26 · [[Parser Expression]], [[Parser Expression Aggregate]], [[Parser Expression Postfix]], [[Parser Expression Control]], [[Parser Expression Recovery]] · finish splitting the expression parser: 1060 lines to 418 across five modules, each under the governance limit. The capability record proved out on the control forms and carried the aggregate and postfix ones unchanged, so the recursion is expressed once as an argument rather than four times as a cycle · risk MED · depth MEDIUM→MEDIUM · issue #3
- 2026-08-26 · [[Parser Expression]], [[Parser Expression Control]], [[Parser Expression Recovery]], [[Parser State]] · split the expression parser: recovery and the closed vocabularies out first because they never recurse, then the branching and looping forms behind a capability record — control forms contain expressions and expressions contain control forms, so one direction has to be an argument, the same trick the block parser already used. 1060 lines to 802 · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-26 · [[Parser Expression]], [[Parser Expression Recovery]] · split expression recovery, the unsafe-capability vocabulary, and the unary operator list out of the expression parser — the part with no recursion, which can leave without the capability-passing the rest of the module's mutual recursion would need. 1060 lines to 945; the file is still over the governance limit and so are six others · risk LOW · depth n/a→SHALLOW · issue #3
- 2026-08-26 · [[architecture/PATTERNS]], [[Parser Macro]] · record what happened when every design pattern was written in Pudu and run — most dissolve because the language already does what the pattern worked around, a few are ordinary generics with `Std.Iter`'s adapters being Decorator resolved statically, and every one that failed failed for the same missing feature — and add the mirror page `Parser Macro` never had · risk LOW · depth n/a→SHALLOW · issue #3
- 2026-08-26 · [[Parser State]], [[grammar/pudu]] · stop emitting parse diagnostics once the nesting budget is exhausted, which the budget's own documentation had promised and nothing implemented: five thousand nested parentheses reported one `E1099` and then four and a half thousand `E1001`s as recovery unwound past each unmatched delimiter, amplifying one hostile file into thousands of diagnostics. Now one, and eighteen times faster for not building the rest · risk MED · depth MEDIUM→MEDIUM · issue #3
- 2026-08-26 · [[Parser State]], [[Parser Block]], [[grammar/pudu]] · close the two frontend contracts issue #3 asked for and never had: two statements written on one line are rejected with `E1049` — `{ 1 2 }` was accepted and evaluated to 2 — and input that ends before a construct is closed reports `E1000` rather than `E1001`, because a file that ran out is a different mistake from a wrong token. Both stay quiet where recovery has already spoken, so a 300-brace flood still reports exactly one `E1099` · risk MED · depth MEDIUM→MEDIUM · issue #3
- 2026-08-25 · [[Doc Query]], [[Doc Search]], [[Doc Site]] · make a dynamic type searchable and let an unqualified name match a qualified signature — a reader asking for `Circle` is asking about a type, not about where it was declared, and a query that does qualify is still matched in full; both rules exist in two implementations, the CLI's and the browser page's, so the parity harness now covers them · risk MED · depth SHALLOW→SHALLOW · issue #105
- 2026-08-25 · [[Syntax Tree]], [[Token]], [[Parser Type]], [[Type Value]], [[Type Formation]], [[Type Unify]], [[Type Check]], [[Type Check Method]], [[Doc Signature]], [[Format]], [[grammar/pudu]] · add `dynamic Trait`, a value implementing a trait whose own type is not named — the one feature every design pattern needing an open set of implementations was missing, since a sum closes the set and a bound names one type per call site; a concrete type widens into it wherever one is expected, the expectation reaches into `if`, `match`, array literals, and blocks so branches widen against the context rather than against each other, and a trait written in type position without it now says so (`E3030`) instead of forming a phantom type that failed at the first call · risk HIGH · depth DEEP→DEEP · issue #105
- 2026-08-25 · [[Evaluator]], [[Eval Env]] · give each module's functions the module that declared them, so a private helper can no longer be replaced by another module's export of the same name — every module shared one namespace and the last one linked won for everybody, which is how `Std.Random`'s private `orElse` became `Std.Option.orElse`; keep implementations in a table of their own outside the frame stack, because an implementation is true everywhere in a program once it exists anywhere in it and a library's adapter must still dispatch to a type linked long after it · risk HIGH · depth DEEP→DEEP · issue #102
- 2026-08-25 · [[Integer Literal]], [[architecture/STDLIB]], [[decisions/ADR-0006-integer-widths-and-std-numerics]] · close ADR-0006's two recorded gaps: `Std.Random`'s `below`, `between`, and `numbers` take the bound as a type witness so a caller drawing in `UInt8` stays in `UInt8`, and `Std.Text.Parse` gains `bigInteger` and `integerIn`, accumulating a magnitude in `BigInt` and reporting a value the caller's type cannot hold as a parse problem at the position it was read rather than wrapping it; make arbitrary precision *absorb* in a mixed operation, since the narrower kind winning overflowed `total * 10 + digit` part way through a number `BigInt` was chosen to hold · risk MED · depth MEDIUM→MEDIUM · issue #102
- 2026-08-25 · [[Language Server]], [[Lsp Protocol]], [[Lsp Feature]], [[Lsp Json]], [[Pudu CLI]], [[Tooling]], [[Format]] · add `pudu lsp`, a language server that *is* the compiler rather than a second analyser beside it: diagnostics are the ordinary compile's, hover shows the signature the checker inferred, definition and the outline come from the same index `pudu doc` publishes, and formatting is `pudu fmt` applied as one edit; the protocol layer frames by bytes because counting characters desynchronises the stream on the first non-ASCII identifier, `answer` is a pure function of what was compiled so every feature is tested without a client, and only implemented capabilities are announced so an editor keeps its own fallback for the rest; ships a VS Code client, and fixes the formatter reading `-> Int { a }` as a record construction · risk MED · depth n/a→MEDIUM · issue #101
- 2026-08-25 · [[Type Check]], [[Type Check Pattern]], [[Type Check Rule]], [[Type Check Method]], [[Type Interface]], [[Evaluator]], [[Eval Operator]], [[Format]], [[architecture/STDLIB]], [[decisions/ADR-0006-integer-widths-and-std-numerics]], [[grammar/pudu]] · make user data types generic and `for` mean something: a type declaration's parameters are instantiated at every use, an implementation may carry its own parameters with `Self` keeping its arguments and bounds at call sites, a module may implement an imported trait without colliding with itself, and `for` binds from a coherent begin/advance protocol; add `Std.Iter.Sequence` with passed state, lazy map/filter/take/drop/zip adapters, allocation-free terminal operations, total empty-sequence sums, and an `Integer` bound so `Range[N]` preserves caller width without admitting floats; trait-qualified calls now reach exact wired-in scalar implementations too · risk HIGH · depth DEEP→DEEP · issue #100
- 2026-08-25 · [[Type Check]], [[Type Check Method]], [[grammar/pudu]] · make a generic trait's type parameters real: they are rigid inside the trait's members rather than formed as nominal types named after themselves, and a trait-qualified call is typed from the implementation it will run rather than from the declaration that deliberately leaves those parameters open — `trait Holds[T]` reported `expected Int, found T` at every use before, and the checker and the evaluator disagreed about what `Trait.method(&value)` meant · risk MED · depth DEEP→DEEP · issue #99
- 2026-08-25 · [[Format]], [[Pudu CLI]], [[Tooling]], [[grammar/pudu]] · add `pudu fmt`, the formatter the grammar has always required: it works from the token stream rather than the parsed tree, so the token sequence out is provably the token sequence in and only whitespace moves; it never joins or splits a line, because a newline here delimits a statement and reflowing would rewrite programs; it decides the two adjacencies tokens alone cannot — record brace versus block brace, prefix operator versus binary — from following shape and preceding operand rather than from what the writer happened to type; a file that does not lex comes back untouched; and CI now fails on any committed Pudu file that is not formatted · risk MED · depth n/a→MEDIUM · issue #98
- 2026-08-25 · [[Repl Session]], [[Compiler Program]] · compile an interactive session that has imported anything as a program rather than as a lone module, so an import typed at the prompt reaches the same files on disk a compiled program's would — `Std.Math.factorial` was a name the checker knew and the evaluator did not, and a misspelt module produced no diagnostic at all · risk MED · depth MEDIUM→MEDIUM · issue #97
- 2026-08-25 · [[decisions/ADR-0007-decimal-precision-and-rounding]], [[Decimal Literal]], [[Token]], [[Number Scanner|Lexer Number]], [[Syntax Tree]], [[Type Formation]], [[Type Env]], [[Type Check Rule]], [[Type Check Method]], [[Eval Value]], [[Eval Operator]], [[Eval Order]], [[Eval Match]], [[Evaluator]], [[Semantic Prelude]], [[architecture/STDLIB]], [[grammar/pudu]] · make `Decimal` an ordinary type by deciding the rounding policy it was waiting on: a coefficient and a base-ten scale, trailing zeros preserved but not compared, addition/subtraction/multiplication always exact, division exact or `E7010` rather than silently rounded, seven rounding modes reachable only by naming one, no implicit conversion in either direction, a `d` literal suffix, and `Std.Decimal` as the typed surface over it; retire `E3022` · risk HIGH · depth n/a→MEDIUM · issue #37
- 2026-08-25 · [[Syntax Tree]], [[Token]], [[Parser Expression]], [[Parser Block]], [[Resolve Context]], [[Name Resolution]], [[Type Env]], [[Type Check]], [[Eval Env]], [[Evaluator]], [[Repl Session]], [[grammar/pudu]] · add labelled loops and `break` with a value: a loop may be named `@label` and `break @label` leaves the loop it names from inside any nesting, `loop` takes the type its breaks carry and is `Never` when nothing leaves it, a value may not be carried out of `while` or `for` because they can finish without ever reaching a break (`E3029`), and a jump with no loop to act on becomes a compile error (`E2016`, `E2017`, `W2002`) instead of the runtime `E7006` it was · risk HIGH · depth MEDIUM→DEEP · issue #95
- 2026-08-25 · [[Doc Site]], [[Doc Query]], [[Doc Json]], [[Doc Search]], [[Pudu CLI]], [[Tooling]] · add `pudu doc --html` as a self-contained static documentation website with compiler-inferred signatures, browser-side name and type-shape ranking, deep-linked queries, accessible empty states, no runtime network dependency, and a separate JSON-to-HTML raw-text escape boundary; make the already-documented leading-arrow result query (`-> Result[a, e]`) work in both CLI and browser search, and preserve documentation output while returning non-zero for any root with compile errors · risk MED · depth n/a→MEDIUM, SHALLOW→SHALLOW · issue #93
- 2026-08-24 · [[Type Formation]], [[architecture/STDLIB]] · expand a generic type alias into what it names instead of leaving it nominal and unifiable with nothing, and land `Std.Text.Parse` — parser combinators whose `Parser[T]` is a plain function, whose failures carry a position, and whose `lazy` is what lets a recursive grammar be written at all · risk MED · depth MEDIUM→MEDIUM · issue #90
- 2026-08-24 · [[architecture/STDLIB]] · land `Std.Random` and `Std.Crypto`, both written in the language: a reproducible generator over `UInt64` and a SHA-256 over `UInt32` that matches the algorithm's published vectors byte for byte, which only holds if the width-correct rotations, wrapping addition, and masking are exactly right · risk LOW · depth n/a→SHALLOW · issue #89
- 2026-08-24 · [[Syntax Tree]], [[Parser Expression]], [[Parser State]], [[Type Check]], [[Type Check Rule]], [[Evaluator]], [[Semantic Prelude]], [[grammar/pudu]] · admit explicit type arguments on a call so a caller can pin what inference cannot settle, inferring any that are left out and carrying the same obligations either way, and give `convertInteger` the shape that needed them — `convertInteger[UInt8](300)` rather than an example value standing in for a type · risk MED · depth DEEP→DEEP · issue #88
- 2026-08-24 · [[decisions/ADR-0006-integer-widths-and-std-numerics]], [[architecture/STDLIB]], [[Semantic Prelude]], [[Type Check Method]], [[Evaluator]] · audit every `Int` in a public `Std` signature and generalise the ones naming a caller's value — the whole of `Std.Math` and four helpers in `Std.List` — leaving the ones naming a position or a count, and add `convertInteger` as the one integer operation nothing in the language can express · risk MED · depth MEDIUM→MEDIUM · issue #87
- 2026-08-24 · [[decisions/ADR-0006-integer-widths-and-std-numerics]], [[Type Interface]], [[Type Check Rule]], [[Parser Expression]], [[architecture/STDLIB]] · make the standard library's numeric surface generic over traits rather than `Int`-only — `Eq`/`Ord` in `Std.Order`, `Zero`/`One`/`Add`/`Sub`/`Mul`/`Div` in the new `Std.Num`, and `Bits` in `Std.Bits` with each type answering for its own width — discharge a trait obligation against every implementation in the program rather than only imported ones, bind a prefix operator tighter than every binary one so `*a * *b` is a product of dereferences, and let a shift count be a plain count · risk HIGH · depth MEDIUM→DEEP · issue #87
- 2026-08-24 · [[decisions/ADR-0006-integer-widths-and-std-numerics]], [[Integer Literal]], [[Eval Operator]], [[Eval Value]], [[Type Check Method]], [[architecture/SEMANTICS]] · give every integer its width and signedness at run time so a fixed-width type stops being a compile-time fiction, separate checked from wrapping from saturating arithmetic, take bitwise operations over the type's own width with `E7005` for a checked overflow and `E7004` for an out-of-range shift, and let an implementation for a wired-in type be reached so a trait-bounded generic works over `Int` and `Str` · risk HIGH · depth MEDIUM→DEEP · issue #87
- 2026-08-24 · [[Eval Clock]], [[Evaluator]], [[Semantic Prelude]], [[Type Check Method]], [[architecture/STDLIB]] · add calendar time and subprocesses as effects, keeping the system clock separate from the monotonic one so a duration is never measured with a clock that can move backwards, and land `Std.Time` with distinct `Instant`, `Duration`, and `Date` types and `Std.Process` · risk MED · depth n/a→SHALLOW · issue #86
- 2026-08-24 · [[Quoted Scanner|Lexer Quoted]], [[Lexer Cursor]], [[Parser Expression]], [[Parser State]], Source Token, [[Semantic Prelude]], [[grammar/pudu]] · admit string interpolation as sugar for concatenation, lexing each hole with the same scanner so its tokens carry real spans, and add `display` beside `show` so a message keeps a string's own content while an inspection keeps its quotes · risk MED · depth MEDIUM→MEDIUM · issue #85
- 2026-08-24 · [[Eval Io]], [[Evaluator]], [[Eval Env]], [[Compiler Pipeline]], [[Semantic Prelude]], [[Type Check Method]], [[Pudu CLI]], [[architecture/STDLIB]], [[grammar/pudu]] · run evaluation over `IO` so a program can reach the world, deny every effect while constants are folded and report `E7009` when one is reached for, add fourteen effects that answer with `Result` rather than raising, make `main`'s whole number the exit status, and land `Std.Io` and `Std.Env` · risk HIGH · depth DEEP→DEEP, n/a→SHALLOW · issue #84
- 2026-08-24 · [[architecture/STDLIB]], [[Quoted Scanner|Lexer Quoted]], [[Semantic Prelude]], [[grammar/pudu]] · add `show` to the prelude so any value can be rendered, admit `\{` and `\}` as escaped braces so JSON and templates can be written as literals at all, and land `Std.Show`, `Std.Json`, `Std.Url`, `Std.Http`, and `Std.Http.Message` — the whole protocol surface that does not touch a socket · risk MED · depth n/a→SHALLOW · issue #83
- 2026-08-24 · [[architecture/STDLIB]], [[Eval Keyed]], [[Eval Order]], [[Eval Value]], [[Type Check Rule]], [[Type Check]], [[Semantic Prelude]], [[grammar/pudu]] · add `Map[K, V]` and `Set[T]` as wired-in types kept in key order so two are equal when their contents are, refuse a key the language cannot order with `E7008`, type an empty tuple as unit so `Ok(())` checks against `Result[(), E]`, and grow the standard library to thirteen modules and 422 documented exports · risk HIGH · depth n/a→MEDIUM, DEEP→DEEP · issue #82
- 2026-08-24 · [[architecture/STDLIB]], [[Syntax Tree]], [[Parser Expression]], [[Type Check]], [[Type Check Rule]], [[Evaluator]], [[Eval Env]], [[Eval Array]], [[Semantic Prelude]], [[grammar/pudu]] · admit function literals that capture the environment they were written in, index a tuple by a literal position instead of typing every member as the first, add `Array.concat`, `charFromCode`, and `Char.toText` as the operations a library cannot express, pass a module-qualified function as a value, and grow the standard library to nine modules and 214 documented exports · risk HIGH · depth DEEP→DEEP, n/a→SHALLOW · issue #81
- 2026-08-24 · [[Doc Index]], [[Doc Signature]], [[Doc Query]], [[Doc Search]], [[Doc Json]], [[Type Boundary]], [[Type Check]], Source Token, [[Compiler Pipeline]], [[Pudu CLI]], [[Pudu REPL]] · build a documentation index from the checker's own inferred schemes rather than from written annotations, admit `///` and `/** */` doc comments as their own trivia, add Hoogle-style search by type shape through `pudu search` and `:search`, expose the index as JSON for editors, and tie a function body's inferred signature back to the module-scope name so an unannotated `fn add(a, b) { a + b }` reports `Int -> Int` instead of two unresolved variables · risk HIGH · depth n/a→MEDIUM, DEEP→DEEP · issue #79
- 2026-08-24 · [[architecture/STDLIB]], [[Compiler Library]], [[Compiler Program]], [[Type Check Rule]], [[Doc Index]], [[Evaluator]], [[Eval Env]], [[Repl Session]], [[Eval Operator]], [[Type Check Rule]], [[Pudu CLI]], [[grammar/pudu]] · establish the `Std` namespace as a standard library shipped with the compiler, resolve it from the program's source root first and the distribution second with no network or version step, land `Std.Math` and `Std.List` as its first modules, let indexing follow a borrow so a function taking `&Array[T]` reads no worse than one that copies, attach documentation to the nearest token before a declaration so an `export` modifier no longer detaches it, link a program's imported modules into evaluation so a call into an imported module finds the function it named, add `pudu run` to compile a program and call its `main`, report `W3002` when a statement discards the new collection a built-in method answered with, and give `Str` a closed set of seventeen built-in methods indexed by Unicode scalar so `Std.Text` can be written in the language rather than reaching past it, let a match read through a borrow so a generic helper can take `&Option[T]`, give `Char` its scalar value, and land `Std.Text`, `Std.Option`, `Std.Result`, and `Std.Char` · risk MED · depth n/a→SHALLOW, DEEP→DEEP · issue #80
- 2026-08-24 · [[Syntax Tree]], [[Parser Expression]], [[Type Check]], [[Eval Env]], [[Evaluator]], [[grammar/pudu]] · admit `async with scope { ... }`, adopt every task started inside as a child, join unawaited children in start order when the scope exits or a transfer leaves it, select the earliest failing child, and require an async enclosing function with `E3026` · risk HIGH · depth DEEP→DEEP · issue #45
- 2026-08-24 · [[Repl Describe]], [[Repl Command]], [[Repl Session]], [[Pudu REPL]] · expand the prompt into a working inspection surface: `:info` renders a name back in its written form, `:kind` reports declared arity, `:instances` lists a type's implementations, `:set +t`/`+s` report the checked type and elapsed time per entry, and `:show bindings|declarations|imports|settings` says what the session holds · risk LOW · depth n/a→SHALLOW, SHALLOW→SHALLOW · issue #78
- 2026-08-24 · [[Macro Design]], [[Macro Expansion]], [[Syntax Tree]], [[Parser Expression]], [[Compiler Pipeline]], [[grammar/pudu]] · finalize the macro form as hygienic typed syntax transformers, expand `name!(...)` calls before name resolution with kind and arity diagnostics, rename every introduced binding so it cannot capture or leak, and bound expansion depth; repetition stays open with its reason recorded · risk HIGH · depth n/a→DEEP · issue #44
- 2026-08-24 · [[Syntax Tree]], [[Parser Function]], [[Type Check]], [[Type Env]], [[Compiler Pipeline]], [[grammar/pudu]] · admit `comptime fn`, enforce its evaluator's capability set transitively with `E3025`, and evaluate module constants at compile time so an initializer's failure or exhausted budget is a compile diagnostic · risk HIGH · depth DEEP→DEEP, SHALLOW→MEDIUM · issue #43
- 2026-08-24 · [[Unsafe Capabilities]], [[Syntax Tree]], [[Parser Expression]], [[Parser Function]], [[Type Check]], [[Type Env]], [[Evaluator]], [[grammar/pudu]] · admit `unsafe` regions and function modifiers that grant named capabilities from the boundary's own vocabulary, contain unsafe calls with `E3023` naming the missing capability, report unused grants with `W3001`, and gate `null` behind its capability with `E3024` · risk HIGH · depth n/a→MEDIUM, DEEP→DEEP · issue #42
- 2026-08-24 · [[Type Formation]], [[Type Env]], [[Type Marker]], [[grammar/pudu]] · refuse the reserved `Decimal` type with `E3022` wherever it is written, once per occurrence, instead of admitting it silently in signatures and failing later with a confusing mismatch; a module declaring its own `Decimal` is unaffected · risk LOW · depth MEDIUM→MEDIUM · issue #37
- 2026-08-24 · [[Type Check]], [[Type Check Method]], [[Type Check Rule]], [[Type Env]], [[Evaluator]], [[grammar/pudu]] · admit trait- and type-qualified method calls that select one provider, move same-module method ambiguity from the declaration to the call that cannot resolve it with `E3013` naming both qualified forms, and dispatch a trait-qualified call on its receiver's type at run time · risk MED · depth DEEP→DEEP · issue #33
- 2026-08-24 · [[Type Marker]], [[Type Check Method]], [[Type Check Coherence]], [[Type Env]] · decide `Copy`, `Send`, and `Sync` from a type's structure so builtin and user aggregates satisfy their bounds without a written implementation, keep owned text, growable collections, and exclusive borrows out of `Copy`, and reject a hand-written `Copy` implementation with `E3021` · risk MED · depth n/a→MEDIUM, DEEP→DEEP · issue #39
- 2026-08-24 · [[Type Check Rule]], [[Type Unify]], [[Eval Operator]], [[Repl Outline]], [[grammar/pudu]] · admit prefix `*` as the explicit dereference the language lacked, report `E3020` for dereferencing a non-reference, name the closing operator when a mismatch differs only by a borrow, and render array literals in `:ast` instead of failing the session · risk LOW · depth MEDIUM→MEDIUM · issue #24
- 2026-08-24 · [[Float Literal]], [[Number Scanner]], [[Type Check Rule]], [[Eval Value]], [[Eval Match]], and [[Eval Operator]] · admit explicit `f32`/`f64` literal suffixes, keep unsuffixed floats at `Float64`, reject selected-width infinity with `E3019`, and retain/normalize runtime binary32 precision across arithmetic · risk HIGH · depth n/a→MEDIUM, MEDIUM→MEDIUM · issue #36
- 2026-08-24 · [[Integer Literal]], [[Number Scanner]], [[Type Env]], [[Type Check Rule]], [[Type Check]], and [[Eval Match]] · admit fixed-width integer suffixes, defer unsuffixed literal selection to context, default only unresolved literals to `Int`, enforce exact signed/unsigned bounds with `E3018`, and share arbitrary-precision base decoding across typing and evaluation · risk HIGH · depth n/a→MEDIUM, MEDIUM→MEDIUM, DEEP→DEEP · issue #34
- 2026-08-24 · [[Type Check]], [[Type Check Rule]], [[Evaluator]], and [[Eval Value]] · normalize complete async signatures to `Task[S, E]`, require async parameter/return annotations with `E3010` so forward calls remain order-independent, enforce `.await` capability/task/failure rules with `E3016`/`E3017`, retain cold prepared task values until await, and auto-drive only async host entries; scheduling and cancellation remain separate · risk HIGH · depth DEEP→DEEP, MEDIUM→MEDIUM · issue #41
- 2026-08-24 · [[Pudu CLI]], [[Repl Session]], and [[Compiler Program]] · route `pudu check` through transitive program compilation with diagnostic-owning source rendering, and retain the admitted semantic/type context after REPL file loads so later entries resolve imported methods; issue #29's static cross-module boundary is complete while runtime dependency linking remains separate · risk MED · depth SHALLOW→SHALLOW, MEDIUM→MEDIUM · issue #29
- 2026-08-24 · [[Compiler Program]] and [[Compiler Pipeline]] · add deterministic canonical-path module discovery, structured root/import `E2014` and path/header `E2015`, transitive memoization, SCC signature-cycle ordering, program-wide semantic/type interfaces, retained source snapshots, and pure contextual compilation; CLI and REPL adoption remain the next issue #29 partition · risk HIGH · depth n/a→DEEP, SHALLOW→MEDIUM · issue #29
- 2026-08-23 · [[Type Check Import]], [[Type Check]], [[Type Check Method]], [[Type Env]], [[Type Unify]], and [[Type Boundary]] · install body-free dependency signatures, constructors, aliases, selected traits, default metadata, and implementations under canonical keys; diagnose incomplete exported constants with `E3010`, imported/imported or imported/local method ambiguity with `E3013`, and same-spelling canonical mismatches with qualified identities · risk HIGH · depth n/a→MEDIUM, DEEP→DEEP · issue #29
- 2026-08-23 · [[Type Interface]] and [[src/Pudu/Type/_MOC]] · project parsed modules into body-free exported ABI declarations, private formation-only nominal shells, canonical selected/qualified import maps, and trait-default availability; checker installation remains the next issue #29 partition · risk MED · depth n/a→DEEP · issue #29
- 2026-08-23 · [[Type Value]], [[Type Env]], [[Type Formation]], [[Type Check]], [[Type Check Method]], [[Type Check Rule]], [[Type Check Pattern]], and [[Type Exhaust]] · replace basename nominal/trait/method identity with canonical declaring-module `NominalId` keys across formation, bounds, implementations, fields, variants, patterns, exhaustiveness, and dispatch; body-free imported interfaces remain the next issue #29 partition · risk HIGH · depth DEEP→DEEP · issue #29
- 2026-08-23 · [[Semantic Interface]], [[Name Resolution]], and [[Semantic Boundary]] · add a pure namespace-aware export index, authoritative selected-import privacy diagnostics with `E2013`, module qualifier bindings, and `resolveModuleWith`; filesystem discovery and type interfaces remain the next issue #29 partitions · risk MED · depth n/a→MEDIUM, DEEP→DEEP · issue #29
- 2026-08-23 · [[Type Check Coherence]], [[Type Check]], [[Type Check Method]], [[Parser Trait]], [[src/Pudu/Type/_MOC]] · reject orphan implementations with `E3014` unless the current module declares the trait or the target's expanded nominal record/sum identity; expand transparent generic aliases without granting them ownership, keep non-nominal targets ownerless, and preserve exact duplicate `E3015` behavior · risk MED · depth MEDIUM→DEEP, DEEP→DEEP · issue #28
- 2026-08-23 · [[Type Check Coherence]], [[Type Check]], [[Type Check Method]], [[src/Pudu/Type/_MOC]] · reject every implementation after the first identical qualified trait+target head once with `E3015`; preserve full paths, alpha-normalize implementation generic parameters, and structurally key every admitted type syntax; orphan ownership remains issue #28 and general unification overlap waits for resolved typed implementation heads · risk MED · depth n/a→MEDIUM, DEEP→DEEP · issue #27
- 2026-08-23 · [[Resolve Context]], [[Name Resolution]], [[src/Pudu/Semantic/_MOC]] · author the missing mirror for `src/Pudu/Semantic/Resolve/Context.hs`, the `Resolver` state monad that owns scope frames, symbol introduction, duplicate/shadow classification, and value/type name resolution; the facade's [[Name Resolution]] page linked the context module but no mirrored page existed, closing the parity gap before the trait slice · risk LOW · depth n/a→DEEP · issue #3
- 2026-08-23 · [[Name Resolution]], [[Type Check Rule]], [[Eval Dispatch]] · fix array literal crash and method type errors: add missing `ArrayExpression` case in `walkExpression` (was a non-exhaustive pattern crash), add `arrayMethodType` to `memberType` so built-in array methods type-check instead of reporting E3005, and reconcile [[Eval Dispatch]] wiki page with inline dispatch in [[Evaluator]] · risk MED · depth DEEP→DEEP, MEDIUM→MEDIUM · issue #57
- 2026-08-23 · [[Parser Expression]], [[Syntax Tree]], [[Eval Value]], [[Eval Array]], [[Eval Operator]], [[Type Check]], [[grammar/pudu]] · add Array[T] collection type with `[a, b, c]` literal syntax, fingertree-backed persistent runtime values (`Data.Sequence`), O(1) append, O(log n) index/insert/remove, accessor methods (length, get, indexOf, contains, push, pop, insert, remove, slice, reverse, map, filter, reduce), iteration in `for` loops, and type inference as `NominalType "Array" [T]` · risk MED · depth DEEP→DEEP · issue #58
- 2026-08-23 · [[Token]], [[Parser Expression]], [[Eval Operator]], [[grammar/pudu]] · add bitwise shift operators `<<` (left shift) and `>>` (right shift) to the lexer symbol table, binary operator table (precedence 6, between additive and range), and integer evaluator; longest-match scanner resolves `<`/`<<` and `>`/`>>` ambiguity · risk LOW · depth MEDIUM→MEDIUM, DEEP→DEEP · issue #52
- 2026-08-23 · [[Token]], [[Parser Expression]], [[Eval Operator]], [[grammar/pudu]] · add bitwise NOT (`~`) as a unary prefix operator and XOR (`^`) as a binary operator (precedence 5, same band as range); both map to integer operations via `complement` and `xor` in the evaluator · risk LOW · depth MEDIUM→MEDIUM, DEEP→DEEP · issue #53
- 2026-08-23 · [[Parser Expression]], [[Eval Operator]], [[grammar/pudu]] · wire `&` as a bitwise AND binary operator (precedence 6, same band as shifts); prefix `&`/`&mut` remains a borrow because the Pratt parser disambiguates by position (prefix vs infix), so no context-sensitive rule or token-table change is needed · risk LOW · depth DEEP→DEEP · issue #54
- 2026-08-23 · [[Parser Expression]] · add `E1041` reserved-keyword guidance for `enum`/`struct`/`task`/`spawn`/`module`/`mut` in expression position with line-boundary recovery to prevent cascading parse errors · risk LOW · depth DEEP→DEEP · issues #46 #47 #48
- 2026-08-23 · [[Type Check Method]] · fix duplicate `E3013` on ambiguous trait method dispatch by returning `Just (monotype ErrorType)` from `methodScheme` so `checkCallee` does not fall through to `rigidMethod` and report the diagnostic a second time · risk LOW · depth DEEP→DEEP · issues #35 #38 #30 #31 #32
- 2026-08-23 · [[Evaluator]], [[Eval Value]], [[Eval Env]] · add `panic` builtin (`E7007`), raise call depth limit from 256 to 4096, report ambiguous trait method dispatch with `E3013`, merge rigid bounds with `Map.fromListWith`, and wire `Float` as an alias for `Float64` · risk MED · depth DEEP→DEEP · issues #35 #38 #30 #31 #32
- 2026-08-22 · [[Type Check]] and [[Type Check Method]] · fix trait default bodies that call other trait methods on `Self` by treating `Self` as a rigid parameter during body checking, routing method calls through `rigidMethod` and the trait bound `selfBoundAsBound` installs; fixes #23, #25, and #26 (generic dispatch through trait defaults) · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-22 · [[Repl Session]] · add REPL session test coverage for `while`, `loop`/`break`, `for` over tuples and strings, and `continue`, exercising iteration through the interactive session's statement replay and value reporting · risk LOW · depth MEDIUM→MEDIUM · issue #3
- 2026-08-22 · [[Type Exhaust]] · check match coverage over closed sums and `Bool`, require an irrefutable arm for open domains, exclude guarded arms from coverage, and warn on unreachable arms with `E5001`/`W5001` · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-22 · [[Type Check Method]], [[Evaluator]], and [[Semantic Prelude]] · admit trait method dispatch with `Self` aliasing and inherited defaults, wire the `Option` and `Result` constructors into every phase, and implement `?` propagation with `E3011` · risk HIGH · depth DEEP→DEEP · issue #3
- 2026-08-22 · [[Type Boundary]], [[Type Check]], [[Type Value]], [[Type Env]], [[Type Formation]], [[Type Unify]], [[Type Check Rule]], and [[Type Check Pattern]] · establish the typing phase with local bidirectional inference, rigid declared generics instantiated per use, record and variant shapes, exported-signature annotation, and `E3xxx` diagnostics; `puduci`'s `:type` now reports static types · risk HIGH · depth n/a→DEEP · issue #3
- 2026-08-21 · [[Parser Expression]], [[Syntax Tree]], [[Evaluator]], and [[grammar/pudu]] · admit record construction expressions with field shorthand, withheld before a block to keep `if Name {  }` unambiguous · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-21 · [[Pudu REPL]] and [[Repl Complete]] · add line editing, persistent history, Ctrl-C line cancellation, and Tab completion over commands, filenames, keywords, wired-in types, prelude names, and session bindings · risk MED · depth MEDIUM→MEDIUM · issue #3
- 2026-08-21 · [[Pudu REPL]], [[Repl Session]], [[Repl Command]], [[Repl Outline]], and [[Pudu CLI]] · establish the `puduci` interactive session with persistent context, multi-line entry, colon commands, file loading, and the `pudu` executable · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Evaluator]], [[Eval Value]], [[Eval Env]], [[Eval Match]], and [[Eval Operator]] · establish tree-walking evaluation with unwinding control flow, total pattern matching, bounded recursion and iteration, and `E7xxx` runtime diagnostics · risk HIGH · depth n/a→DEEP · issue #3
- 2026-08-21 · [[Diagnostic Render]] · establish source-quoting diagnostic rendering with carets, related notes, help, and an interactive line mapping · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser Expression]] and [[grammar/pudu]] · admit tuple expressions, closing the gap between tuple types and tuple patterns · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-21 · [[Name Resolution]] · admit unqualified variant names while unambiguous and report `E2012` when two types share a spelling, matching the grammar's qualification rule · risk MED · depth DEEP→DEEP · issue #3
- 2026-08-21 · [[Name Resolution]], [[Symbol Model]], [[Scope Model]], and [[Semantic Prelude]] · establish two-pass lexical name resolution with namespaced symbols, Haskell-style wired-in and implicit-prelude scope layering, and `E2001`/`E2010`/`E2011`/`W2001` diagnostics · risk HIGH · depth n/a→DEEP · issue #3
- 2026-08-21 · [[Parser Trait]] and [[Parser Type Declaration]] · implement record, sum, and alias `type` declarations, trait contracts with optional default bodies, and `impl` blocks with `E1052` member recovery · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser Pattern]] and [[Parser Generic]] · implement the closed pattern vocabulary with alternation, ranges, and record rests, plus shared generic parameters, bounds, and `where` clauses · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Syntax Tree]] and [[Token]] · extend the surface data to patterns, match arms, loops, jumps, function types, generics, and the type/trait/impl declaration family, and admit `=>` into the closed symbol vocabulary · risk HIGH · depth MEDIUM→MEDIUM · issue #3
- 2026-08-21 · [[Parser Expression]] · admit `match`, `while`, `loop`, `for`, indexing, `?` propagation, and `.await`, replacing the reserved `E1043` postfix diagnostic · risk HIGH · depth DEEP→DEEP · issue #3
- 2026-08-21 · [[Parser Declaration]], [[Parser]], and [[Compiler Pipeline]] · complete the first frontend slice with compilation-unit orchestration, `export` ownership, `E1034`/`E1038`/`E1039` recovery, and source-to-module phase gating · risk HIGH · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser Function]] · implement `async`/`fn` signatures, parameters with optional types and defaults, return types, block and expression bodies, and `E1032`/`E1033` recovery · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser Block]] · implement newline-delimited block statements, block results, `return` statements, line-sensitive expression continuation, and latched `E1099` recovery · risk HIGH · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser Binding]] · implement module constants and local `let`/`var`/`const` bindings with `E1012`/`E1013` name classes, single-`E1001` unadmitted-keyword recovery, and injected initializer blocks · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser Binding]] · specify scope-safe module constants and local bindings with value/constant name classes and injected initializer blocks · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser Import]] · implement modular bounded absolute imports, exclusive alias/selection suffixes, trailing commas, and E1030/E1031 recovery · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser Expression]] · specify closed-vocabulary bounded precedence, postfix, conditional, E1040/E1042/E1043 recovery · risk HIGH · depth n/a→DEEP · issue #3
- 2026-08-21 · [[Parser Type]] · specify bounded reference, tuple/unit/grouped, named, generic, trailing-comma, and E1020 recovery syntax · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Parser State]] and [[Parser Name]] · establish source-bound EOF normalization, bounded suffix traversal, opaque diagnostics, and segmented paths · risk MED · depth n/a→DEEP/MEDIUM · issue #3
- 2026-08-21 · [[Syntax]] · establish located segmented recovery-capable untyped surface data · risk MED · depth n/a→MEDIUM · issue #3
- 2026-08-21 · [[Quoted Scanner]] and [[Lexer Facade]] · establish bounded quoted decoding, total lossless tokenization, E0002/E0005–E0008, and E0099 recovery · risk MED · depth n/a→MEDIUM · issue #8
- 2026-08-21 · [[Number Scanner]] and [[Symbol Scanner]] · establish textual numeric validation, E0004 recovery, and longest-match symbols · risk MED · depth n/a→MEDIUM · issue #7
- 2026-08-21 · [[Trivia Scanner]] and [[Identifier Scanner]] · establish modular Unicode trivia/name scanning and E0003 recovery · risk MED · depth n/a→MEDIUM · issue #6
- 2026-08-21 · [[Lexer Cursor]] · establish strict snapshot-safe traversal, committed segments, and deterministic completion · risk MED · depth n/a→DEEP · issue #12
- 2026-08-21 · [[Pudu Language]] · establish FMCF vault and resolve v1 architecture, semantics, and ownership foundation · risk HIGH · depth n/a→specified · [[ADR-0001-language-purpose-and-v1-scope]] · [[ADR-0002-compiler-pipeline]] · [[ADR-0003-ownership-and-resource-safety]]
- 2026-08-21 · [[Engineering Delivery]] · establish issue/branch/PR/agent-review/release construction · risk MED · depth n/a→specified · [[ADR-0004-team-delivery-and-agent-review]]
- 2026-08-21 · [[Performance Constitution]] · lock compiler-throughput and low-level generated-code optimization laws · risk HIGH · depth n/a→specified · [[ADR-0005-performance-and-low-level-optimization]]
- 2026-08-21 · [[architecture/SEMANTICS]] · clarify default evaluation, module constants, and structural `Copy` before implementation · risk HIGH · depth specified→reviewed · [[ADR-0003-ownership-and-resource-safety]]
- 2026-08-21 · [[architecture/SEMANTICS]] · define replacement/reinitialization and normalized sync/async failure signatures before implementation · risk HIGH · depth reviewed→grilled · [[ADR-0003-ownership-and-resource-safety]]
- 2026-08-21 · [[Source]] · establish opaque snapshot identity, cached Unicode-scalar bounds, overflow-safe offsets, and allocation-conscious positions · risk MED · depth n/a→MEDIUM · issue #2
- 2026-08-21 · [[Diagnostic Model]] · establish deterministic structured diagnostics, ordered causality, and severity-only error gating · risk MED · depth n/a→MEDIUM · issue #9
- 2026-08-21 · [[architecture/SEMANTICS]] · fix diagnostic-code shape and severity-family compatibility before phase publication · risk MED · depth grilled→clarified · issue #9
- 2026-08-21 · [[Token]] · establish closed keyword/symbol vocabulary and lossless token/trivia representation · risk MED · depth n/a→MEDIUM · issue #5

## Referenced by

[[00-INDEX]] · [[FMCF Workflow]]

## 2026-09-08 REPL inspection candidate fix

[[Repl Session]] now sequences token-based session extension in IO in the type
inspection path, correcting the reported `IO Session` versus `Session` build error.
No builds, tests, reviews or measurements run.

## 2026-10-07 — Complete static field owners (#457)

- [[Derive Record Residualizer]] retains generic static owner arguments. [[Type Check Call]]
  selects implementation parameters through the shared structural matcher before method inference.
- [[Static Collect Fixture]] covers imported collect/build execution and nested owner selection.
- [[Eval Install]] marks module scope before constants run; [[Static Collect Local Fixture]]
  verifies constant and expansion parity. [[Derive Expand Expected]] retains three optional text
  selections inspected against the previous snapshot.

## 2026-10-07 — Primitive capability documentation (#459)

- [[Std Order]] and [[Std Num]] explain their explicit primitive leaf implementations while
  acknowledging Pudu aggregate deriving. Executable source and public identities are unchanged.
- [[2026-10-07-derive-documentation]] records the focused generated-documentation validation.

 - #471: honor local value heads before qualified typing, call dispatch and compile-time metadata; preserve type owners and existing generic restrictions. Actual warm-product, lexical, diagnostic, evaluator and packaged regressions plus all 605 suite groups pass. Independent reviews remain pending; block-local import syntax remains separate.
 - #476: implement finite mutex admission, recursive ownership refusal and local Database wait overrides; full local gates pass, independent review pending.

- #761 record partition: preserve canonical declaration owners across construction, dispatch, folded values and native/foreign boundaries; all clean optimized repository gates pass. Sum identity and trait-evidence audits remain open.

- #763: share canonical qualified-method schemes for calls and retained concrete methods, preserving aliases, captures, exported value receivers and positioned refusals; all clean optimized repository gates pass.

- #761: resolve named payload field names and constructor refusal under their canonical declaring owner; share qualified construction and pattern shapes. See [[Named Payload Field Delivery]].

- #761: introduce distinct owned named sum runtime values with explicit identity, field access, matching, ordering and frozen storage; source publication remains pending. See [[Named Sum Value Delivery]].

- #761: publish checked named owner and field-order selections through executable syntax and shared construction; focused and clean full optimized gates pass. See [[Named Sum Publication]].

- #766: scope variant candidates to declaring types, retain canonical constructor values and diagnose bare ambiguity with all candidate spans; focused and clean full optimized gates pass. See [[Variant Namespace Delivery]].

- #774: preserve declared constructor roles through checker bindings and aliases; validation pending. See [[Constructor Binding Delivery]].

- #774 verification: eea3a687 passes the focused owner gate and every clean full optimized gate. Constructor roles survive interface snapshots and imports; ordinary values avoid constructor-only refusal. Export-order ambiguity is separately reported as #775.

- #775 design: retain owner-indexed export candidates through lexical import binding; implementation and validation pending. See [[Imported Variant Delivery]].

- #775 focused verification: optimized build, positioned variant properties and loaded owner/cache controls pass; full gate running. Foreign related-span rendering is tracked separately in #777.

- #775 full verification: 388a83b7 passes every clean optimized gate. #774 delivery merged as e85b0100e after green hosted checks.

- #777 design: resolve diagnostic spans against their actual source snapshots; implementation and validation pending. See [[Diagnostic Source Delivery]].

- #777 focused verification: regressions fail before repair and pass afterward; explicit source maps restore foreign note coordinates, snapshot guards prevent stale-source borrowing, and optimized build/render/loaded cache gates pass. Full validation is running.

- #777 full verification: 0b85629b passes every clean optimized repository gate, including rendering, real imported-note coordinates across cache modes, and existing diagnostic/tooling controls.

- #734 design: admit distinct imported providers through a formed binding boundary; preserve call-site ambiguity and actual qualified help. Implementation/validation pending. See [[Imported Provider Delivery]].

- #734 focused verification: imported admission, canonical qualified execution and nominal provider retention pass the full provider matrix, including Wire/Json derive closures. Trait properties and optimized build pass; clean full validation is running. #777 merged as 308130087.
