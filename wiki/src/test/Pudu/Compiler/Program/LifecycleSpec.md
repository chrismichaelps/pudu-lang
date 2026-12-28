---
type: module
path: "@root/test/Pudu/Compiler/Program/LifecycleSpec.hs"
fidelity: Active
tags: [module, test, lifecycle]
aliases: [Program Lifecycle Spec]
---
# Program Lifecycle Spec

## Purpose and interface

Export `testLifecycleDeclarations`, one IO property that checks the lifecycle rules of [[architecture/API-LIFECYCLE]] against eleven fixtures. Each refusal is raised by its own fixture, so a code appears only where its rule is broken.

## Algorithm and invariants

Compile twelve fixtures with the shared complete-program runner [[Program Test Common]] and compare each fixture's exact diagnostic code list:

| Fixture | Expected codes | Refusal |
|---|---|---|
| [[src/test-fixtures/lifecycle/Inherited]] | none | inheritance from module header through declarations to members is accepted |
| [[src/test-fixtures/lifecycle/BadVersion]] | E3107 | a version that is no `MAJOR.MINOR.PATCH` release |
| [[src/test-fixtures/lifecycle/OutOfOrder]] | E3108 ×3 | a deprecation before its `since`, a stabilization before its `since`, and a member `since` before its parent's |
| [[src/test-fixtures/lifecycle/Conflicting]] | E3109 ×4 | `@unstable` with `@stabilized`, a repeated `@since`, `@use_instead` without `@deprecated`, and a stabilized member under an unstable parent |
| [[src/test-fixtures/lifecycle/Private]] | E3110 ×2 | lifecycle on a private function, and a deprecated implementation |
| [[src/test-fixtures/lifecycle/Replacement]] | E3111 ×3 | a replacement naming nothing, naming the declaration itself, or naming an unstable declaration |
| [[src/test-fixtures/lifecycle/ImportedReplacement]] | E3111 | an imported replacement path that the imported module does not export |
| `use/Main.pudu` | W3006, W3005, W3006, W3005 | two unstable and two deprecated uses of imported declarations, in source order, one warning each |
| `accepted/Main.pudu` (with `pudu.toml` accepting `"shapes"`) | none | an unstable use behind an accepted feature is not warned |
| `removed/Main.pudu` (package `removed` at 0.3.0; its `lifecycle.json` ledger lists `Shapes.square` as removed in 0.3.0) | E3114, E3033 | a listed removed name is E3114 with its release and replacement; `Shapes.missing`, which no ledger lists, keeps E3033 |
| `target/Main.pudu` (`pudu.toml` language `">=0.1.2 <0.2.0"`; local `Std.Probe` with `@since("0.1.0")` and `@since("0.1.4")` exports) | E3113 | a `Std` declaration newer than the lower bound of `package.language` is E3113 once; the older one is not judged |
| `required/Main.pudu` (`pudu.toml` with `[api] since = "required"`; one dated export, one export without `@since`, and one undated export of `main`; a private function) | W3007 ×2 | each exported declaration without an effective `since` is W3007 once; the dated export and the private function are not judged |

Each fixture must produce exactly its listed codes, so a missing or extra diagnostic fails the property. The fixtures are compiled from source, so the attribute schemas come from `lifecycleSchemas` in [[Lifecycle Constants]] and need no import of `Std.Lifecycle`.

## Copied marks

The lifecycle declarations check adds `test-fixtures/lifecycle/Copied.pudu`, which must produce no diagnostic codes.

## Grill Log

- **Q:** Why one fixture per code rather than one fixture with every break? **A:** A single file with several breaks would hide a code that a later rule suppresses. One refusal per fixture makes each code's trigger visible in its own file.
- **Q:** Why is the use fixture separate from the lifecycle fixtures? **A:** Use warnings are raised after the module is checked, against imported tables, so they need an importing program. The accepted fixture pairs with it: the same unstable use with and without the feature in `pudu.toml` must produce different results.
- **Q:** Why does the imported replacement have its own fixture? **A:** Local targets are checked against the module's own lifecycle, while an imported target is checked only for being exported. The two paths read different tables, so they need separate fixtures.
- **Q:** Which fixture pins the copied-mark case? **A:** test-fixtures/lifecycle/Copied.pudu, which expects no diagnostic codes.

## Referenced by

[[Program Spec]] · [[Lifecycle Collect]] · [[Lifecycle Ledger]] · [[Lifecycle Constants]] · [[Program Attribute Spec]] · [[Program Test Common]]
 · [[Lifecycle Use]] · [[Lifecycle Settings]]
