---
type: module
path: "@root/scripts/lifecycle-backfill.py"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
tags: [module, script, lifecycle, release]
aliases: [Lifecycle Backfill Script]
---

# Lifecycle Backfill Script

## Purpose and interface

Write `@since("MAJOR.MINOR.PATCH")` on every exported top-level declaration of the `Std` and `Ark` libraries under `packages/pudu/v0.1/lib`. The script is the one-time source of the dates that [[architecture/API-LIFECYCLE]] phase 8 requires, and it stays available for later audits. It reads the release tags `v0.1.0`, `v0.1.1`, `v0.1.2` and `v0.1.3`, and it writes only the files under `lib/Std/` and `lib/Ark/`.

Usage: `scripts/lifecycle-backfill.py NEXT_RELEASE [--check]`. `NEXT_RELEASE` is a `MAJOR.MINOR.PATCH` version and is required. Without `--check` the script rewrites each file that needs an attribute and prints its path. With `--check` it writes nothing, prints each file that would change, and exits 1 when any file would change. Its last line reports the number of changed files and the number of `(module, name)` pairs found in the tags.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `EXPORT` | pattern | an `export` line at column zero that declares a `fn`, `type`, `const`, `trait` or `macro`, with optional `async`, `unsafe` or `unsafe(...)` modifiers; group 1 is the name |
| `SINCE` | pattern | a line that begins with `@since(` at column zero |
| `first_releases()` | `-> dict[(module, name), version]` | the first tag, in tag order, whose library exports each `(module, name)` pair |
| `backfill(path, seen, next_release)` | `-> bool` | writes the attributes one file needs; returns whether the file changed |
| `main()` | `-> int` | argument check, the two modes, and the exit status |

## Algorithm

1. Validate `NEXT_RELEASE` against `\d+\.\d+\.\d+`. A missing or malformed argument prints the usage line and exits 2.
2. `first_releases()` walks the tags in order `v0.1.0`, `v0.1.1`, `v0.1.2`, `v0.1.3`. For each tag it lists the `.pudu` files under `packages/pudu/v0.1/lib` with `git ls-tree`, keeps those under `Std/` or `Ark/`, reads each one with `git show <tag>:<path>`, and records every exported name with `setdefault`. The first tag to export a pair wins.
3. For each `.pudu` file under `lib/Std/` and `lib/Ark/` (sorted), `backfill` finds the `module` line and the export declarations.
4. A name with no entry in `first_releases()` takes `NEXT_RELEASE`.
5. The module header takes the earliest version among the file's exports, unless the header already carries `@since`. The header line is inserted above the `module` line and above any attributes already written there.
6. A declaration whose version is later than the header value receives its own `@since` above its attribute block. A declaration that already has a `@since` in its attribute block is skipped. A declaration with the header's version (or an earlier one) receives nothing and inherits the header value.
7. Inserts are applied from the bottom of the file upward, so line indexes stay valid. Files with no change are not rewritten.

## Invariants

- An existing `@since` is never changed. The header rule reads the existing header value when one is present, and the declaration rule skips any declaration whose attribute block already has `@since`.
- The module header value is the minimum version among the file's exports, so every declaration without its own `@since` inherits a value no later than its own release.
- Only `Std/` and `Ark/` files are read or written. Other packages under `lib/` are outside the walk.
- The tag sources are the input. The working tree is never consulted for a version, so an export added after `v0.1.3` cannot receive a tag version by accident.
- `--check` restores each file's original text after the trial, so it never leaves a partial write.

## Negative Logic (Prohibited Paths)

- Does not read compiled binaries or the output of `pudu api` at old tags. The script does not build or run any old compiler.
- Does not remove or rewrite `@deprecated`, `@unstable`, `@stabilized` or `@use_instead`.
- Does not guess a version for a name that no tag exports. Such a name takes `NEXT_RELEASE`, and the script never reads a version from a comment or a changelog.
- Does not run `git` write operations. Every `git` call is a read (`ls-tree`, `show`).

## Release decision

The next release is named `0.1.4`. This records owner decision 1 in [[architecture/API-LIFECYCLE]] section G, using its recommended answer: the next tag is a patch, so the name is `0.1.4` and not `0.2.0`. Every export absent from `v0.1.3` is dated `0.1.4` by this script when it runs with `NEXT_RELEASE` set to `0.1.4`. The decision is final because history cannot be changed after the attributes are published.

## Edge Cases

- A module with no `module` line is skipped. A file with no export declaration is skipped.
- A module whose exports all come from `v0.1.0` receives the header `@since("0.1.0")` and no per-declaration attributes.
- A module with a header `@since` already present keeps that value. Declarations later than that value still receive their own attribute.
- A name exported by two different modules is tracked per `(module, name)` pair, so a rename in one module does not date the other.
- Foreign declarations and members (fields, variants, trait members) are not written. Only top-level exports carry `@since` through this script.

## Depth

Medium: one tag walk over `git`, one per-file attribute planner, and an insert pass. The script depends on the column-zero `export` form that the Pudu sources follow, so it reads text with a regular expression and not through the compiler.

## Grill Log

- **Q:** Why read the tag sources rather than each tag's binary? **A:** An export is declared with `export <kind> Name` at column zero in the library source, so the source names the same set of declarations the binary would report. Reading the sources needs no old toolchains. A tag's binary would need the matching compiler built and run for each of four tags, and a build failure at any tag would block the whole backfill. The sources are read as bytes from git, so the walk needs only the repository.
- **Q:** Why a module header value plus per-declaration overrides rather than an attribute on every declaration? **A:** The smallest diff. Most of a module's exports share the module's first release, so one header line covers them, and the inheritance rule ([[Lifecycle Collect]]) carries that value to every declaration without its own attribute. Writing an attribute on every declaration would add one line to each of about 5859 exports where only the later ones differ from the header. The overrides are written only where a declaration's release is later than the header's, so each override states a fact the header does not.
- **Q:** Why is the next release `0.1.4`? **A:** Owner decision 1 in [[architecture/API-LIFECYCLE]] section G. The next tag after `v0.1.3` is a patch, so the recommended name is `0.1.4`. It is recorded here before the backfill runs, because the value cannot change once it is in the history.

## Referenced by

[[architecture/API-LIFECYCLE]] · [[Repository Gates]] · [[test/api-since]] · [[Lifecycle Settings]] · [[Lifecycle Use]]
