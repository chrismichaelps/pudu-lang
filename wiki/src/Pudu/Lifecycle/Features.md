---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Features.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.4
depth_status: MEDIUM
coupling: 0.4
interface_stability: 0.9
tags: [module, lifecycle]
aliases: [Lifecycle Features]
---

# Lifecycle Features

## Purpose

Read the unstable features a package accepts. A package names them in the `[unstable]` table of its `pudu.toml` as `features = ["a", ...]`. A use of a declaration that is unstable behind a feature outside that set is warned by [[Lifecycle Use]] as W3006. This module only reads the manifest; it does not judge anything.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `acceptedFeaturesFor` | `FilePath -> IO (Set Text)` | the features accepted by the manifest above a program's root file; empty when there is none |
| `acceptedFeatures` | `Text -> Set Text` | the quoted names listed in `features` under `[unstable]` in the text of a manifest |

## Invariants

- Only the `features` key inside the `[unstable]` table is read. The same key under any other table is ignored.
- Comments are removed from each line before parsing; a `#` inside a quoted name is not a supported input.
- Entries are quoted names only. Empty names and unquoted items are dropped.
- The manifest is found by [[Compiler Manifest]]'s `findManifestRoot`, which walks up from the root file's directory. Only the nearest manifest is read.

## Negative Logic (Prohibited Paths)

- Does not parse the rest of TOML. Other manifest sections and keys are not interpreted here; the lint table and package fields are read elsewhere.
- Does not decide which features are valid. Any quoted name is accepted, so a misspelled feature is simply a feature no unstable declaration names.
- Does not cache across programs. The caller decides how often to call it.

## Algorithm

1. `acceptedFeaturesFor` finds the manifest root above the directory of the root file. No root gives the empty set.
2. The root's `pudu.toml` is read as text and passed to `acceptedFeatures`.
3. `acceptedFeatures` walks the lines with the current table name. A table heading sets the name. Inside `[unstable]`, a `features` line's value is split on commas and each quoted item is kept.

## Edge Cases

- A `features` key outside `[unstable]` is ignored, so a package cannot accept a feature by writing the key in the wrong table.
- A bracket-only or empty list gives the empty set.
- A file with no manifest accepts no unstable feature, so a standalone program warns on every use of unstable declarations from other packages.

## Depth

Medium: a line scanner over one table and one key, with the manifest lookup delegated to [[Compiler Manifest]]. It is kept separate from the manifest module so the lifecycle reader does not grow the manifest's table vocabulary.

## Grill Log

- **Q:** Why are features read once per program compile, in [[Compiler Program]], rather than re-read per module? **A:** Every module in one program sits under the same root, so the manifest above the root is the manifest for all of them. Reading it per module would repeat the same file IO for each import and would allow two modules of one program to see different accepted sets if the file changed mid-compile. The set is read once, then carried in `CompileContext` (as `contextFeatures`) and `ImportTypes` (as `importedFeatures`), so the checker only receives it as data.
- **Q:** Why a line scanner rather than the manifest's full parser? **A:** The lint and package tables are parsed by [[Compiler Manifest]] with its own closed vocabulary. This reader needs one key in one table, and a scanner reads it without making the manifest parser aware of lifecycle.

## Referenced by

[[architecture/API-LIFECYCLE]] · [[Compiler Program]] · [[Lifecycle Use]] · [[Type Interface Graph]] · [[Compiler]]
