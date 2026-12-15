---
type: build
path: "@root/scripts/build-musl-runtime.sh"
fidelity: Active
tags: [build, runtime, musl, linux]
aliases: [Musl Runtime Builder]
---
# Musl Runtime Builder

Builds an x86-64 Pudu runtime in the pinned Alpine toolchain image, preserves Cabal state in the
repository build area, and verifies that the resulting executable does not depend on glibc. It also
writes a Lambda copy with `/var/task/ld-musl-x86_64.so.1` as its interpreter and copies that loader.
It copies the musl-built shared libraries named by runtime dependency inspection and
binds only the Lambda copy to their `/var/task` paths.

The runtime deliberately keeps musl's loader and named C dependencies dynamic so Pudu's
foreign-library and SQLite loading remain available. Lambda packaging carries the dependencies that
the runtime itself reports.

## Grill Log

- **Q:** Why does the build reject a runtime that names glibc? **A:** The point of the build is a runtime that runs on any Linux, and a glibc dependency reintroduces the version requirement that musl removes. The script inspects the built ELF inside the container and fails when it names glibc.
- **Q:** Why state the emulation cost before a local build? **A:** On a host that is not x86_64 the container is emulated, and a GHC build under emulation takes hours. The script warns before it starts, so the build does not look hung.
- **Q:** Why not describe the runtime as statically linked? **A:** A fully static binary cannot dlopen, so the foreign interface and the SQLite driver would silently be absent. The produced ELF records dynamic dependencies, and the page says so.

## Referenced by

[[Musl Toolchain Image]]
