---
type: module
path: "@root/packages/pudu/v0.1/app/Main.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.35
depth_status: SHALLOW
coupling: 3.0
interface_stability: 0.9
tags: [module, shallow]
aliases: [Pudu CLI]
---

# Pudu CLI

## Frame integration (#499)

Wrap executable main with [[CLI Memory Failure]], preserving every other host
exception. Native builds run [[Compiler Frame Lowering]] before [[Backend Emit]];
located frame faults use existing E6001 refusal rendering and cannot reach the
toolchain. Resolved Grill Log: no compiler import from backend, no fallback,
no C source produced from a failed frame pass. Independent review pending.

## Bundle environment ownership (#460)

`runBundled` compiles through the explicit isolated bundle entry and shares the ordinary compiled
program runner. It does not change `PUDU_LIB`, any other environment variable or the working
directory. The temporary materialization root belongs only to resolution and remains private.
Resolved Grill Log: preserve absent, empty and supplied environment values during execution;
changing and restoring a variable afterward cannot preserve what the running program observes.

## Program entry check (#1247)

A module without `main` is a library and is valid for `pudu check`, `fmt`, import and publishing.
The commands that execute a module ask first whether the checked root is a program: `pudu run`,
`pudu explain`, `pudu test` and `pudu build` (bundle, native executable or mobile application).
The shared rules come from [[Compiler Entry]] (`entryRefusals`, `entryName`); the entry point only
renders them.

- `pudu run` and `pudu explain` print each refusal on standard error through `requireEntry` and exit 1
  before anything runs. Before this change a missing `main` ran as one that answered unit, exit 0.
- `pudu test` distinguishes how a file was found. `discoverTestFiles` pairs each path with whether it was
  named on the command line. A named file that is not a program prints its E2020/E2021 diagnostics and a
  FAIL line "not a program". A file found by walking a directory (including the default `test`, `tests`
  and `test-fixtures` directories) that has no `main` prints `SKIP  <file>  a library without main`, and
  is not counted in the passed/total summary. `runTestFile` takes the named flag and answers
  `Maybe (Bool, Int)`, with Nothing for a skipped library. If every file found is skipped, the run prints
  "pudu test: no test programs found; every file found is a library without main" and exits 1.
- The native build calls `entryRefusals` before lowering, so a missing `main` no longer surfaces as an
  unrelated E6001 about another function. A native mobile static-library package is not checked.
- The bundle build refuses before writing its output.
- Refusals are E2020 (no `main`) and E2021 (`main` takes parameters). Parameters are read through
  `Std.Env`, not passed to `main`.

Resolved Grill Log: walked libraries are skipped but named files fail, because a directory of tests holds
the helper modules those tests import, and a helper has no entry by design. A file a reader names on the
command line is a request to run it, so a missing entry there is a failure with its diagnostics.

Resolved Grill Log: one function serves every executing command, so the interpreter, the native build
and the test runner cannot disagree about whether a file can run. The check sits after type checking
and before evaluation, lowering or bundling; a checker rule would reject libraries. See
[[Compiler Entry]] and [[Compiler Entry Spec]].

## Purpose

Provide the `pudu` executable: start `puduci`, check files, and report version and usage.

`pudu expand <file>` prints the implementations the file's derive requests generate, or its diagnostics.

## Interface

### Commands

```
pudu                 start the puduci interactive session
pudu repl [file]     start puduci, optionally loading a file
pudu check <file>... compile files and report diagnostics
pudu lint [--json] [--fix] [--allow CODE] <path>...  analyze files or directories
pudu run <file>      compile a program and run its main function
pudu watch <file>    watch project sources and restart program on change
pudu test [path]...  discover and execute test fixtures, reporting assertion summaries
pudu init [path] [--name @owner/repo] [--lib]   scaffold an application or package library
pudu doc <file>...   describe every name a program declares
pudu doc --json ...  the same index, for an editor or a search server
pudu doc --html ...  emit a self-contained searchable documentation page
pudu search <query> <file>...  find a name, or a type shape
pudu install | uninstall | update | upgrade | deps | tree   package commands ([[architecture/PACKAGES]])
pudu login | logout | whoami | release <version> | search <words>...   publication commands
pudu version         print the version
pudu help            print usage
```

