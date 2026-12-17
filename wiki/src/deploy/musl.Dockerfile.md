---
type: build
path: "@root/deploy/musl.Dockerfile"
fidelity: Active
tags: [build, runtime, musl, linux]
aliases: [Musl Toolchain Image]
---
# Musl Toolchain Image

Defines the Alpine toolchain used to build Pudu against musl with GHC 9.10.1 and Cabal 3.12.1.0.
It installs the development libraries and ELF patching tool needed to produce both
the ordinary runtime and its Lambda-targeted copy while leaving musl as the only loader dependency.

## Grill Log

- **Q:** Why build the toolchain against the target libc rather than cross-link from glibc? **A:** Alpine is musl, so the build targets the libc the runtime ships with. The image pins the Alpine generation and the GHC and Cabal versions, so the runtime is reproducible and its compatibility is explicit.
- **Q:** Why is the GHC image built here rather than pulled? **A:** No published musl image carries GHC 9.10, which the package needs for base 4.20 or newer. The image is built once and kept.

## Referenced by

[[Musl Runtime Builder]]
