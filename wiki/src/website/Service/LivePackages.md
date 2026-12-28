---
type: module
path: "@root/website/src/Service/LivePackages.pudu"
fidelity: Active
tags: [website, packages, service, github]
aliases: [website Service LivePackages]
---
# Website Service LivePackages

Lays GitHub over the build snapshot ([[website Service Packages]]) so the function lists a package
within minutes of its publication, with no redeploy.

- One search, `topic:pudu-package` sorted by last update (100 per page), finds new and changed
  repositories; everything older is the snapshot's. Remembered 120 s fresh, a day stale.
- A repository the snapshot lacks enters only when its newest semver tag holds a `pudu.toml` whose
  `package.name` is `@owner/repo` and whose `package.version` is that tag's version — the build's
  admission rule. Owner and repository must be lower-case hyphenated slugs; private and archived
  repositories are skipped. Its README at that tag becomes its overview; its owner gains a profile.
- A repository the snapshot has takes GitHub's stars, forks, and open issues. When it was pushed
  after its latest snapshot release, its tags are read; a newer valid release becomes latest and
  the latest-release `files` and `catalog` are dropped with the old release. Its compact
  declarations are refreshed from the new catalogue when available.
- A new project's public declarations come from the newest release's `pudu-api.json`, the same
  catalogue used by its Docs tab. A newer release replaces a known project's search facts when
  its catalogue is available; a missing catalogue preserves the last known facts.
- The Docs tab of a release without a catalogue in the snapshot — one the build never saw, or
  one whose catalogue the build could not produce — reads the release's attached `pudu-api.json`
  and, when there is none, the reference `LiveFiles.derived` reads from its sources at its commit.
- The Source route is chosen by `LiveFiles.shownFile`, the same function the Source view uses: the
  file named, else the directory's README, index, or first file (a trailing slash is allowed), else the
  README, manifest, then the first file. An explicitly requested missing file remains a 404.
- At most `PROBES` (16) repositories have releases read per merge, `WORKERS` (4) at a time; tags are remembered 300 s, files at a tag an hour.
- The merged index is memoized for 30 s. `View.live` says whether GitHub contributed.
- Without a listing from GitHub (outage, rate limit, malformed answer) the snapshot is returned unchanged.

See [[website Service LiveSource]] · [[website Web Dynamic]] · [[architecture/PACKAGES]] · [[src/website/_MOC]].

## Grill Log

- **Q:** Probe an unknown `@owner/repo` when a reader asks for it? **A:** No; only repositories the
  topic search lists can have a page. _Rationale:_ arbitrary paths cannot turn readers into GitHub
  requests, and the topic is what publishing means. _Rejected:_ per-path repository probes.
- **Q:** Page through every topic result at runtime? **A:** No; one page of the most recently updated.
  _Rationale:_ a new publication is the most recent update; the build covers the long tail.
- **Q:** Which release date does a live release carry? **A:** The repository's last push.
  _Rationale:_ it is the nearest date the search states without another request per tag.

Resolved Grill Log: live data adds to or refreshes the snapshot. It hides a snapshot project only when a
complete search did not list it; a failed or cut-short search hides nothing, and a failure anywhere
yields exactly the snapshot.

Since #369 the index is built from [[website Service LiveIndex]] and [[website Service LiveRelease]]:
releases carry their GitHub release's publication date, or their tagged commit's, and a complete
search hides a snapshot package it no longer lists, while a search cut short hides nothing.

Release reads are planned first — every repository the snapshot lacks, then each known one pushed
since its latest release, at most 16 — and run four at a time with `Concurrent.mapBounded`, so a cold
instance waits for the slowest read rather than their sum. They run one after another when workers
cannot be started (#369).

Resolved Grill Log: four workers, because GitHub serves a few concurrent requests from one client
well and more only reaches its secondary rate limit.

## Referenced by

[[Package System]] · [[src/website/Edge]] · [[Website Operations]] · [[src/website/Service/LiveDiscussions]] · [[src/website/Service/LiveFiles]] · [[src/website/Service/LiveIndex]] · [[src/website/Service/LiveRelease]] · [[src/website/Service/LiveSource]] · [[src/website/Service/Packages]] · [[Website Dynamic Routes]] · [[Website Package Pages]] · [[Website source]] · [[src/website/test/LivePackages]]
