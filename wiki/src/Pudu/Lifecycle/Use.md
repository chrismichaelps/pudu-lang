---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Lifecycle/Use.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.7
depth_status: DEEP
coupling: 0.6
interface_stability: 0.8
tags: [module, lifecycle]
aliases: [Lifecycle Use]
---

# Lifecycle Use

## Purpose

Judge each use of a loaded module's declaration against that declaration's lifecycle. A use is an imported item, a qualified value written `Module.name` (as a name path or as a member of a module name), or a qualified type in a signature, annotation, field or payload. The module returns a [[Lifecycle Constants]] judgement per use. A `Std` or `Ark` declaration whose `since` is newer than the release the manifest targets is fatal (E3113). Otherwise the module returns warnings: W3006 when the declaration is unstable behind a feature the package does not accept, and W3005 when it is deprecated. The checker reports a fatal judgement as an error and any other as a warning, after the module's own lifecycle is collected by [[Lifecycle Collect]].

A separate check, `missingSince`, raises W3007 (missing `since`) for each exported top-level declaration of the module that has no effective `since`, when the manifest sets `[api] since = "required"`. It reads the module's own lifecycle table, so a `since` inherited from the module header counts as present. It is not a use judgement and is not part of `judgeUses`.

## Interface

| Export | Kind | Meaning |
|---|---|---|
| `Loaded` | `type Loaded = Map Text (Map LifecycleKey Lifecycle)` | lifecycle table of every loaded module, keyed by module name |
| `Judgement` | record `{judgementFatal, judgementCode, judgementSpan, judgementMessage, judgementHelp}` | one diagnostic to raise: whether it is an error, its code, location, message and help |
| `judgeUses` | `ModuleName -> LifecycleSettings -> Loaded -> Map LifecycleKey Lifecycle -> [Located Import] -> [Located Declaration] -> [Judgement]` | the judgements the module's uses earn, given the settings its package declares |
| `missingSince` | `LifecycleSettings -> Map LifecycleKey Lifecycle -> [Located Declaration] -> [Judgement]` | one non-fatal W3007 per exported top-level declaration without an effective `since`; empty unless the settings require `since` |

The arguments of `judgeUses`, in order: the module's own name, its manifest settings from [[Lifecycle Settings]], the loaded lifecycle tables, the module's own collected lifecycle, its imports, its declarations.

## Invariants

- One judgement per use. The first match of: unavailable target (E3113, fatal), then unstable and not accepted (W3006), then deprecated (W3005). A use that is unstable but accepted falls through to the deprecation check.
- E3113 applies only when the owner is `Std` or `Ark` (see [[Lifecycle Constants]] `languagePackages`) and the declaration's `since` is greater than `settingsTarget`. A missing target or a missing `since` raises nothing.
- Dependency targets are not judged yet. A use of a third-party package's declaration is never E3113.
- The same-package test compares the first segment of the owning module with the first segment of the home module. `Std`, `Ark` and the packages root each keep their modules under one name, so every module of such a package is exempt from the others.
- Warning messages name the full path `Owner.name`, so an alias in the source does not change the report.
- The use's `within` value is the lifecycle of its enclosing top-level declaration, read from the module's own table. A use inside an import, or inside a declaration without lifecycle, has no exemption.

## Negative Logic (Prohibited Paths)

- Does not collect or validate lifecycle attributes. Malformed or misplaced attributes are E3107 to E3111 in [[Lifecycle Collect]].
- Does not judge uses inside the declaring package. Those are exempt before any table lookup.
- Does not warn about method, field or pattern uses. Those are not in the syntax this pass reads; [[architecture/API-LIFECYCLE]] lists them as pending.
- `missingSince` does not judge `Std` or `Ark` specially and does not read the manifest. It raises W3007 only when the settings it is given require `since`, and it counts only the exported kinds that [[Lifecycle Collect]] names: function, type, constant, trait and macro. Impl blocks, private declarations and members are not judged.
- Does not read manifests itself. The settings are an argument, read once per program by [[Lifecycle Settings]].

## Algorithm

1. Collect the uses. Imported items become uses with an unannotated enclosing lifecycle. Each top-level declaration contributes its expressions from [[Syntax Walk]] that are qualified values, and its written types that are qualified types, with the declaration's own lifecycle as `within`.
2. Resolve each qualified path. The qualifier is the written module name or its alias, taken from the import list. An unknown qualifier is not a use.
3. Judge each use in source order: skip the same package; look up the owner's table and the name; if the owner is a language package and the declaration's `since` is newer than the target, raise E3113; otherwise, if the name is unstable under a feature that is neither accepted nor the enclosing declaration's feature, raise W3006; otherwise, if it is deprecated and the enclosing declaration is not deprecated, raise W3005.
4. The E3113 help names the declaration's `since` and the bound to raise: `raise package.language to ">=X"`, where X is the `since`, or the reader avoids the path.
5. The W3005 help is the deprecation note, followed by `; use X` when the declaration carries `@use_instead`.

## Edge Cases

- A deprecated enclosing declaration silences W3005 for its own uses, but not W3006.
- An unstable enclosing declaration behind the same feature silences W3006 for its own uses. Behind a different feature it does not.
- A deprecated and unstable declaration, used from an unaccepted feature: only W3006 is raised.
- A qualified name whose qualifier is not an import (a local value, or a module never imported) is not judged.
- Constants are judged like functions and types; their lifecycle is keyed by name in the same table.

## Depth

Deep: the module owns the use collection, qualifier resolution, the exemption rules for two codes, and the first-match order that makes one warning per use. It reads the declaration syntax through [[Syntax Walk]] and does not walk the tree itself.

## Grill Log

- **Q:** Why a post-pass over the syntax tree rather than hooks in each checker rule? **A:** One place judges every kind of use. The resolver's reference map records what a name resolved to, but carries no owning module, so a hook in a checker rule would have to rediscover which module each name came from. The post-pass holds the import list, the qualifier map and the loaded tables together, and it runs once after the module is checked.
- **Q:** Why does the same-package exemption use the first module segment? **A:** A package's modules share their first segment: `Std.Text` and `Std.Lists` are one package, `Ark.Engine` and `Ark.Input` another. Comparing full names would warn on every internal use of a package's own deprecated helper. The first segment is the package boundary Pudu already uses for module roots, so no manifest lookup is needed here.
- **Q:** Why is an unavailable Std or Ark declaration an error rather than a warning? **A:** A program that targets a release cannot run against a declaration that release lacks, so the use is a build failure, not advice. E3113 is raised before W3006 and W3005 because it is the only judgement that cannot be accepted away: no feature opt-in makes an absent function present.
- **Q:** Why at most one warning per use? **A:** A use that is both unstable and deprecated has one fix at the use site: accept the feature or move to the replacement. Two warnings on one span would ask for two edits to one line and double-count one finding in the lint output. The unstable warning wins because it is the stronger statement: the declaration is not yet promised to stay, while a deprecated declaration still works and only advises a replacement.

## Referenced by

[[architecture/API-LIFECYCLE]] · [[Type Check]] · [[Lifecycle Collect]] · [[Lifecycle Constants]] · [[Lifecycle Settings]] · [[Syntax Walk]]
