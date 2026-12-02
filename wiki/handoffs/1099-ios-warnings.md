---
type: handoff
status: ACTIVE
issue: 1099
aliases: [Native iOS Warnings]
---

# Native iOS Warnings

Implementer owns the iOS host warning cleanup for #1099: the four private headers that carry the iOS 15 fixes, and the gate that compiles the host with `-Werror`. Minimum iOS is 15.0. The iOS workflow entry that runs the gate is part of this slice, but its path is not recorded here. Independent review is not recorded on this page.

## Scope

- Availability fences for the list row group, the orientation lock, and the explicit view casts in web nodes.
- `pudu_permission_plain` and `pudu_permission_main` as `static inline`.
- `test/ios-host-warnings.mjs`, which compiles `cbits/pudu_ios_host.m` for the simulator and device SDKs with `-Wall -Wextra -Werror`.

## Owned files

- `packages/pudu/v0.1/cbits/pudu_ios_list.h`
- `packages/pudu/v0.1/cbits/pudu_ios_device.h`
- `packages/pudu/v0.1/cbits/pudu_ios_web.h`
- `packages/pudu/v0.1/cbits/pudu_ios_permission.h`
- `test/ios-host-warnings.mjs`

## Known limits

The gate runs on macOS with Xcode only. Deprecations introduced by a future SDK are not yet known; the gate reports them when the SDK is installed.

## Exact next action

Run test/ios-host-warnings.mjs after each Xcode update and fix any new deprecation behind an availability check.

## Referenced by

[[handoffs/_MOC]] · [[iOS Host Warnings Gate]] · [[pudu-ios-list]] · [[pudu-ios-device]] · [[pudu-ios-web]] · [[pudu-ios-permission]] · [[Pudu Native iOS UI]]