### Governance

- Runtime capabilities and GC workers have independent budgets. The executable
  retains its existing all-core capability selection for servers while
  [[Pudu Cabal Manifest]] bounds default parallel collection to two workers.
  Explicit collection RTS flags remain available. The runtime-worker comment
  must not claim that using every core makes compilation universally faster;
  measured allocation-heavy serial work demonstrates collector overhead.

- `check`, `run`, `explain`, and `test` compile through the [[Compiler Cache]]: unchanged modules'
  products from earlier runs are reused. `PUDU_CACHE=off` compiles everything from source.

- `pudu lsp` speaks the language server protocol over stdio. It takes no arguments and reads until the client closes the stream; everything it answers comes from the same compile the other commands run.
- A refresh installation must overwrite the selected executable path deliberately. Until the
  binary version advances per build, freshness is proven behaviorally: the installed executable
  checks the recent-language compatibility source without diagnostics and passes the real stdio
  LSP session against that same surface. The documented refresh puts that directory first on
  `PATH` and asserts the resolved path before either behavioral check.
- `pudu fmt` rewrites files in place, `--check` reports which would change and exits non-zero without touching any, and `--stdout` writes the result for a caller that wants to diff it. The check form is the shape a continuous-integration step needs.
- `pudu lint` delegates to [[Pudu CLI Lint]]. It reuses the typed compiler result, includes existing
  compiler warnings as native rules, supports deterministic human/JSON output and narrow explicit
  suppression, and applies only source-verified safe edits before recompiling.

- `main`'s answer decides what the run does. A whole number becomes the exit status, because that is
  what a shell reads and a program returning one meant it as a status. Unit prints nothing, and so
  does a completed `Ok(())`: a `main` whose last statement is `print(...)` ends with a `Result[(), Str]`
  that carries nothing for the reader. `Err(...)` is a failure: its rendered value goes to standard
  error followed by a newline, and the exit status is 1, so scripts and continuous integration see the
  failure. `Ok(value)` with a non-unit payload is still printed on standard output with exit status 0.
  Anything else is printed, so a program that answers with a value can be run and read without writing
  its own output call.

- `pudu run` links the program's dependencies and calls `main` in the root module. A program with
  errors is not run: evaluating a module whose meaning was never established produces a second, less
  useful account of the same defect.
- A run prints its result only when there is one, so a `main` returning unit, or a completed `Ok(())`,
  prints nothing and a shell pipeline stays usable.

## Successful result reporting

`reportResult` in `app/Main.hs` matches `SumValue "Result" "Ok" [UnitValue]` and exits successfully
without output. A `SumValue "Result" "Err"` value is rendered to standard error and exits with status 1.
The native entry tail in [[Backend Frame Program]] makes the same decisions: a sum whose variants are
exactly `Ok` and `Err` answers both layout indices, a box whose tag equals Ok's index returns 0 without
reporting, and a box whose tag equals Err's index writes the rendered value to standard error and returns
1. Every other box falls through to the shared report on standard output with status 0.

