---
type: module
path: "@root/test/ios-host-warnings.mjs"
fidelity: Active
aliases: [iOS Host Warnings Gate]
tags: [module, ios, native, test]
---

# iOS Host Warnings Gate

Compiles `cbits/pudu_ios_host.m` on macOS with Xcode, once for the simulator SDK and once for the device SDK, with `-Wall -Wextra -Werror`. The compile runs against a stub of the generated `pudu_program.h`, so the gate needs no application build. The iOS workflow runs it, and it is the only check that fails on a host warning. Application builds do not use `-Werror`; see [[iOS Host Adapter]].

The host includes the four private headers that carry the iOS 15 fixes: [[pudu-ios-list]], [[pudu-ios-device]], [[pudu-ios-web]] and [[pudu-ios-permission]]. The gate covers all of them through the host translation unit.

## Invariants

- The gate fails on any warning from either SDK, so a warning that appears after an Xcode update is caught by the next run.
- The stub is the only program header used. The gate never reads an application's generated files.

## Negative Logic

- No run on Linux CI. The gate needs the Apple SDKs and is skipped elsewhere.
- No `-Werror` in the application build. A newer SDK's deprecation cannot fail a person's build.

## Resolved Grill Log

- **Q:** Add -Werror to the application build? **A:** No; a newer SDK can deprecate an API the host still needs on its minimum version, and that must not fail a person's build. The gate compiles the host with -Werror instead.
- **Q:** Why keep the deprecated call at all? **A:** The minimum is iOS 15, where the replacement does not exist; the call is fenced by availability and silenced only there.

## Referenced by

[[Native iOS Warnings]] · [[iOS Host Adapter]] · [[Pudu Native iOS UI]]
