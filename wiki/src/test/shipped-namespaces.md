---
type: module
path: "@root/test/shipped-namespaces.mjs"
fidelity: Active
subsystem: "[[Tooling]]"
tags: [test, packaging, namespaces, gate]
aliases: [Shipped Namespaces Gate]
---
# Shipped Namespaces Gate

## Purpose and interface

Mirrors `test/shipped-namespaces.mjs`. It asserts that the compiler ships exactly one library namespace, `Std`. The constant `SHIPPED` is `["Std"]`, and every policy below is checked against it.

Usage: `node test/shipped-namespaces.mjs <pudu-executable>`. Without the executable argument it prints the usage line and exits 2. The build job of [[Pudu Continuous Verification]] runs it as the step `Verify the compiler ships only the Std namespace`, and [[Repository Gates]] runs it with the same freshly built optimized executable.

## Algorithm and invariants

1. `packages/pudu/v0.1/lib` holds exactly the directories named in `SHIPPED`. A directory for any other namespace fails the gate by name.
2. The `data-files` globs of `pudu.cabal` install exactly the namespaces in `SHIPPED`, so no other library tree reaches an installed archive ([[pudu-cabal]]).
3. `isStandardModule` in `Pudu/Compiler/Library.hs` admits exactly `Std` ([[Compiler Library]]).
4. `languagePackages` in `Pudu/Lifecycle/Constants.hs` is exactly the set `Std` ([[Lifecycle Constants]]).
5. The planted check. The gate creates a temporary `PUDU_LIB` that links the shipped `Std` and plants `Engine/Math.pudu` beside it. A program that imports `Std.Option` must check cleanly, which proves the setup works. A program that imports `Engine.Math` must be refused. Only a refusal of the planted module proves the policy, since an absent directory alone proves nothing about the compiler.

Invariants: the gate reads the source policy lines and runs the compiler, and it never edits a library file. The temporary library is removed on exit.

## Failure behavior

A directory outside `SHIPPED`, a glob that installs an extra namespace, or a policy line that admits a second root fails the assertion and names the offending entry. If the setup import of `Std.Option` does not check cleanly, the gate fails before the refusal is tested, so a broken setup cannot pass as a refusal. A missing executable argument exits 2 before any file is read.

## Grill Log

- **Q:** Can a directory alone ship a namespace? **A:** No; admitting one is an edit to SHIPPED and the two policy lines, made in review.
- **Q:** Does a planted module prove the refusal? **A:** Yes; the policy refuses it, not merely that no directory exists.

Resolved Grill Log: a directory alone must never ship a namespace; admitting one is an edit to `SHIPPED` and the two policy lines, made in review. The planted module proves the policy refuses it, not merely that no directory exists.

## Referenced by

[[Repository Gates]] · [[Pudu Continuous Verification]] · [[pudu-cabal]] · [[Compiler Library]] · [[Lifecycle Constants]] · [[decisions/ADR-0033-ark-on-its-own-branch]]
