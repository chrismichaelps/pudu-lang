---
type: decision
status: PROPOSED
date: 2026-12-01
tracking: "#1084"
tags: [decision, api, lifecycle, versioning, packages, tooling]
aliases: [API Lifecycle Decision, ADR-0032, ADR-0032-api-lifecycle]
---

# ADR-0032 — API lifecycle: declared attributes, target versions and a removal ledger

## Context

The public API of Pudu evolves, and nothing in source says how. No lifecycle marker exists: no `since`, no stability state, no deprecation, no replacement. A sweep of `lib/` finds no marker used as one.

The only stored lifecycle data is `api-lifecycle.json`. It is schema 1, lists only standard library removals, is read only by a Python script in CI, and is empty. The compiler does not read it, and a program cannot ask which release introduced a name.

Ark cannot declare a stable surface until this exists. Its architecture page says that stable designation "requires extending the current Std-only API lifecycle policy to Ark" ([[API-LIFECYCLE]], `wiki/architecture/ARK.md:13`).

The design in [[API-LIFECYCLE]] is the detailed record. This ADR records the decisions that shape it.

## Decision

1. **Lifecycle uses Pudu's declared attributes.** `@since("0.1.4")`, `@unstable("mobile")`, `@stabilized("0.2.0")`, `@deprecated("0.2.0", "note")` and `@use_instead("Std.Path.joinAll")` are ordinary `export attribute` declarations in a new `Std.Lifecycle` module. Misuse fails under the existing attribute diagnostics E3104, E3105 and E3106.
2. **Stable is the default.** An exported declaration without `@unstable` is stable. No `@stable` attribute exists, so "stable and unstable at once" cannot be written. The one remaining conflict, `@unstable` with `@stabilized`, is a single rule.
3. **Optional parts are separate attributes.** Pudu attributes take a fixed number of positional literals, so the replacement path in `@deprecated` is a separate `@use_instead`, and a stabilization version is a separate `@stabilized`.
4. **`since` is the owning package's version.** For `Std` and `Ark` it is the compiler version. For every other package it is the `[package] version`. The same rules apply to every package, including third-party packages.
5. **The target version is the lower bound of `package.language`.** For a dependency it is the lower bound of its requirement. No new `--target-version` flag is added. Without a bound, no availability check runs.
6. **Unstable and deprecated use are warnings.** W3006 fires for unstable use unless the manifest opts in with `[unstable] features`. W3005 fires for deprecated use. Both use the existing allow-lists and `pudu lint`, which already fails on warnings. No `--deny` flag is added.
7. **Removed APIs live in a data ledger.** `api-lifecycle.json` becomes schema 2, moves to `lib/lifecycle.json`, and ships with the compiler. The compiler reads it only on the failure path for an unresolved name. Removed names give E3114 with the replacement.
8. **Metadata export and compatibility check extend the existing command.** `pudu api --json` emits schema 2 with signatures, stability and members. `pudu api check --baseline <file>` classifies each change as breaking, minor or patch, and it is the source of truth for the removal window.
9. **Lifecycle is collected in formation and stored sparsely in interfaces.** Use sites are designed to pay one map lookup against modules with a non-empty active table. The performance claim is a requirement: phases 2 to 4 record `pudu check` timings at -O2 before and after the change.
10. **Backfill comes from the release tags.** Each export's `since` is the first tag whose own `pudu api --json` lists it. Everything added since v0.1.3 is `@since("0.1.4")`, or the next release name chosen by the owner. `Std.Mobile.*` and `Ark.*` start `@unstable` at module level.

## Consequences

### Positive

- Misspelled lifecycle names are caught with a suggestion (E3104), with no new mechanism.
- A release cannot silently rewrite availability: `since` is history, and `pudu api check` refuses to change it.
- Users get a precise diagnostic for a removed API instead of a generic unresolved-name error.
- Ark and third-party packages get the same lifecycle rules as the standard library.
- Availability is checked against the version a program already declares it supports, so there is one source of truth.
- The removal ledger costs nothing on a successful build, because it is read only on failure.
- Unstable APIs can ship under a named feature without a stability promise.

### Negative

- Attributes become admissible on functions, consts, traits, trait members, impls and module headers. The parser restriction at `src/Pudu/Frontend/Parser/Declaration.hs:144-159` moves into the checker and becomes target-aware. This widens the attribute grammar and must be covered by regression fixtures for every existing attribute.
- Stored module interfaces change shape. The interface cache key must cover the compiler digest, or its format tag must be bumped, so that stale interfaces are never read.
- The backfill is a large mechanical diff across about 5,800 export lines in `lib/`, including 563 in `Ark/` and 428 in `Std/Mobile/`. It is reviewed one module group per commit.
- Attribute parameters are literal kinds only, so the closed set of stability and feature names is held by convention until #1085 gives declared sum types as attribute parameters.
- Existing packages that adopt `[api] since = "required"` must backfill their exports before W3007 is clean.
- A new class of "encoding-visible" change (field or variant reorder, derive-attribute edits) must be classified and acknowledged, which adds a rule that package authors must learn.

## Alternatives considered

1. **A separate, non-attribute annotation syntax** (a dedicated lifecycle block or comment-form annotations). Rejected. It would be a second attribute mechanism that bypasses the declared-attribute checks (E3104 to E3106), adds parser surface, and gives a second place where lifecycle is written.
2. **A `@stable` attribute plus a conflict rule** for stable with unstable. Rejected. It makes the invalid state writable and needs a validation rule to reject it. Making stable the default makes the invalid state impossible to write.
3. **A CLI target-version flag** such as `--target-version 0.1.2`. Rejected. The manifest already states which versions the code claims to support. A flag would be a second source of truth that can disagree with the manifest, and availability checking enforces the claim the manifest already makes.
4. **Tombstone declarations for removed APIs** that keep a stub with a removal attribute. Rejected. A tombstone is dead source that a reader must skip, and the project's no-dead-code rule forbids it. The ledger is data and is read only when a name fails to resolve.
5. **Standard library only versioning**, keeping `api-lifecycle.json` Std-only. Rejected. Ark is waiting on the policy to cover it, and third-party packages need the same guarantees. Limiting the policy to Std would leave two lifecycle systems that drift apart.
