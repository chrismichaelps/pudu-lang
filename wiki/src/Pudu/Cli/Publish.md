---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Publish.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, cli, packages, github]
aliases: [Pudu CLI Publish]
---

# Pudu CLI Publish

## Purpose and interface

`pudu login [--token T] [--private]` stores a GitHub token, verified with `GET /user`: from `--token`, from GitHub's OAuth device flow when `PUDU_GITHUB_CLIENT_ID` names an application (`public_repo`, or `repo` with `--private`), or from `gh auth token`. `logout` forgets it; `whoami` names the account. `release <version> [--notes FILE]` requires the manifest version and a clean working tree, refuses each dependency named by repository URL or by path (a release may depend only on `@owner/repo` packages), warns about every module it would ship outside the package's root (`outsideRoot`: among the modules of the source directory, neither `<Root>.pudu` nor under `<Root>/`, and not the executable entry `Main.pudu`; the root is the manifest's `root` or `defaultRoot`), runs `pudu check` and `pudu test`, creates the annotated tag `v<version>`, or `<package>/v<version>` for a package of a workspace, (reusing one on this commit, refusing one on another), and pushes it to `origin`; with a token it then creates the GitHub release (an existing one is left alone) and adds the `pudu-package` topic (`packageTopic`), reporting either failure without undoing the tag. `search [words]` lists repositories from GitHub search with the topic; an empty or whitespace-only
word list is refused before any request, so a missing query cannot become a topic-only GitHub search. `githubApi` is `PUDU_GITHUB_API` or `https://api.github.com`; `formBody` encodes form fields.

See [[architecture/PACKAGES]] · [[Package GitHubIndex]].

The modules a release checks are those of `sourceDirectoryIn` ([[Compiler Manifest]]), so every spelling of `source` selects the same files. A release in which that directory holds no module is refused before anything is tagged. `checkPlace` refuses a package in a directory that the `[workspace]` of the top manifest does not list under its name, and `checkSiblings` one that needs a package of its workspace with no fitting release among the tags on `origin`.

## Grill Log

- **Q:** Why refuse a package in a directory the top manifest does not list? **A:** An install finds a package's directory through that manifest at the tag, so the tag would name a package nobody can install. _Rejected:_ a warning, since a pushed tag is already the release.
- **Q:** Release the packages a release needs along with it? **A:** No; name the first one missing. _Rationale:_ a release is a decision about one package's version. _Rejected:_ releasing several from one command.

- **Q:** Publish to a registry? **A:** No; the tag is the release and the topic lists it. _Rationale:_ GitHub is the index.
- **Q:** Require a login to release? **A:** No; only to announce. _Rationale:_ pushing a tag needs git credentials alone; the release and topic are conveniences for readers.
- **Q:** What does a release do with a module outside the package's root? **A:** Names each one on stderr and publishes anyway. _Rationale:_ [[architecture/PACKAGES]] allows such a module and requires the report at publish time; a program with a module of the same name shadows it, which the publisher can only fix before releasing. `Main.pudu` beside the root is an executable entry nothing imports, so it is not reported. _Rejected:_ refusing the release, a change of the architecture's semantics left to Language Architect review (#304); a check in `pudu check`, which runs on every edit and cannot know the tree is about to be published.
- **Q:** Where does a token come from without an OAuth application? **A:** The GitHub CLI's, when it is signed in. _Rationale:_ one sign-in for both tools. _Rejected:_ asking for a password.
- **Q:** Search GitHub when no words are given, or only whitespace? **A:** No; refuse with `no query given` before any request. _Rationale:_ an empty query has no answer and the CLI already owns the usage error, so the publish module must not make one reachable. _Rejected:_ a topic-only query that lists every package.

Resolved Grill Log: behaviour covered by `test/package-registry.py`.

After creating the GitHub release, `announce` attaches the package's API reference as `pudu-api.json`
through [[Cli ReleaseCatalogue]], at the upload address the release names (or, when the release
already exists, the address read from it by tag). A failure is reported and not fatal, like the
release and topic steps (#369).

## Referenced by

[[Handoff — `pudu search` guard, `pudu build --json`, and catalogue batching]] · [[Pudu CLI]] · [[Cli ReleaseCatalogue]]
