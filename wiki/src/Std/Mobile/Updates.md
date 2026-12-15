---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Updates.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, updates, security, unstable]
aliases: [Std Mobile Updates]
---

# Std Mobile Updates

## Purpose and interface

Checks a remote update manifest, stages and verifies a downloaded update, and records activation and
rollback state. Marked `@unstable("mobile")`.

- `type Channel = Stable | Beta | Canary`; `channelName(channel)`.
- `type Release = { version, build, mandatory, releaseNotes, downloadUrl, storeUrl, sha256, minOs }`.
- `type Status = UpToDate | UpdateAvailable(Release) | CheckFailed(Str)`.
- `isNewer(current, candidate)` compares versions under SemVer.
- `parseManifest(jsonText, currentVersion)`, `requestCheck(tag, manifestUrl)`, `handleFetched(status, body, currentVersion)`.
- `verifyDigest(payload, expectedSha256)` compares a SHA-256 digest in constant time.
- `stageUpdate(dirs, release, payload)` verifies the payload and writes it to the cache directory,
  recording the pending version.
- `pendingVersion`, `markHealthy`, `rollback`, `openStore`.

## Grill Log

- **Q:** Why is the digest compared in constant time?
  **A:** The check decides whether an update is trusted, so the comparison must not reveal how many
  leading characters matched.
- **Q:** Why does `stageUpdate` verify before it writes anything?
  **A:** A payload that fails its digest is refused before the bundle or the pending marker is written,
  so nothing is left staged for the next launch.
- **Q:** Why does `rollback` remove the staged bundle as well as the marker?
  **A:** Removing only the marker would leave the bundle on disk with nothing pointing to it, and a later
  check could re-stage it under the same name.

## Referenced by

Std Mobile
