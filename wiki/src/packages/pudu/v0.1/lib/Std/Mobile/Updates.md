---
type: module
source: packages/pudu/v0.1/lib/Std/Mobile/Updates.pudu
tags: [mobile, updates, ota]
---

# Std Mobile Updates

Cross-platform iOS and Android application update checking, integrity verification, atomic staging/rollback, and store deep-linking.

## Exports

- `Channel` (`Stable | Beta | Canary`), `Release`, `Status` (`UpToDate | UpdateAvailable(Release) | CheckFailed(Str)`).
- `channelName`, `isNewer`, `parseManifest`, `requestCheck`, `handleFetched`.
- `verifyDigest` (constant-time SHA-256 via `Std.Crypto`), `stageUpdate`, `pendingVersion`, `markHealthy`, `rollback`.
- `openStore` (opens App Store / Play Store listing via `Std.Mobile.Intent.launch`).

## Grill Log

- Q: Should update manifest fetching block the UI event loop?
  A: No — `requestCheck` emits a non-blocking platform `FETCH` instruction and `handleFetched` processes the resulting `View.Fetched` event.
