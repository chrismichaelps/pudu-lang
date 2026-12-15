---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Backend/Toolchain/Release.hs"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/haskell]]"
tags: [module, backend, toolchain, mobile, release]
aliases: [Backend Toolchain Release]
---

# Backend Toolchain Release

## Purpose and interface

Encapsulates store-release packaging helpers shared by [[Backend Toolchain App]] (iOS) and [[Backend Toolchain Android]]:
- `ReleaseConfig` (`releaseIcon`, `releaseAssociatedDomains`, `releasePushEnv`, `releaseSignInWithApple`) and `defaultReleaseConfig`
- `entitlementsPlist :: ReleaseConfig -> Maybe Text` — Apple entitlements XML for push notifications (`aps-environment`), associated domains (`com.apple.developer.associated-domains`), and Sign in with Apple (`com.apple.developer.applesignin`)
- `iosIconPlistEntries :: Bool -> [Text]` — `CFBundleIcons` XML entries for `Info.plist`
- `stageIosIcon :: FilePath -> FilePath -> IO ()` — stages `AppIcon60x60@2x.png` (120x120) and `AppIcon60x60@3x.png` (180x180) inside the `.app` bundle
- `iosSigningOptions :: IO (String, Maybe FilePath)` — reads `PUDU_IOS_SIGN_IDENTITY` (default `"-"`) and `PUDU_IOS_PROVISIONING_PROFILE`
- `stageAndroidIcon :: FilePath -> FilePath -> IO FilePath` — stages `res/mipmap-xxxhdpi/ic_launcher.png` for `aapt2 compile`
- `androidKeystoreOptions :: IO (Maybe (FilePath, String, String))` — reads `PUDU_ANDROID_KEYSTORE`, `PUDU_ANDROID_KEY_ALIAS`, `PUDU_ANDROID_KEY_PASS`

## Algorithm and invariants

- Keeps secrets (signing identities, provisioning profiles, keystore passwords) strictly out of `pudu.toml` by reading them from environment variables at build time.
- Falls back cleanly to ad-hoc `-` iOS signing and ephemeral Android debug keystores when release environment variables are unset.

## Grill Log

- **Q:** What does the entitlements builder answer for a configuration with no entitlements? **A:** Nothing. entitlementsPlist returns an optional text, so no entitlements file is produced.

- **Q:** Why read signing identities and keystore passwords from environment variables instead of `pudu.toml`? **A:** `pudu.toml` is committed to version control; keeping credentials in environment variables prevents accidental secret leaks while allowing CI and release machines to sign deterministically. _Rejected:_ storing passwords in `pudu.toml`.

## Referenced by

[[src/Pudu/Backend/_MOC]] · [[Backend Toolchain App]] · [[Backend Toolchain Android]]