Resolved Grill Log: **Q:** Why should a completed `Ok(())` print nothing? **A:** It carries no
value for the reader; the only thing the line would tell them is that `print` succeeded, which a
silent run already implies. **Q:** Why does `Err` now exit with status 1 and write to standard error?
**A:** An `Err` from `main` is a failure, so scripts and continuous integration must see a non-zero
status, and the error text belongs where errors go (#1245). **Q:** Why look up the tag index from the layout instead of assuming it? **A:** The
layout is the only place that fixes which variant index `Ok` occupies for a given sum, so an
assumed index would break on any sum that orders its variants differently.

- `search` names two commands. When every argument after the query is an existing path it is the
  declaration search over those sources; otherwise the words search published packages. The
  declaration form predates package search and keeps its meaning.
- `pudu help` lists the package and publication commands a generated project's README names.

- `pudu doc` and `pudu search` write the index to stdout and every diagnostic to stderr, so a
  program with errors still yields a machine-readable index rather than a corrupted one.
- Documentation and search finish writing every recoverable result before returning non-zero when
  any indexed root has error diagnostics. Output availability never turns a failed compile into a
  successful process status.
- `pudu doc --json` and `pudu doc` emit the same index. Nothing is expressible in the human form
  that the machine form omits, so a tool never has to scrape the terminal output.
- `pudu doc --html` projects that same index through [[Doc Site]]. It writes one complete page to
  stdout, so redirection chooses the artifact path and the CLI does not invent directory or
  overwrite policy.

- The entry point decides presentation and the library decides meaning: colour, exit codes, and stream choice live here, and nothing here parses or evaluates Pudu.
- Colour is used only for an interactive terminal and never when `NO_COLOR` is set, so piped and redirected output stays plain and diffable.
- `check` treats every named file as a root and compiles its transitive dependency graph through [[Compiler Program]], reporting all diagnostics before failing. Separate roots remain separate invocations until a manifest defines one project graph.
- Exit status is the contract for scripts: zero when no error-severity diagnostic was produced, non-zero otherwise. Warnings alone do not fail.
- Missing, unreadable, or non-file roots flow through [[Compiler Program]] as structured `E2014` diagnostics and produce a non-zero status; the CLI does not race a separate existence probe against the authoritative read. Unknown commands remain stderr usage failures.

- `pudu test` discovers `.pudu` test files under `test/`, `tests/`, or the paths provided on the command line. It compiles and evaluates each file, tallying assertions and failures. It reports a clean test suite summary and exits with code 0 on all pass, or code 1 on any failure.
- `pudu init` delegates project creation to [[Pudu CLI Init]]. It initializes a canonical
  `pudu.toml`, runnable source, an executable test, README, and ignore file. Existing regular
  scaffold files are preserved, while an existing manifest, symlink, or incompatible filesystem
  object is refused before managed content is written.
  Generated application code is Pudu-only and forms the graph `Main → App.Greeting →
  Domain.Greeting`; the effectful composition root depends inward on pure policy, never the reverse.
  `--lib` instead writes a root-owned library module and its test. `--name` selects an identity
  validated by the package system, including a publishable `@owner/repo`.
- `pudu watch` watches the project root enclosing the specified file, automatically restarting the program on source changes:
  - Scopes child process lifetime using `bracket`, ensuring that terminating or re-spawning a process terminates the running handle and reaps the exit status before launching the next iteration.
  - Debounces rapid saves using a 100ms settling loop until both file modification times and file sizes stabilize.
  - Traverses directory trees with symlink cycle detection via canonicalized ancestor path tracking.
  - Monitors both `.pudu` sources and `pudu.toml` manifest files, skipping build/tool directories (`.git`, `.pudu`, `dist-newstyle`, `node_modules`, `target`).
  - Reports changed file names using fast `Map` difference indexing.

### Linkage

- **Requires:** [[Compiler Pipeline]], [[Compiler Program]], [[Diagnostic Render]], [[Doc Site]], [[Pudu REPL]], [[Source]].
- **Consumed by:** people and scripts.

## Algorithm

Read arguments, detect the render style once, dispatch to the session, checker, runner, test discovery runner, or initializer, and exit with the status the results imply.

## Negative Logic (Prohibited Paths)

- No compilation logic or environment-driven behaviour beyond `NO_COLOR`, and no output that a
  script cannot interpret from the exit status. Project lint policy is owned by [[Pudu CLI Lint]],
  not parsed in this entry point.
- No direct dependency-path construction; [[Compiler Program]] owns source-root and module-name policy.
- `pudu init` must never overwrite an existing `pudu.toml`.

## Edge Cases

- `pudu check` with no files is a usage error rather than a silent success.
- The last line counts the suites that passed, the assertions held in them, and the checks that did not hold in the others. A part that counts nothing is left out. The checks themselves are named by `Test.report` ([[Std Test]]), above the line of their file.
- `pudu test` with no matching test files reports that zero test suites were discovered and exits with an informative message.
- `pudu init` on an existing package reports that `pudu.toml` already exists and refuses modification.
- Directory-derived package names are normalized to the lowercase ASCII/hyphen grammar; a name
  with no admissible characters or one claiming the reserved `std` or `core` namespace is refused.
- A concurrent initializer cannot interleave scaffold writes. The manifest is committed last, so
  it never marks a project complete before every newly managed file has reached its destination.
- `pudu doc --html` with no files is the same explicit usage error as the other documentation
  formats; an intentionally empty site can still be rendered by the pure [[Doc Site]] interface.
- A path may exist and still be unreadable; `check` trusts the loader's diagnostic result, so this cannot become a zero-error summary.
- Standard output is set to UTF-8 by the session so identifiers outside ASCII render correctly.

## Depth

DEPTH 0.35 (SHALLOW by intent). It is the presentation boundary; deepening it would move language behaviour out of the library.

## Desktop applications (#833)

`pudu desktop <command> ...` runs [[Std Desktop Cli]] from the first library root that holds
`Std/Desktop/Cli.pudu`, with the remaining arguments as the program's own. The compiler adds no
packaging logic of its own: the tool is a Pudu program using the standard library.

## Grill Log

- **Q:** Should `pudu desktop` be implemented in the compiler? **A:** No. _Rationale:_ packaging
  is file, archive and process work the standard library already does, and keeping it in Pudu makes
  the tool the same code an application can call. The compiler only locates the program.

- **Q:** Which modules does `pudu build --native` lower? **A:** Every module of the compiled program, through `programNativeModules`; a construct still outside the native subset in any of them refuses at its own span (#539).

- **Q:** Reduce server runtime capabilities to accelerate serial loops? **A:**
  Keep worker parallelism and limit the separate collection budget. Validate
  concurrent request behavior and ordinary CLI gates after linking the default.

- **Q:** Should `pudu search` belong to the package commands alone? **A:** No. _Rationale:_ the
  declaration search `search <query> <file>...` shipped first and is documented; existing paths
  after the query are an unambiguous signal, and package words are not paths. _Rejected:_ a
  renamed declaration search; dispatch by argument count.
- **Q:** Should the checker stop at the first failing file? **A:** No. _Rationale:_ a person fixing a project wants every file's diagnostics in one run. _Rejected:_ fail-fast checking.
- **Q:** Where is colour decided? **A:** Here, once, from the terminal and `NO_COLOR`. _Rationale:_ [[Diagnostic Render]] stays pure and testable byte for byte. _Rejected:_ ambient detection inside the renderer.
- **Q:** Should `pudu check B.pudu` ignore `B`'s imports? **A:** No; each argument is a root program and its absolute imports are loaded transitively. _Rationale:_ command-line and REPL loading must compile the program the file declares. _Rejected:_ independent opaque single-file checks.
- **Q:** Should `pudu doc --html` take an output directory? **A:** No. _Rationale:_ the page is one
  artifact and stdout composes with shells, build tools, and release pipelines without defining
  overwrite behaviour in the compiler. _Rejected:_ an output path with implicit replacement.
- **Q:** Should installation rely on Cabal's default binary directory? **A:** Not for a refresh.
  _Rationale:_ the shell may resolve an older executable from another directory first, so the
  documented refresh names `~/.local/bin` and allows overwrite explicitly. _Rejected:_ installing
  successfully somewhere and assuming the editor found that copy.
- **Q:** How should `pudu test` discover test fixtures when no paths are passed?
  **A:** Search standard directory paths `test/`, `tests/`, and `test-fixtures/` for `.pudu` files, or allow specific test file targets.
  _Rationale:_ Standardizes project discovery without requiring rigid test manifests.
- **Q:** How are assertion counts and outcomes communicated by `pudu test`?
  **A:** Each test file is evaluated via `evaluateProgramEntryPlaced`, which is `evaluateProgramEntry` with the place text of [[Diagnostic Calls]] added. An integer exit code represents the count of assertions held. A panic, exception, or runtime error is treated as a test failure. The CLI prints individual test progress, passed assertion counts, total elapsed count, and exits with 0 on all tests passing, or non-zero if any test failed.
- **Q:** What does `pudu init` generate?
  **A:** It creates a canonical `pudu.toml` with identity, version, language, source, and package
  metadata; a runnable application or a root-owned library with `--lib`; a test, README, and
  `.gitignore`. It never overwrites an existing `pudu.toml`.
  _Rationale:_ Protects existing project configurations while providing immediate onboarding.
- **Q:** Refuse a directory merely because it already contains `src/Main.pudu` or a test?
  **A:** No. _Rationale:_ `init` is also how an existing source directory becomes a canonical
  project; regular files are preserved and only missing scaffold pieces are created. _Rejected:_
  overwriting source; requiring an empty directory.
- **Q:** Require a new Pudu developer to edit Haskell? **A:** No. The generated manifest, source
  graph, and tests contain Pudu only. Haskell remains an implementation language of the current
  bootstrap compiler until the separately governed self-hosting milestone; it is not part of an
  initialized project's source or build workflow.
- **Q:** Put the expansion logic in the executable? **A:** No; [[Derive Expansion Output]] owns it and the executable dispatches.

## Command help routing (#1275)

`--help` or `-h` directly after a command prints that command's help on standard output with status 0.
After a program path the option belongs to the program. A known command given no argument says so,
prints its help on standard error and exits with status 1. A single argument ending in `.pudu` opens
the prompt on that file when the file exists, as `pudu [repl] [file]` states. Otherwise the command
prints "pudu: cannot find <file>" and exits with status 1. `pudu repl <file>` applies the same check and the same message. A lone `--` or `-` is passed through as an
argument. Arguments that no command takes print one message from `refusedCommand`: a known command
name lists its forms, and any other name names the nearest command, not the whole help screen. Every rule above is read from the table in [[CLI Usage]].

## Referenced by

[[src/Pudu/_MOC]] · [[Pudu REPL]] · [[Diagnostic Render]] · [[Compiler Pipeline]] · [[Tooling]] · [[Pudu CLI Watch]] · [[Pudu CLI Live]]

## Manifest string escaping

Project initialization normalizes its directory-derived package name to the package grammar rather
than merely escaping arbitrary text into TOML. Existing regular files remain preserved. The
initialization module's focused filesystem properties and the end-to-end generated-project gate are
the readiness evidence.

## Initialization path validation and bundle isolation

`pudu init` normalizes and validates target directory paths, preventing accidental target escapes. It populates `package.language` with the canonical minor-bounded constraint from `Pudu.Version`. Bundled binary execution (`runBundled`) extracts attached modules into an isolated temporary directory and gives that root to resolution while preserving the caller's environment.

`pudu build` compiles through an in-memory product cache and includes the collected entries in the
bundle. `runBundled` seeds an in-memory cache from those entries when the bundled compiler version
matches. An older bundle or mismatched version compiles from the bundled sources. Bundle execution
never opens or prunes the host product cache ([[Compiler Cache]], [[Pudu Bundle]]).
When `--runtime` names an executable, the build attaches only source modules: that executable's
cache compatibility cannot be established from its version string.

### Resolved Grill Log

- **Q:** Cache unpacked bundle modules across runs? **A:** No; isolated temporary directories prevent stale cache poisoning and concurrent collision between different bundle versions.
- **Q:** Where should a bundle read its compiled products? **A:** From its own payload, verified by
  the ordinary product-cache reader. _Rationale:_ its executable identity differs from the build
  executable and must not remove another program's cached products. _Rejected:_ sharing the host
  cache directory between distinct bundled executables.
- **Q:** Hardcode project template language constraint? **A:** No; derive it directly from the active Cabal compiler version via `languageConstraint`.
- **Q:** Why scope watched child processes using `bracket`? **A:** Unhandled watcher exits, signals, or rapid crashes could leave orphaned zombie background processes holding TCP ports or file locks. `bracket` guarantees `terminateProcess` and `waitForProcess` run on every restart and exit.
- **Q:** Why debounce with a 100ms settling loop in `pudu watch`? **A:** Editors and build tools frequently write temporary files, touch files, or perform multi-stage saves. Checking that timestamps and file sizes remain unchanged across 100ms prevents spurious mid-save recompilation.
- **Q:** Why track symlink ancestors during watch directory walks? **A:** Recursive directory symlinks can induce infinite loops and stack exhaustion in tree walkers. Canonicalizing paths and maintaining an ancestor `Set` stops circular traversals immediately.

## Window programs (#1341)

`runBundled` asks [[Eval Collection]] for a small allocation area before it does any other work when
[[Pudu Bundle]]'s `showsWindow` finds the window module in the bundle. The request runs a minor
collection, so the smaller area is in force before the modules are materialised or compiled. A bundle
without the module keeps the linked area.

Resolved Grill Log: **Q:** Why before materialising the modules? **A:** Memory a large area has touched
stays with the process, so the request must come before any work that would touch it.

## Products onto named runtimes (#352)

`pudu build --runtime` asks [[Pudu Bundle]] `sharesSources` and carries the checked products when
the runtime shares this compiler's source digest; otherwise it carries none and says the program
will be checked each time it starts. `bundledCache` compares a bundle's products against
`identityText`, not the bare version.

## Building for another host (#355)

`pudu build <file> --target linux-musl-x86_64 | lambda-x86_64` resolves the release's runtime pack
through [[Cli RuntimePack]]. `linux-musl-x86_64` attaches the program to the portable runtime;
`lambda-x86_64` writes `-o` (default `<name>-lambda`) as a directory holding `bootstrap` and the
packaged loader and libraries, each executable. `--target` and `--runtime` together, or an unknown
target, are refused before anything is fetched.

## Native compilation (#486)

`pudu build <file> --native` lowers the checked program through [[Compiler Lower]] and
[[Backend Emit]] and publishes a host executable through [[Backend Toolchain]]; the output
defaults to the program stem and `-o` names it. A program outside the native subset is
refused with `E6001` at the construct, and toolchain failures surface as `E6002`–`E6006`
with the compiler's bounded output. `--native` with `--runtime` or `--target` is refused
before any work: those name a bundled artifact, not a native one. The interpreter remains
the default path: `--native` never changes what `pudu run` does.

### Resolved Grill Log

- **Q:** Why a flag on `build` instead of a new `pudu native` command? **A:** It is a
  build: the same checking, the same refusals, a different artifact. A new command would
  fork the argument surface and the diagnostic path for no gain. _Rejected:_ `pudu native`.
- **Q:** Why default the output to the program stem? **A:** It matches `build`'s existing
  default and makes `pudu build main.pudu --native && ./main` work with no flags, which is
  the loop a developer actually runs. _Rejected:_ requiring `-o` for native builds.

## Derive index contract (#458)

Documentation includes strategy headers from [[Compiler Program]]. Public API output appends only exported strategy entries belonging to each requested root module, encoded by [[Doc Json]]. Ordinary export identity objects remain unchanged; private and dependency strategies are excluded. Failed compilation still emits no API output. [[Derive Index Output Gate]] proves these boundaries.

Resolved Grill Log: metadata never creates a resolver binding or an implicit re-export. The existing large command module receives only the bounded API projection change.


## Solved native type inputs (#491)

Native build constructs LowerTypes from rootCompileResult compileTypes and compileSchemes of the exact root module being lowered. Missing compileTypes is passed as absent facts for a located E6001; no interpreter cache widening or rechecking.

Resolved Grill Log: consume canonical settled checker facts; preserve structural Never, print carrier refusals and existing runtime representations. Rejected: re-inference, display-name ABI selection, offset-only identity or silent fallback.
## Diagnostic source snapshots (#777)

Build one program source index and pass it to snapshot-aware rendering; use the same index for primary lookup. Keep non-source project diagnostics unchanged. The existing large entry point receives only this bounded presentation change.

Resolved Grill Log: source identity admits coordinates; names alone do not. See [[Diagnostic Source Delivery]].

## Native mobile targets (#878)

`pudu build <file> --native --target <name>` builds a static library and
`pudu_program.h` for a mobile target ([[Native Mobile Targets]]); `-o` names
the library, default `lib<stem>.a`. `--target`'s value is resolved after
parsing: with `--native` against [[Backend Native Target]]'s names, without it
against the runtime packs, each listing its own names when unknown. `--native`
with `--runtime` stays refused. The unit is emitted with the embedded entry;
`E6008` refusals from `targetRefusals` stop before any tool runs; toolchain
outcomes render through the same mapping, `ToolchainSdkMissing` as `E6007` and
`ToolchainTargetUnbuilt` as `E6008`. A success names the library, the header and
any library the host must link.

### Resolved Grill Log

- **Q:** Why share `--target` between packs and native targets? **A:** Both
  name where the artifact runs; `--native` already says which kind of artifact.
  _Rejected:_ a second `--platform` flag.

## Live mobile run

`pudu ios run --live [file.pudu]` and `pudu android run --live [file.pudu]` run the program on this machine and show it on the installed application, which draws what the program sends; each save starts the program again. `--live` is refused on Windows, for a device application on iOS, and when given to a build rather than a run. See [[Pudu CLI Live]].

## Simulator application (#916)

`pudu build <file> --native --target ios-simulator-arm64 --app [-o Name.app]` writes a
signed simulator application named after the program (`<Name>.app`, identifier
`org.pudu.<Name>`) through [[Backend Toolchain App]]. `--app` without `--native`, with the
device target, or with no target is refused with a message saying why. `--app` given
twice is refused. The application output path must be vacant. An occupied path is
reported as `E6006` and retains its contents.

## Library exports (#899)

`pudu build --native --target <ios target>` lowers through `lowerLibrary`, so
the root module's exported functions become C functions declared in
`pudu_program.h`.

## Search dispatch

`pudu search` has one argument surface and two meanings. With no words, or only whitespace, it is a
usage error and never reaches the network: the dispatcher refuses the no-argument form before the
package-command branch, and [[Pudu CLI Publish]] refuses an empty or whitespace-only word list again
so no caller can turn a missing query into a topic-only GitHub search. A query followed by existing
source paths selects declaration search; a
query alone selects package search. The explicit search branches precede the generic publish
branch, so adding a command to `publishCommands` cannot silently capture `search` again.

### Resolved Grill Log

- **Q:** Make `pudu search` with no words an empty package search? **A:** No; refuse it before any
  lookup. _Rationale:_ an empty query cannot answer a question and would spend a network request
  reporting nothing. _Rejected:_ relying on GitHub to reject the empty query.

Resolved Grill Log: [[Package end-to-end suite]] covers the no-query and empty-query refusals and
proves that neither makes a request.

## Machine-readable API index (#1084)

`apiPaths` backs `pudu api --json`. It refuses with no output when any compiled program has errors, and otherwise writes the document from `apiIndex` in [[Cli Api]]: schema 2, with each export's documentation shape, stability, `since`, `deprecated` and members. `version`, `module` and `name` keep their schema-1 meaning.

`apiCheckPaths` backs `pudu api check --baseline <index.json> <files>`, routed from `main` next to the plain `api --json` route. It refuses with `no files given` when no path follows the baseline, and with `compilation failed` when any compiled program has errors. Otherwise it reads the baseline file, runs `apiCheck` of [[Cli Api]] against `apiIndex` of the current programs, writes the report to standard output, and exits with a failure status when the flag is set (verdict breaking or since-rewritten). A baseline that is not JSON is reported on standard error with the `pudu api check:` prefix and exits with a failure status. The classification itself is in [[Lifecycle Compat]].

## Structured build output

`pudu build --json` writes exactly one JSON document to standard output for every artifact the
command can produce: a bundle, a bundle attached to `--runtime`, a host runtime-pack build, a
native executable, a static library, and an application. Live progress is suppressed; warnings and
diagnostics go to standard error. A successful document carries `status: "ok"`, a `summary`, the
elapsed seconds, and the ordered pipeline `stages`; artifact-specific fields such as `target` and
`modules` follow. A failed build carries `status: "error"`, a summary, the elapsed seconds, and the
stages reached before the failure, and exits nonzero. The same [[Pudu CLI Progress]] pipeline
renders both shapes, so native and bundle builds cannot drift into different JSON.

A build refused before it began answers too. `--native` with `--runtime`, `--app` without `--native`,
an unknown `--target`, `--runtime` together with `--target`, and an unknown option on
`pudu ios build` or `pudu android build` each write one `status: "error"` document naming the
refusal, with no stages, and exit nonzero. The reason is also on standard error, so the human path
still refuses in words alone: the document belongs to the JSON path, and the terminal belongs to a
person. The flag was accepted, so standard output is being read for a JSON parse, and an empty
stream there is a parse error standing where an outcome should be.

### Resolved Grill Log

- **Q:** Refuse `--json` without `--native`? **A:** No; every build path honors it. _Rationale:_
  the flag is advertised for `pudu build`, and a CI job should not need a different output mode
  for a bundle than for a native executable. _Rejected:_ silently ignoring the flag; a refusal
  that leaves the documented option unusable for the default build.
- **Q:** Emit JSON only on success? **A:** No; a failed build also emits one error document.
  _Rationale:_ a pipeline can parse the outcome without scraping human diagnostics, while the
  diagnostics themselves stay on standard error. _Rejected:_ empty standard output on failure.
- **Q:** Does a refusal before the build began emit JSON? **A:** Yes; one `status: "error"` document
  naming the refusal, with no stages. _Rationale:_ the `--json` flag was accepted, so the caller is
  reading standard output for a JSON parse, and an empty stream is a parse error standing where an
  outcome should be. _Rejected:_ writing nothing on standard output and leaving the caller to
  discover the refusal from the exit status alone.

Resolved Grill Log: [[Build JSON Gate]] covers every artifact, every failure path, and every refusal.
## Desktop native targets (#1190)

`pudu build <file> --native --target <triple>` writes a native executable for a desktop
target ([[Backend Desktop Target]]). The accepted names are the eight canonical triples and their
closed aliases; an unknown name is refused before any tool runs, listing the names. The default
output name gains `.exe` for a Windows target. The compiler chooses the C compiler by
[[Backend Toolchain]]'s candidate rules; `PUDU_CC` is used as given and guarded. Nothing installs a
cross compiler or a system header. Without `--native`, `--target` still names a runtime pack, and
mobile names keep building libraries and applications ([[Native Mobile Targets]]).

### Resolved Grill Log

- **Q:** Why does a Windows executable gain a suffix here but not for other targets? **A:** The
  Windows loader requires the suffix to start the program; the other desktop systems do not.
  The suffix is a platform record field, so no name is compared.
- **Q:** Why no `--cc` flag? **A:** A compiler choice would become part of the build contract.
  `PUDU_CC` already exists as the documented input, and the guard makes a wrong choice fail.

## Options switched off (#1254)

`pudu check`, `pudu lint` and `pudu fmt` read their options through [[Cli Options]], so `-/-name`
switches a long option off and still checks its name and value. `pudu fmt` accepts `--check` and
`--stdout` after a path, and refuses both together. Resolved Grill Log: an option kept on a command
line is validated when it is written, so the error appears then and not when it is switched on.
`pudu fmt` reports a file that cannot be read or decoded, still formats the other files, and exits
with status 1; that file is left as it was. It replaces a file by renaming a finished copy into place
([[Cli Replace]]). Cited as #1259.

## Clean verdicts (#1258)

Resolved Grill Log: `check` asks for a verdict before compiling and prints the same line for a file
that was clean before, so an unchanged file is answered without parsing or checking it. _Rationale:_
the answer is the one the last clean run recorded, and a changed input is a miss. _Rejected:_ a
separate flag to enable replay. See [[Compiler Verdict]]. Files without a verdict are compiled concurrently through [[Cli Judge]], and their results appear in the order of the files.

## Failure call trace (#1336)

`pudu run`, `pudu test` and `pudu explain` print the calls a run-time failure passed through on standard error, after the diagnostic. The text comes from [[Diagnostic Calls]]; a failure with fewer than two calls prints nothing extra. Argument values are not printed. Native programs do not print the trace yet. The run and the test runner also pass the program the place text through `evaluateProgramEntryPlaced`, so a contained failure reports where it happened.

Resolved 2026-12-24, refs #1336: the trace is printed by the command line rather than by the renderer, so the diagnostic text itself is unchanged for every other caller.

## Image start (#1349)

- `pudu` runs start through [[Compiler Image]]: `startProgram` for a program path and `startBundled` for a bundle, instead of compiling directly. `buildProgram` calls `recordBundled` after the compile so a bundle built from the program keeps its image.
- `compileBundledProgram` is no longer imported here; it is called from [[Compiler Image]].
