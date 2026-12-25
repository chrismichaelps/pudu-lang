---
type: module
path: "@root/test/Pudu/Compiler/Program/ReuseSpec.hs"
fidelity: Active
tags: [module, test, cache, reuse]
aliases: [Program Reuse Spec]
---

# Program Reuse Spec

## Purpose and interface

Export `reuseProperties :: [(String, IO Property)]`, four properties about which stored checks a
different program reuses. Each property compiles a sequence of project versions through one product
cache in a temporary directory. For each version it records how many entries were stored, the
diagnostic codes of the cached compile, and the codes of an uncached compile. A cached compile must
report exactly what an uncached compile reports.

## Cases

| Case | Versions | Expected stored counts |
| --- | --- | --- |
| a different program reuses the checks of the modules it shares | three programs sharing `Shape` and `Area` | 6, 2, 2 |
| a module that names what another mentions is seen by its check | two programs; the second introduces a variant `Area` spells | 6, 4 |
| an edited module is checked again only where it is seen | a base project, a version that adds an export, a version whose export breaks an importer | 8, 4 for the first two; the third reports a diagnostic |
| changed lifecycle settings check a program again | a manifest, then the same manifest with a required API setting | no diagnostic, then `W3007` |

- In the second case `Area` is checked again, and so is `Shape`, which spells the same variant.
- In the third case a version that adds an export reports nothing, and a version whose export changes
  a payload the importer uses reports a diagnostic.

## Algorithm and invariants

- Each property writes its files into a temporary project, opens the cache in a sibling directory,
  and counts the entries before and after each compile.
- The property holds only when every version's cached diagnostics equal its fresh diagnostics. A stored
  count is an additional check, not a substitute for it.

## Negative logic and edge cases

- No test reads a stored product directly. The count is the number of entries a directory holds.
- The properties do not run the compiled program, only its check.

## Linkage

- **Requires:** [[Compiler Cache]] (opening a cache at a directory), [[Compiler Program]] (cached and
  uncached compiles), [[Diagnostic Model]] (diagnostic codes).
- **Consumed by:** the property runner of [[Test Suite Map]].

## Grill Log

- **Q (2026-12-24):** Compare each cached result with an uncached compile, or only count reuse? **A:**
  Both. A reuse that changes what a program reports is a defect even when it saves work. _Rejected:_
  counting alone, which would pass a stale check.
- **Q (2026-12-24):** Use a fixed count of stored entries or a relation between versions? **A:** The
  counts are exact for these fixtures, since each module's parse and check are one entry each. A
  change to the number of entries a fixture stores is then visible at once. _Rejected:_ a bound, which
  would allow a regression in reuse to pass.

## Referenced by

[[Test Suite Map]] · [[Compiler Cache]] · [[Compiler Reach]]
