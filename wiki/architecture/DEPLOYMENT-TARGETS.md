---
type: architecture
tags: [deployment, build, bundle, musl, serverless]
aliases: [Deployment Targets]
---
# Deployment Targets

## What a built artefact is

`pudu build` writes one file: a copy of the Pudu runtime with the program's modules appended and a
trailer saying where they start. Running it finds its own modules and runs them. Nothing else has to
be installed.

This is not native code generation, and the distinction decides everything below. The program is
still compiled and interpreted every time it starts. What a bundle removes is the installation, not
the interpretation. So there is no per-architecture code generator to target: where an artefact can
run is decided entirely by **how its runtime was linked**, and by what the runtime needs from the
filesystem once it starts.

## Embedding a native Pudu program on iOS

On an Apple silicon Mac with Xcode selected, build the slice that the host
application links:

```sh
mkdir -p build/ios-simulator build/ios-device
pudu build Main.pudu --native --target ios-simulator-arm64 -o build/ios-simulator/libMain.a
pudu build Main.pudu --native --target ios-arm64 -o build/ios-device/libMain.a
```

Each build places `pudu_program.h` beside the archive. Add the matching
archive and header directory to the host target. Include the header and call
`pudu_program_run(argc, argv)` once from the application's chosen thread.
The call returns the Pudu entry's status. A fatal Pudu diagnostic still
terminates the process. If the build lists `-lz`, link zlib in the host.

The compiler finds the selected iOS SDK through `xcrun`. Set `PUDU_XCRUN`
to override the executable. `E6007` names a missing tool or SDK, and `E6008`
identifies an unsupported runtime part or foreign library path.
[[Native Mobile Targets]] defines the ABI and supported foreign library paths.
Run the [[iOS Simulator Run]] to verify C foreign calls in a simulator
application.

To distribute both slices together, stage each public header in its own
directory so Xcode copies only headers into the XCFramework:

```sh
mkdir -p build/ios-device/headers build/ios-simulator/headers
cp build/ios-device/pudu_program.h build/ios-device/headers/
cp build/ios-simulator/pudu_program.h build/ios-simulator/headers/
xcodebuild -create-xcframework \
  -library build/ios-device/libMain.a -headers build/ios-device/headers \
  -library build/ios-simulator/libMain.a -headers build/ios-simulator/headers \
  -output build/Main.xcframework
```

## Why a runtime built on a current Linux does not run on Lambda

A runtime linked against the glibc of its build host records that host's symbol-version requirements.
AWS Lambda and Alpine do not promise that exact libc contract. The loader can refuse before any Pudu
code runs, so nothing in the program can report it and no diagnostic names the cause.

Linking glibc statically does not fix this and breaks something else: glibc resolves hostnames
through NSS modules it loads at run time, which a static link does not carry, so `Net.connect(host,
port)` fails for every name while an address still works. musl resolves names in the library itself.

So the runtime is linked against musl, built by `scripts/build-musl-runtime.sh`. The script pins its
toolchain image by digest and checks the finished binary does not need glibc, because a link that
quietly fell back produces a file that builds, passes a smoke test on the build machine, and fails on
the platform. CI exercises the Lambda package on Vercel's Amazon Linux 2023 target.

## Why the musl runtime is not fully static

A fully static binary cannot `dlopen`. `cbits/pudu_ffi.c` and `cbits/pudu_sqlite.c` load libraries
that way, so a fully static runtime would silently be one with no `Std.Foreign` and no SQLite driver.

The runtime is therefore dynamically linked against musl and the C libraries used by libffi, zlib,
ncurses, and gmp. A normal Alpine host supplies them. The Lambda package carries the matching loader
and shared objects beside its Pudu function, and the Lambda runtime searches its own directory for
those files. The Lambda ELF names each packaged `/var/task` dependency directly because a platform
may inject host library search paths ahead of the function directory. This preserves dynamic loading
without selecting same-named glibc libraries from the host.

## Building for a platform from a machine that is not it

`pudu build --target linux-musl-x86_64` or `--target lambda-x86_64` needs no toolchain: each release
publishes the musl runtime its CI built, and the compiler fetches the one for its own version and
source digest once, checks every file against the release's SHA-256 manifest, and keeps it. The
Lambda target writes a function directory — `bootstrap`, the musl loader, and its libraries — that a
`provided.al2023` runtime starts as it is. The rest of this section is the manual path, for a
compiler built from a checkout.

`pudu build --runtime <path>` attaches the program to a named runtime instead of to the compiler
doing the building. That is what lets a developer on macOS produce a Linux artefact:

```bash
scripts/build-musl-runtime.sh -o dist/pudu-musl-x86_64
pudu build src/Main.pudu -o dist/server --runtime dist/pudu-musl-x86_64
```

Two things about it are worth knowing.

**The runtime should be built from the same sources as the compiler.** Every executable carries a
digest of the sources it was built from, readable from its bytes without running it. When the named
runtime's digest is the compiler's, the bundle carries the checked products and starts from them;
when it differs, the build says so and the program is checked from source at every start. Build both
from one checkout or one release to get the fast start.

