---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Package/Expand.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, packages, resolution]
aliases: [Package Expand]
---

# Package Expand

## Purpose and interface

`expandDependencies` turns a manifest's dependencies into what the solver is asked for. Registry dependencies stay requirements. Repository and path dependencies are read before solving, one round at a time: all sources of a round are fetched side by side, each source is read once however many packages name it, and what they depend on forms the next round. A directory is identified by its canonical path, so `../a/../c` and `../b/../c` are one package. A path dependency of a package from a repository is that directory of the repository at the same revision, and is refused when it leaves it. The packages of a workspace are given by directory, so a path to one is that package under its own name. A cycle among repository or path dependencies is an error naming its members. Errors carry the chain of packages that led to them.

See [[architecture/PACKAGES]].

## Grill Log

- **Q:** Read each source once per dependent? **A:** No, once per run. _Rationale:_ shared dependencies would otherwise multiply the work and the network requests. _Rejected:_ reading per dependent.

- **Q:** Compare directory paths as written? **A:** No, compare canonical paths. _Rationale:_ one directory has many spellings, and two spellings must not become two packages. _Rejected:_ comparing text.

- **Q:** Accept a cycle among repository or path dependencies? **A:** No; the error names its members. _Rationale:_ a cycle has no order in which its members can be read, and a silent cut hides which edge is wrong. _Rejected:_ stopping at the first revisit.

Resolved Grill Log: behaviour covered by `test/Pudu/PackageSpec.hs`.

## Referenced by

[[src/Pudu/_MOC]] · [[Package Install]]

Reads its manifest through [[Package Project File]].
