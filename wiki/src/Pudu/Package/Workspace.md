---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Package/Workspace.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, packages, workspace]
aliases: [Package Workspace]
---

# Package Workspace

## Purpose and interface

The packages of one repository, as the `[workspace]` table of its top manifest lists them.

- `enclosingWorkspace root manifest` answers the project's own workspace, or the nearest one within six directories above whose table lists it.
- `workspacePackagesOf` reads every package, the top one first when it has a name. It refuses an entry that is not a directory inside, a package without a name or whose directory is not called after it, a workspace inside another, a name used twice, and names from two repositories.
- `packageNamed` finds one package by name, reading only the manifests at the places it can be. `memberDirectories` is those places, and is also asked about the manifest at a release's commit by [[Package GitHubIndex]].
- `holdsDirectory` says whether a table lists a directory.
- `dependentsOf` answers the packages that hold a set of files and every package that depends on one of them. A file in no package, the top manifest and the lock count for all.

See [[architecture/PACKAGES]].

## Grill Log

- **Q:** Allow `*` anywhere in an entry? **A:** Only as the last segment. _Rationale:_ a package's directory must follow from its name without listing the repository. _Rejected:_ general patterns.
- **Q:** Does a manifest above always make a workspace? **A:** Only when its table lists the directory. _Rationale:_ a project unpacked inside another's tree is its own. _Rejected:_ joining any project found above.
- **Q:** Take a neighbour that does not fit the requirement from GitHub? **A:** No; the install fails. _Rationale:_ the code in the tree would silently not be the code that runs. _Rejected:_ falling back.

Resolved Grill Log: behaviour covered by `test/Pudu/Package/WorkspaceSpec.hs` and `test/package_workspace.py`.

## Referenced by

[[Package Install]] · [[Compiler Manifest]] · [[Package GitHubIndex]] · [[Pudu CLI Publish]] · [[Pudu CLI Workspace Tests]]

Reads its manifest through [[Package Project File]].
