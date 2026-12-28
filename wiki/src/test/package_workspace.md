---
type: script
path: "@root/test/package_workspace.py"
fidelity: Active
tags: [packages, workspace, e2e]
aliases: [Package Workspace Suite]
---
# Package Workspace Suite

`checks` is called by [[Package end-to-end suite]] with its git repositories and stand-in GitHub. It drives one repository of several packages: the shared lock and `deps/`, neighbours used in place, an import only a neighbour declares, a requirement a neighbour does not meet, tests at the top and with `--since`, releases under each package's tag and their order, installs of those releases, a restore from the lock alone, releases made before the packages moved, git dependencies on a directory and their refusals, and path dependencies inside and outside a repository.

## Grill Log

Resolved Grill Log: apart from `package-registry.py` so each stays readable; one command runs both.

## Referenced by

[[Package end-to-end suite]] · [[Package Workspace]]
