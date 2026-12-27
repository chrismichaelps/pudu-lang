---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/WorkspaceTests.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, packages, testing]
aliases: [Pudu CLI Workspace Tests]
---

# Pudu CLI Workspace Tests

## Purpose and interface

`testDirectories since` answers the directories a `pudu test` without paths covers. At the top of a workspace they are its own and each package's; elsewhere, the current one. With a revision they are, from anywhere in the workspace, the packages that hold a file changed since the branch left it, and those that depend on one ([[Package Workspace]]). Changes not committed and files git does not know count. A revision that starts with `-` is refused.

Each directory's tests run from it, so a test that opens a file finds it as it does when run there.

## Grill Log

- **Q:** Compare with the revision itself? **A:** With where the branch left it. _Rationale:_ work that landed on the other branch since is not this branch's change. _Rejected:_ the plain difference.
- **Q:** Leave out a file that no package holds? **A:** No; it counts for all. _Rationale:_ nothing says which package reads it. _Rejected:_ passing over it.

Resolved Grill Log: behaviour covered by `test/package_workspace.py`.

## Referenced by

[[Pudu CLI Test Run]] · [[Package Workspace]]