**A runtime that already carries a program is replaced, not appended to.** The trailer is read from
the end of the file, so appending to a built artefact would work and would keep the previous
program's bytes for ever. Building twice would double the file. So a bundle already attached is
removed first, and building onto a bare runtime and onto a freshly built artefact answer the same
bytes.

## Building natively for another desktop system (#1190)

`pudu build <file> --native --target <triple>` builds an executable for one of eight desktop triples
(Linux glibc and musl, macOS and Windows, on arm64 and x86_64). The compiler probes each candidate
with a small C unit that only a compiler building for the triple accepts. A candidate that refuses is
passed over; a `PUDU_CC` that refuses fails the build and is named in the message. When no candidate is
accepted the build refuses and lists what it looked for, so it never falls back to a host compiler that
would build for the host. Nothing installs a cross compiler or a system header: the machine needs the
target's compiler, and for TLS the pkg-config description of the target (the machine's own for its own
architecture). Constants the system bridge provides are settled by the target's own headers, so a program
that uses only them needs no loader.

Limit: the network, process and TLS runtime C uses POSIX headers, so a program that reaches it does not
build for the Windows triples. Constants, text, numbers and files of the C library do build for them.

The names and their rules are in [[ADR-0035-desktop-target-triples]]. The runtime-pack path above remains the
way to produce a Linux artefact from another machine without a cross compiler.

## What a bundle needs where it runs

A bundle writes its modules — the standard library among them — to a temporary directory each time it
starts, and compiles them. Three consequences:

- **A writable temporary directory is required.** A read-only root filesystem stops the program
  before it runs. Cloud Run and Lambda both provide a writable `/tmp`; a hardened Kubernetes pod
  needs an `emptyDir` mounted at it. `scratch` has no `/tmp` and no shell to create one.
- **Certificate authorities are required for `Std.Tls`**, which verifies against the host trust
  store. Without them every HTTPS connection fails to verify, which reads as a broken server.
- **Starting costs reading what was checked, not checking it again.** A bundle carries the checked
  products its build made, and a runtime built from the same sources starts from them. Measured on a
  4-core x86_64 Linux host with an `-O2` runtime: 11 ms for a program importing nothing, 37–45 ms for
  one carrying 22 modules, about 95 ms for the project website's 77-module function. Without the
  products the same 22-module program takes 360 ms, which is what every cross-built bundle paid until
  products were carried onto named runtimes (#352). A daemon pays the start once; a serverless
  function pays it on every cold start, which is why the products matter there most.

That last figure is the argument for the platforms that run a daemon. Cloud Run, Fly.io, Render,
Railway and AWS App Runner all run a compiled daemon directly, and `deploy/Dockerfile` is what they
need. Vercel's serverless model freezes a process between requests, so it pays the start cost
repeatedly and wants a request handler rather than a listener — which is what the next section is.

## Serving a platform that invokes rather than connects

A serverless platform does not connect to a service. It starts a process, hands it one request at a
time, and freezes it in between, so a program written as a listener has nothing to listen to. The
usual answer is a wrapper in the platform's own language — which then holds a second copy of whatever
it took to answer the request, and that copy can disagree with the first.

`Std.Http.Server.Lambda` is the other answer: the program asks the platform for work rather than
waiting to be connected to, over the interface AWS Lambda defines and every platform built on it
speaks. What it serves is an ordinary handler, so a service is written once and `Main.pudu`,
`Function.pudu` and `Render.pudu` all serve the same routes.

The interface is a value — its address and its protocol version are both settable — rather than read
from the environment at each call. That is what lets a program reach one this module did not assume,
and what lets the loop be pointed at a server a fixture starts, which is how it is tested at all.
`fromEnvironment` reads the address a platform announces; a program that also runs as a listener asks
for it and decides, so one build runs in both places.

Vercel's Build Output API names this runtime `provided.al2023` and starts the artefact as `bootstrap`.
`website/scripts/build-vercel.sh` emits that.

## The static half of a web application

Pages that do not depend on a request are files, and [[Std Site]] writes them
([[ADR-0024-building-a-web-application-for-any-host]]). An application names its paths and the
`render` its server already uses; `Site.build` renders them on a worker pool and writes each where
the chosen host serves it — `Static`, `Vercel` (with Build Output routes derived from the layout),
`Netlify`, or `CloudflarePages` — rewriting only files whose bytes changed. The target is read from
the host's build environment, so one program builds correctly on a laptop and in the host's CI.

## What this does not yet do

- **There is no WebAssembly target.** It would mean compiling the evaluator through GHC's
  `wasm32-wasi` backend and shipping an interpreter into the edge runtime, and WASI has no listening
  sockets, so `Std.Http.Server` could not listen there at all. It would not reduce the start cost
  measured above, which is interpretation rather than process creation.

## Referenced by

[[architecture/APPLICATION-DEPLOYMENT]] · [[architecture/DELIVERY]] · [[architecture/WEBSITE]]
