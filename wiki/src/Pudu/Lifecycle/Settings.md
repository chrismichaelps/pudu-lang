---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Settings.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 0.4
interface_stability: 0.9
tags: [module, lifecycle]
aliases: [Lifecycle Settings]
---

# Lifecycle Settings

## Purpose

Read what a package's `pudu.toml` says about lifecycle. Three facts are read: the unstable features the package accepts (`[unstable] features = [...]`), the release the package claims to support, which is the lower bound of `[package] language`, and whether the package requires `@since` on every export (`[api] since = "required"`). [[Lifecycle Use]] judges uses against the first two and raises the missing-`since` warning from the third. This module reads the manifest; it does not judge anything.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `LifecycleSettings` | record `{settingsFeatures :: Set Text, settingsTarget :: Maybe Version, settingsRequireSince :: Bool}` | the features accepted, the release targeted, and whether `@since` is required, for one program |
| `noSettings` | `LifecycleSettings` | no feature accepted, no target, and `@since` not required; no availability check runs and no missing-`since` warning is raised |
| `lifecycleSettings` | `Text -> LifecycleSettings` | the settings read from the text of a manifest |
| `lifecycleSettingsFor` | `FilePath -> IO LifecycleSettings` | the settings of the manifest above a program's root file; `noSettings` when there is none |

## Invariants

- `settingsTarget` is `Nothing` unless `package.language` has a clause that yields a release. A missing or unreadable bound disables the availability check; it never guesses.
- Only the `features` key inside the `[unstable]` table is read. Only the `language` key inside the `[package]` table is read. Only the `since` key inside the `[api]` table is read. The same keys under other tables are ignored.
- `settingsRequireSince` is True only when the `[api]` table has a `since` value whose unquoted text is exactly `required`. Any other value, or no value, leaves it False.
- Only the first `language` value is used. Only the first accepted clause of that value is used.
- Comments are removed from each line before parsing. A `#` inside a quoted name is not a supported input.
- Feature entries are quoted names only. Empty names and unquoted items are dropped.
- The manifest is found by [[Compiler Manifest]]'s `findManifestRoot`, which walks up from the root file's directory. Only the nearest manifest is read.

## Negative Logic (Prohibited Paths)

- Does not parse the rest of TOML. Other sections and keys are read by [[Compiler Manifest]] or not at all.
- Does not read dependency requirements. The `package.language` clause format is read here; dependency requirement clauses have their own format and are not read by this module.
- Does not decide which features are valid. Any quoted name is accepted, so a misspelled feature is simply a feature no unstable declaration names.
- Does not cache across programs. The caller decides how often to call it.

## Algorithm

1. `lifecycleSettingsFor` finds the manifest root above the directory of the root file. No root gives `noSettings`.
2. The root's `pudu.toml` is read as text and passed to `lifecycleSettings`.
3. `lifecycleSettings` collects the values of `features` under `[unstable]`, the first value of `language` under `[package]`, and the value of `since` under `[api]`. Quoted items of `features` become the set. The `since` value sets `settingsRequireSince` when it is `"required"`.
4. The target is the lower bound of the `language` value. The value is split on spaces into clauses. The first clause whose operator is empty, `=`, `==`, `>=` or `>` gives the release. Other operators (`<`, `<=`, `!=`, `^`, `~`) are skipped.
5. A release is one to four dot-separated numerals. Missing minor and patch read as zero. A fourth component is read and dropped, since a release is `MAJOR.MINOR.PATCH`. A clause with a non-numeral, or more than four components, gives no release.

## Edge Cases

- `language = ">=0.1.2 <0.2.0"` targets `0.1.2`. `language = "<0.2"` alone has no lower bound and targets nothing.
- `language = "0.1"` targets `0.1.0`.
- A file with no manifest accepts no unstable feature and targets no release, so a standalone program warns on unstable uses and raises no E3113.
- A `features` key outside `[unstable]` is ignored, so a package cannot accept a feature by writing the key in the wrong table.

## Depth

Medium: a line scanner over two tables and two keys, and a clause reader for the language bound. The manifest lookup is delegated to [[Compiler Manifest]].

## Grill Log

- **Q:** Why is the target the lower bound of `package.language` rather than a separate flag? **A:** The manifest already states the releases the package supports. A flag would be a second statement of the same fact, and the two could disagree. One source of truth means the availability check and the package's declared support cannot drift apart.
- **Q:** Why is the constraint format read here rather than through the dependency requirement reader? **A:** `package.language` has its own clause format: a compiler release range, not a package version requirement. Reading it through the dependency reader would make a compiler range pass as a package requirement. This module reads only the lower bound of the compiler range, which is the one fact the check needs.
- **Q:** Why a line scanner rather than the manifest's full parser? **A:** The lint and package tables are parsed by [[Compiler Manifest]] with its own closed vocabulary. This reader needs two keys in two tables, and a scanner reads them without making the manifest parser aware of lifecycle.

## Referenced by

[[architecture/API-LIFECYCLE]] · [[Compiler Program]] · [[Lifecycle Use]] · [[Type Interface Graph]] · [[Compiler]] · [[Type Check]]

Reads `pudu.toml` through [[Package Project File]].
