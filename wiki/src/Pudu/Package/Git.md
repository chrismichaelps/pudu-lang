---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Package/Git.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, packages, git]
aliases: [Package Git]
---

# Package Git

## Purpose and interface

`newGitSession offline progress` opens the state one install shares: the set already fetched, and the threads of a process take turns through one process-wide table keyed by the lock file's path (`repositoryTurns`), then wait on the lock file for other processes. `checkoutGit session url directory revision` answers a locked commit whose checkout is cached without starting git; otherwise it keeps a bare clone per URL under `$PUDU_HOME/cache/git/` (default `~/.pudu`), fetches heads and tags unless offline, already fetched this run, or the pinned commit is already in the clone, resolves the revision to a commit, and checks each commit out once into `cache/trees/<url>/<commit>` through a staging directory renamed into place, taking its tree digest as it is written. Fetches and checkouts are reported as `Package.Progress` events. `git` runs with prompts disabled, so a repository needing credentials fails with its reason.

See [[architecture/PACKAGES]].

`bareRepository session url reuse` answers the cached bare clone. It first asks the remote for its tags, and fetches only when one is new or moved. `reuse` (a locked version is known) or offline skips the request; `gitIn` runs git against a bare clone and `gitWith` runs git with prompts disabled and standard input.

A repository's cached clone and its checkouts are guarded by a lock file beside the clone, so processes sharing the cache wait for each other. Clones and checkouts are made under a temporary name and renamed when complete. A clone whose objects do not check out as complete is replaced. A locked commit not in the cache is fetched alone without history, falling back to the whole repository.

With a directory, only its files are written, in a checkout of their own, and a locked commit is fetched without file contents, which git then asks for as it writes those of the directory. The directory is refused when the commit does not hold it or a component of it is a symbolic link.

Checkouts write the bytes the commit holds, whatever line-ending or filter settings the machine or the package has. Checkouts live in `cache/trees/<url>/<commit>`.

## Grill Log

- **Q:** Lock a tag? **A:** No, the commit it named. _Rationale:_ tags move. _Rejected:_ tag pins.
- **Q:** Fetch a repository whose locked commit is cached? **A:** No. _Rationale:_ a lock and a warm cache must make no network request. _Rejected:_ fetching on every install.
- **Q:** Check out a whole repository for one of its packages? **A:** No. _Rationale:_ the cost of a package would be that of every package beside it. _Rejected:_ one checkout for all.
- **Q:** Guard the cache with a lock file? **A:** Yes, one per clone beside it. _Rationale:_ two installs sharing the cache must not write the same clone or checkout at once, and a partly written directory must never be seen as complete. _Rejected:_ no lock, and a global lock across all repositories.
- **Q:** Fetch a locked commit alone? **A:** Yes, without history, falling back to the whole repository. _Rationale:_ a single commit is the only object the lock needs, and the history of a large repository is most of the transfer. _Rejected:_ always fetching the whole repository.
- **Q:** Write checkout bytes as the machine would convert them? **A:** No; write the bytes the commit holds. _Rationale:_ the tree digest in the lock is over those bytes, so a conversion on one machine would change the digest on another. _Rejected:_ applying line-ending or filter settings.

Resolved 2026-12-24, refs #1311.

- **Q:** Why keep a process-wide table of turns before the lock file? **A:** A process may open a file for writing only once at a time, so two installs in one process failed with "resource busy" when both opened the lock file. _Rationale:_ the threads of one process take turns through an in-process lock per lock file path, and only the turn holder opens the file. _Rejected:_ retrying the open on a timer.

Resolved Grill Log: behaviour covered by `test/Pudu/PackageSpec.hs`.

## Referenced by

[[src/Pudu/_MOC]]
