---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Package/Solve.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, packages, resolution]
aliases: [Package Solve]
---

# Package Solve

## Purpose and interface

Chooses one version per package. Registry wants carry requirements; every requirement on a package is collected, candidates are the releases satisfying all of them (a yanked release only if locked), ordered with the locked version first and then newest first, and a candidate whose own requirements cannot be met is abandoned for the next. Fixed wants (repositories and directories) arrive already expanded by [[Package Expand]]. A package named by a repository or directory is settled before any release is chosen, so a registry requirement on it is checked against that source's version whichever is written first. Two different repositories or directories for one package remain a conflict. A failure lists each requirement and who asked. `Registry` is the interface to releases and archives; `noRegistry` refuses registry packages.

A failed choice returns to the latest package that took part in the conflict. Packages with no part in it are not retried.

A locked release is asked for first through `registryLocked`. The full release list is requested only when the locked one does not fit. When the locked release does not fit and the list cannot be read, the failure carries both reasons.

A release younger than the minimum release age is chosen only when the lock holds it or the project's own requirement names it exactly. A dependency's requirement never admits one, exact or not, and the message names the exact install that would.

Releases of packages known to be needed are requested side by side, and the answer does not depend on arrival order.

A release that names a dependency by repository or path is not a candidate, and the message says why.

The packages of a workspace arrive as directories, so a requirement on one is checked against the version in the tree.

See [[architecture/PACKAGES]].

## Grill Log

- **Q:** Backtrack chronologically? **A:** No; return to the latest package in the conflict. _Rationale:_ retrying unrelated packages multiplies the search without changing its outcome. _Rejected:_ retrying the most recent choice regardless of cause.

- **Q:** Ask for the full release list first? **A:** No; ask for the locked release through `registryLocked`, and the list only when it does not fit. _Rationale:_ a warm lock must make no listing request. _Rejected:_ listing every package on every solve.

- **Q:** Choose a release published within the minimum release age? **A:** Only when the lock holds it or the project's own requirement names it exactly (`=1.2.3`). _Rationale:_ a poisoned release is usually pulled within hours. _Rejected:_ ignoring age, and refusing exact requests from the project.

- **Q:** Let a dependency's exact requirement admit a release younger than the minimum release age? **A:** No; only the project's own requirement may. _Rationale:_ the age rule protects the project, and the answer depended on reading order. _Rejected:_ letting any requirement admit a younger release.

- **Q:** Allow two versions of one package? **A:** No. _Rationale:_ module and type identity carry no package qualifier. _Rejected:_ nested copies.

Resolved Grill Log: behaviour covered by `test/Pudu/PackageSpec.hs`.

## Referenced by

[[src/Pudu/_MOC]]

[[Package Scale Spec]]
