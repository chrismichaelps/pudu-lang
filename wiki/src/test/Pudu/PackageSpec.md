---
type: module
path: "@root/test/Pudu/PackageSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, package]
aliases: [Package Spec]
---

# Package Spec

## Purpose and interface

Tests for dependency handling: versions, requirements, package identity, the lock file, manifest edits,
tree digests, the solver, git-based installation, resolution, and the credential store. Each group checks a
fixed set of inputs against exact outputs. The spec checks that:

- versions order and render as released, and a pre-release sorts before its release
- a release's API reference matches the catalogue shape, lists only exported declarations once each, and
  refuses a document without its list
- requirements accept and refuse versions as their operators state, with caret, tilde, equality, comparison,
  and wildcard forms, and pre-releases only when named
- package names and install arguments are read or refused, and the standard-library root is refused
- a lock file reads back what it wrote, sorted by name, and names the line it cannot read
- a manifest edit changes one dependency line and leaves the rest of the file as it was
- a tree digest follows content and ignores version-control directories
- the solver prefers a locked version that still fits, the newest otherwise, and backtracks past an
  incompatible release; a conflict names each requirement that cannot be met
- a release naming a dependency by repository or path carries a `releaseProblem` and is not chosen, and
  a git checkout is read from `cache/trees/`
- a git package installs, is locked with its commit and digest, is restored when edited, and reinstalls
  unchanged; an installed package joins resolution but never supplies the standard library
- two packages may not own one module root, and a package shipping standard modules is refused
- a locked install refuses a lock that would change; a cached checkout installs without running git
- a failed install changes neither the lock nor the dependency directory
- the credential store keeps a token private to its owner

Exports `packageProperties`.

## Grill Log

- **Q:** Why does the solver prefer the locked version before the newest? **A:** A lock records a set that
  has already been checked, so keeping a locked version that still satisfies the manifest keeps installs
  repeatable. The newest is taken only when nothing is locked or an update is asked for.
- **Q:** Why is a plain HTTP registry address accepted only for this machine? **A:** A token sent over a
  network without transport encryption could be read by anyone on the path, so the reader accepts plain
  HTTP only to a loopback address and requires HTTPS elsewhere.

## Referenced by

[[00-INDEX]]
